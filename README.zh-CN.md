# Clash Proxy

这是一个基于 Docker Compose 的代理服务部署项目，可以在服务器上运行 Shadowsocks、Hysteria2 和 Xray VLESS Reality。

## 功能

- Shadowsocks 服务
- Hysteria2 服务，支持自动生成自签证书
- Xray VLESS Reality 服务，支持首次启动自动生成 UUID 和 Reality 密钥
- 提供脚本生成客户端分享链接和 Clash/Mihomo 配置片段
- 默认忽略运行时密钥、证书和生成配置，便于开源

## 环境要求

- Linux 服务器
- Docker
- Docker Compose 插件
- 已开放所需防火墙端口

## 服务说明

| 服务 | 默认端口 | 说明 |
| --- | ---: | --- |
| Shadowsocks | `18388/tcp`, `18388/udp` | 使用 `ghcr.io/shadowsocks/ssserver-rust` 镜像 |
| Hysteria2 | `443/udp` | 使用 host 网络模式 |
| Xray VLESS Reality | `443/tcp` | 使用 host 网络模式 |

Hysteria2 和 Xray VLESS Reality 默认都使用 `443` 端口号，但协议不同：Hysteria2 使用 UDP/QUIC，VLESS Reality 使用 TCP，所以通常可以同时运行。只有当两个服务占用同一个 `IP + 端口 + 协议` 时才会冲突。

## 快速开始

克隆项目并进入目录：

```sh
git clone <your-repo-url>
cd clash-proxy
```

创建本地环境变量文件：

```sh
cp .env.example .env
```

编辑 `.env`，至少替换下面几个值：

```env
SS_PASSWORD=你的-ss-强密码
HY2_PASSWORD=你的-hy2-强密码
SERVER_IP=你的服务器公网IP
```

`SERVER_IP` 会被 `log.sh` 和 `log2.sh` 用来生成客户端配置。如果留空，脚本会尝试自动检测服务器公网 IPv4。

启动全部服务：

```sh
docker compose up -d --build
```

查看服务状态：

```sh
docker compose ps
```

查看日志：

```sh
docker compose logs -f
```

## 单独启动服务

你可以一次启动全部服务，也可以只启动需要的服务。

启动 Shadowsocks：

```sh
docker compose up -d shadowsocks
```

启动 Hysteria2：

```sh
docker compose up -d --build hysteria2
```

启动 Xray VLESS Reality：

```sh
docker compose up -d --build xray-vless
```

## 生成客户端配置

项目提供了两个辅助脚本。它们会读取 `.env` 和 `xray-vless/runtime.env`，然后输出客户端配置。

| 脚本 | 输出内容 | 使用场景 |
| --- | --- | --- |
| `log.sh` | 标准分享链接，例如 `ss://`、`hy2://`、`vless://` | 导入支持 URI 链接的客户端，或作为简单订阅文件 |
| `log2.sh` | Clash/Mihomo 的 `proxies` YAML 条目 | 复制到 Clash 或 Mihomo 配置文件的 `proxies:` 区域 |

生成分享链接：

```sh
sh log.sh
```

`log.sh` 会把链接写入 `sub.txt`，同时也会打印到终端。输出格式类似：

```text
ss://...
hy2://...
vless://...
```

生成 Clash/Mihomo 的 `proxies` 片段：

```sh
sh log2.sh
```

`log2.sh` 只会打印 YAML 片段到终端，不会写入 `sub.txt`。输出格式类似：

```yaml
  - {name: ss, server: 1.2.3.4, port: 18388, type: ss, ...}
  - {name: hy2, server: 1.2.3.4, port: 443, type: hysteria2, ...}
  - {name: vless, server: 1.2.3.4, port: 443, type: vless, ...}
```

## VLESS Reality 说明

如果 `.env` 中这些值为空，Xray 会在首次启动时自动生成：

```env
VLESS_UUID=
VLESS_PRIVATE_KEY=
VLESS_PUBLIC_KEY=
```

生成结果会写入：

```text
xray-vless/runtime.env
```

首次启动 VLESS 后，可以查看生成值并重新生成分享链接：

```sh
cat xray-vless/runtime.env
sh log.sh
```

`log.sh` 会同时读取 `.env` 和 `xray-vless/runtime.env`，所以可以用自动生成的 UUID 和公钥生成 VLESS 分享链接。

请妥善保管 `VLESS_PRIVATE_KEY`。客户端只需要 `VLESS_UUID`、`VLESS_PUBLIC_KEY`、`VLESS_SHORT_ID`、服务器地址、端口和 SNI。

## 运行时生成文件

下面这些文件会在本地运行时生成，并且已经被 git 忽略：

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

不要把这些文件提交到公开仓库。

## 停止和重启

停止全部服务：

```sh
docker compose down
```

重启全部服务：

```sh
docker compose restart
```

重启单个服务：

```sh
docker compose restart shadowsocks
docker compose restart hysteria2
docker compose restart xray-vless
```

## 防火墙

按需开放你实际使用的服务端口。默认配置需要：

```text
18388/tcp
18388/udp
443/tcp
443/udp
```

Hysteria2 通常使用 UDP。当前 Shadowsocks 配置同时使用 TCP 和 UDP。

## 安全建议

- 部署前一定要修改所有密码。
- 不要复用旧的私有环境密码。
- 不要公开 `.env`、生成配置、证书、私钥和 `sub.txt`。
- 如果任何密钥曾经提交到公开 git 历史中，请立即更换对应密钥。
