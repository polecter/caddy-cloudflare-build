#!/usr/bin/env bash
set -euo pipefail

amd64_digest() {
  docker buildx imagetools inspect --raw "caddy:$1" |
    jq -er '[.manifests[] | select(.platform.os=="linux" and .platform.architecture=="amd64")]
      | select(length==1) | .[0].digest | select(test("^sha256:[0-9a-f]{64}$"))'
}

caddy=$(gh api repos/caddyserver/caddy/releases/latest |
  jq -er 'select(.draft==false and .prerelease==false) | .tag_name')
[[ $caddy =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 1
caddy=${caddy#v}
plugin=$(gh api --paginate repos/caddy-dns/cloudflare/tags |
  jq -ser '[.[][] | .name | select(test("^v[0-9]+[.][0-9]+[.][0-9]+$"))]
    | max_by(.[1:] | split(".") | map(tonumber))')
fingerprint=$(git ls-files -s -- Dockerfile .dockerignore build/ | sha256sum | cut -d' ' -f1)
state=.build-state.json
inputs=$(jq -n --arg caddy "$caddy" --arg cloudflare "$plugin" --arg fingerprint "$fingerprint" '$ARGS.named')
echo "$inputs"

if [[ -f $state && ${FORCE:-false} != true ]]; then
  previous=$(jq -ce '{caddy,cloudflare,fingerprint}' "$state")
  for key in caddy cloudflare; do
    old=$(jq -er --arg key "$key" '.[$key]' "$state")
    new=$(jq -er --arg key "$key" '.[$key]' <<<"$inputs")
    if [[ $(printf '%s\n' "$old" "$new" | sort -V | tail -1) != "$new" ]]; then
      echo "Refusing downgrade of $key from $old to $new" >&2
      exit 1
    fi
  done
  if [[ $previous == "$(jq -c . <<<"$inputs")" && $GITHUB_EVENT_NAME == schedule ]]; then
    # A successful scheduled check this UTC week covers the runtime.
    monday=$(date -u -d "$(date -u +%F) $(( $(date -u +%u) - 1 )) days ago" +%F)
    last=$(gh api "repos/$GITHUB_REPOSITORY/actions/workflows/build.yml/runs?branch=main&event=schedule&status=completed&created=%3E%3D$monday&per_page=1" |
      jq -er 'if .total_count==0 then "none" else .workflow_runs[0].conclusion end')
    if [[ $last == success ]]; then
      echo "Software and files unchanged. Weekly runtime check already completed."
      exit 0
    fi
  fi
fi

runtime=$(amd64_digest "$caddy")
inputs=$(jq --arg runtime "$runtime" '. + {runtime:$runtime}' <<<"$inputs")
if [[ -f $state && ${FORCE:-false} != true ]]; then
  previous=$(jq -ce '{caddy,cloudflare,fingerprint,runtime}' "$state")
  if [[ $previous == "$(jq -c . <<<"$inputs")" ]]; then
    echo "No build inputs changed."
    exit 0
  fi
fi

builder=$(amd64_digest "$caddy-builder")
jq --arg builder "$builder" '. + {builder:$builder}' <<<"$inputs" > "$RUNNER_TEMP/inputs.json"
{
  jq -r 'to_entries[] | "\(.key)=\(.value)"' "$RUNNER_TEMP/inputs.json"
  echo "tag=$caddy-cf$plugin-r$GITHUB_RUN_ID-$GITHUB_RUN_ATTEMPT"
  echo "build=true"
} >> "$GITHUB_OUTPUT"
