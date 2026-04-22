# Clash Proxy

[中文文档](README.zh-CN.md)

Docker Compose setup for running Shadowsocks, Hysteria2, and Xray VLESS Reality on a server.

## Features

- Shadowsocks server
- Hysteria2 server with auto-generated self-signed certificate
- Xray VLESS Reality server with auto-generated UUID and Reality key pair
- Helper scripts for generating share links and Clash proxy snippets
- Runtime secrets are kept out of git by default

## Requirements

- Linux server
- Docker
- Docker Compose plugin
- Open firewall ports for the services you enable

## Services

| Service | Default port | Notes |
| --- | ---: | --- |
| Shadowsocks | `18388/tcp`, `18388/udp` | Uses `ghcr.io/shadowsocks/ssserver-rust` |
| Hysteria2 | `443/udp` | Uses host network mode |
| Xray VLESS Reality | `443/tcp` | Uses host network mode |

Hysteria2 and Xray VLESS Reality can usually run at the same time with the default `443` port because they use different transport protocols: Hysteria2 uses UDP/QUIC, while VLESS Reality uses TCP. They only conflict if another service already occupies the same port and protocol, or if you change either service to use the same protocol/port pair.

## Quick Start

Clone the project and enter the directory:

```sh
git clone <your-repo-url>
cd clash-proxy
```

Create your local environment file:

```sh
cp .env.example .env
```

Edit `.env` and replace the placeholder passwords:

```env
SS_PASSWORD=your-strong-ss-password
HY2_PASSWORD=your-strong-hy2-password
SERVER_IP=your-server-public-ip
```

`SERVER_IP` is used by `log.sh` and `log2.sh` when generating client configuration. If it is empty, the scripts try to detect the public IPv4 address automatically.

Start all services:

```sh
docker compose up -d --build
```

Check status:

```sh
docker compose ps
```

View logs:

```sh
docker compose logs -f
```

## Start One Service

You can start all services together, or start only the service you need.

Start Shadowsocks:

```sh
docker compose up -d shadowsocks
```

Start Hysteria2:

```sh
docker compose up -d --build hysteria2
```

Start Xray VLESS Reality:

```sh
docker compose up -d --build xray-vless
```

## Generate Client Config

This project provides two helper scripts. They read `.env` and `xray-vless/runtime.env`, then output client-side configuration.

| Script | Output | Use case |
| --- | --- | --- |
| `log.sh` | Standard share links such as `ss://`, `hy2://`, and `vless://` | Import into clients that support URI links, or publish as a simple subscription file |
| `log2.sh` | Clash/Mihomo `proxies` YAML entries | Copy into the `proxies:` section of a Clash or Mihomo config |

Generate share links:

```sh
sh log.sh
```

`log.sh` writes the links to `sub.txt` and also prints them to stdout. Example output shape:

```text
ss://...
hy2://...
vless://...
```

Generate Clash `proxies` snippets:

```sh
sh log2.sh
```

`log2.sh` only prints YAML snippets to stdout. It does not write `sub.txt`. Example output shape:

```yaml
  - {name: ss, server: 1.2.3.4, port: 18388, type: ss, ...}
  - {name: hy2, server: 1.2.3.4, port: 443, type: hysteria2, ...}
  - {name: vless, server: 1.2.3.4, port: 443, type: vless, ...}
```

## VLESS Reality Notes

If these values are empty in `.env`, Xray generates them during the first start:

```env
VLESS_UUID=
VLESS_PRIVATE_KEY=
VLESS_PUBLIC_KEY=
```

The generated values are written to:

```text
xray-vless/runtime.env
```

After the first VLESS start, run:

```sh
cat xray-vless/runtime.env
sh log.sh
```

`log.sh` loads both `.env` and `xray-vless/runtime.env`, so the generated UUID and public key can be used in the VLESS share link.

Keep `VLESS_PRIVATE_KEY` private. Clients only need `VLESS_UUID`, `VLESS_PUBLIC_KEY`, `VLESS_SHORT_ID`, server address, port, and SNI.

## Generated Files

The following files are generated locally and ignored by git:

```text
.env
sub.txt
shadowsocks/config.json
hysteria2/server.yaml
hysteria2/cert.pem
hysteria2/key.pem
xray-vless/config.json
xray-vless/runtime.env
```

Do not commit these files to a public repository.

## Stop and Restart

Stop all services:

```sh
docker compose down
```

Restart all services:

```sh
docker compose restart
```

Restart one service:

```sh
docker compose restart shadowsocks
docker compose restart hysteria2
docker compose restart xray-vless
```

## Firewall

Open the ports for the services you use. For the default config:

```text
18388/tcp
18388/udp
443/tcp
443/udp
```

Hysteria2 commonly uses UDP. Shadowsocks uses both TCP and UDP in this setup.

## Security

- Change every password before deployment.
- Do not reuse passwords from a previous private setup.
- Keep `.env`, generated configs, certificates, private keys, and `sub.txt` private.
- If a secret was ever committed to a public git history, rotate that secret immediately.
