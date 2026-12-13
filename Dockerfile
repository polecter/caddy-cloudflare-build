ARG CADDY_VERSION=2.11.9
ARG BUILDER_DIGEST=sha256:69a8293c8033dcb916b134efb57d0092ebc9f6aa1535d2dda8bda4e1f3eef003
ARG RUNTIME_DIGEST=sha256:fc9cbc100585871d18d4e451cca7021785c90a7006087427ae5ceb3e4efe6424

FROM caddy:${CADDY_VERSION}-builder@${BUILDER_DIGEST} AS builder
ARG CADDY_VERSION
ARG CLOUDFLARE_VERSION=v0.2.4
RUN xcaddy build "v${CADDY_VERSION}" \
    --with "github.com/caddy-dns/cloudflare@${CLOUDFLARE_VERSION}" \
    --output /usr/bin/caddy

FROM caddy:${CADDY_VERSION}@${RUNTIME_DIGEST}
COPY --from=builder /usr/bin/caddy /usr/bin/caddy
