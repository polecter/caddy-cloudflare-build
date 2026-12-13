# Caddy + Cloudflare DNS

**English** · [简体中文](README.zh-CN.md)

A **linux/amd64** Docker image based on official [Caddy](https://caddyserver.com/) with the [Cloudflare DNS module](https://github.com/caddy-dns/cloudflare) built in. Reverse proxy your services and automatically obtain and renew HTTPS certificates, including wildcard certificates.

DNS-01 validation works for LAN-only services. Clients still need to resolve each hostname to Caddy and reach its HTTPS port.

```sh
docker pull ghcr.io/polecter/caddy-cloudflare:latest
```

## Cloudflare API token

[Create a token](https://dash.cloudflare.com/profile/api-tokens) with **Zone → Zone → Read** and **Zone → DNS → Edit** for the required zones only. Keep the token out of your Caddyfile and version control.

## Caddyfile

Save one example as `Caddyfile` before starting the container. Substitute your Cloudflare-managed domain and backend addresses reachable from Caddy.

### Single hostname

```caddy
home.example.com {
	tls {
		dns cloudflare {env.CLOUDFLARE_API_TOKEN}
	}

	reverse_proxy 192.168.1.10:8123
}
```

### Wildcard certificate for multiple services

Route `home` and `media` to separate backends. Other matching hosts return 404. The wildcard excludes `example.com` itself.

```caddy
*.example.com {
	tls {
		dns cloudflare {env.CLOUDFLARE_API_TOKEN}
	}

	@home host home.example.com
	handle @home {
		reverse_proxy 192.168.1.10:8123
	}

	@media host media.example.com
	handle @media {
		reverse_proxy 192.168.1.20:8096
	}

	handle {
		respond 404
	}
}
```

## Unraid

Open **Docker → Add Container**. Existing installations can keep their mappings.

| Setting | Host example | Container |
|---|---|---|
| Repository | `ghcr.io/polecter/caddy-cloudflare:latest` | — |
| TCP | 80 / 443 | 80 / 443 |
| Variable | Cloudflare API token | `CLOUDFLARE_API_TOKEN` |
| Caddyfile | `/mnt/user/appdata/caddy/Caddyfile` | `/etc/caddy/Caddyfile` |
| Data | `/mnt/user/appdata/caddy/data` | `/data` |
| Config | `/mnt/user/appdata/caddy/config` | `/config` |

Persist `/data` to retain certificates and private keys. If the Unraid WebUI occupies a host port, choose a free one. Mapping host 8443 to container 443 gives `https://home.example.com:8443`.

## Docker Compose

To use Compose instead of the Unraid template, save these files alongside your Caddyfile and replace the token placeholder.

**`.env`**

```dotenv
CLOUDFLARE_API_TOKEN=replace_with_your_token
```

**`compose.yaml`**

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
      CLOUDFLARE_API_TOKEN: ${CLOUDFLARE_API_TOKEN:?Set CLOUDFLARE_API_TOKEN in .env}
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile:ro
      - ./data:/data
      - ./config:/config
```

Start Caddy and check the logs

```sh
docker compose up -d
docker compose logs -f caddy
```

## Updates and tags

Daily checks track stable Caddy and plugin versions. Weekly checks track the Linux AMD64 runtime. Changes to these inputs or build files trigger a rebuild. Maintainers can also select **Force Rebuild** in Actions.

- `latest` follows the latest verified build.
- `2.11.9` follows rebuilds of that Caddy version.
- To pin a build, copy its full image tag from [Releases](https://github.com/polecter/caddy-cloudflare-build/releases), e.g. `2.11.9-cfv0.2.4-r123456789-1`.
