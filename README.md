# caddy-cloudflare-build

Caddy with [Cloudflare DNS](https://github.com/caddy-dns/cloudflare) for **linux/amd64**.
Existing Unraid installations can keep their Caddyfile, token, ports and mounts.

## Images

- `ghcr.io/polecter/caddy-cloudflare:latest` follows the latest verified build.
- `ghcr.io/polecter/caddy-cloudflare:2.11.9` follows rebuilds of that Caddy version.
- Each build also gets a unique tag, e.g. `2.11.9-cfv0.2.4-r123456789-1`.
  The suffix identifies the Actions run and attempt. The GitHub Release
  uses the same tag prefixed with `caddy-` and lists both base digests.
  Existing tags and releases are retained.

## Automatic updates

At 08:17 UTC daily the workflow checks Caddy’s latest stable GitHub Release
and the highest numeric Cloudflare plugin tag matching `vX.Y.Z` (the plugin
does not require GitHub Releases). Prereleases are excluded.

The first scheduled check each UTC week (Monday start) resolves the
**Linux AMD64 child manifest** of the versioned Caddy runtime. The workflow
uses completed scheduled run history to avoid weekly bookkeeping commits.
A failed scheduled run causes the next check to retry. Changes confined to
Windows, ARM or index metadata do not trigger builds.

A new software version, changed runtime digest, missing state or changed
build files triggers a build. Pushes to main touching `Dockerfile`,
`.dockerignore` or `build/**` also check immediately. Put future build
assets in `build/`. Documentation and workflow edits alone are ignored.
Every build refreshes both AMD64 digests. Builder-only updates wait for
the next build. Run **Build Caddy Cloudflare** manually on main to check
the runtime immediately, or select **Force Rebuild** to bypass comparison
and layer cache.

CI overrides the Dockerfile’s pinned local defaults with the resolved versions
and digests. It copies only the binary into the official runtime and checks
the Caddy version, registered module and embedded plugin version before push.
Only after all tags and the Release succeed does it commit `.build-state.json`
to main. The timestamp never triggers builds. The first run after migration
builds once. Allow Actions to push to main, publish packages and create releases.
Registry, Release and Git writes are separate operations. A late failure can
leave a partial publication and a retry may publish again.

## Docker Compose

```yaml
services:
  caddy:
    image: ghcr.io/polecter/caddy-cloudflare:latest
    container_name: caddy
    restart: unless-stopped

    ports:
      - "80:80"
      - "443:443"

    environment:
      CLOUDFLARE_API_TOKEN: your_token_here

    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile
      - ./data:/data
      - ./config:/config
```

---

## Example Caddyfile

```caddy
example.com {
    tls {
        dns cloudflare {env.CLOUDFLARE_API_TOKEN}
    }

    reverse_proxy 192.168.1.10:8123
}
```
