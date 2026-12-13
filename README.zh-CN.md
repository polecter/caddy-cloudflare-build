# Caddy + Cloudflare DNS

[English](README.md) · **简体中文**

基于官方 [Caddy](https://caddyserver.com/) 镜像，内置 [Cloudflare DNS 模块](https://github.com/caddy-dns/cloudflare)，适用于 **linux/amd64** 的 Unraid 和 Docker 环境。可为多个服务提供反向代理，自动申请和续期 HTTPS 证书，支持通配符证书。

局域网服务也可以通过 DNS-01 验证申请证书。访问服务时，客户端仍需能将域名解析到 Caddy 并连接其 HTTPS 端口。

```sh
docker pull ghcr.io/polecter/caddy-cloudflare:latest
```

## Cloudflare API 令牌

在 Cloudflare [创建令牌](https://dash.cloudflare.com/profile/api-tokens)，授予 **Zone → Zone → Read** 和 **Zone → DNS → Edit** 权限，仅授权所需域名。请勿将令牌写入 Caddyfile 或提交到 Git。

## Caddyfile 配置

启动容器前，任选一个示例保存为 `Caddyfile`。将域名换成由 Cloudflare 托管的域名，将后端地址换成容器能访问的 IP 和端口。

### 单域名反向代理

```caddy
home.example.com {
	tls {
		dns cloudflare {env.CLOUDFLARE_API_TOKEN}
	}

	reverse_proxy 192.168.1.10:8123
}
```

### 多个服务共用通配符证书

将 `home` 和 `media` 转发到不同后端，其他匹配的主机名返回 404。通配符不覆盖根域名 `example.com`。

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

## Unraid 部署

打开 **Docker → Add Container（添加容器）**。已有容器可沿用原配置。

| 设置项 | 主机端示例 | 容器端 |
|---|---|---|
| Repository | `ghcr.io/polecter/caddy-cloudflare:latest` | — |
| TCP | 80 / 443 | 80 / 443 |
| 环境变量 | Cloudflare API 令牌 | `CLOUDFLARE_API_TOKEN` |
| Caddyfile | `/mnt/user/appdata/caddy/Caddyfile` | `/etc/caddy/Caddyfile` |
| Data | `/mnt/user/appdata/caddy/data` | `/data` |
| Config | `/mnt/user/appdata/caddy/config` | `/config` |

请持久化 `/data` 以保留证书和私钥。如果 Unraid 管理页面占用了主机端口，请改用空闲端口。例如，将主机 8443 映射到容器 443 后，可访问 `https://home.example.com:8443`。

## Docker Compose 部署

也可以使用 Compose 部署。将以下文件与 Caddyfile 放在同一目录，并替换令牌占位符。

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

启动 Caddy 并查看日志

```sh
docker compose up -d
docker compose logs -f caddy
```

## 更新与镜像标签

每天检查 Caddy 和插件的稳定版本，每周检查 Linux AMD64 运行时镜像。上述依赖或构建文件变化时自动重建。维护者也可在 Actions 中选择 **Force Rebuild** 强制重建。

- `latest` 跟随最新通过验证的构建。
- `2.11.9` 跟随该 Caddy 版本下的插件和基础镜像更新。
- 如需固定某次构建，从 [Releases](https://github.com/polecter/caddy-cloudflare-build/releases) 复制完整镜像标签，例如 `2.11.9-cfv0.2.4-r123456789-1`。
