#!/bin/sh
set -e

BASE_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
ENV_FILE="$BASE_DIR/.env"
XRAY_ENV_FILE="$BASE_DIR/xray-vless/runtime.env"

load_env_file() {
  FILE="$1"
  if [ -f "$FILE" ]; then
    set -a
    . "$FILE"
    set +a
  fi
}

load_env_file "$ENV_FILE"
load_env_file "$XRAY_ENV_FILE"

get_server_ip() {
  if [ -n "$SERVER_IP" ]; then
    printf '%s\n' "$SERVER_IP"
    return
  fi

  IP="$(curl -4 -fsS https://api.ipify.org 2>/dev/null || true)"
  if [ -n "$IP" ]; then
    printf '%s\n' "$IP"
    return
  fi

  IP="$(hostname -I 2>/dev/null | awk '{print $1}')"
  if [ -n "$IP" ]; then
    printf '%s\n' "$IP"
    return
  fi

  return 1
}

SERVER="$(get_server_ip || true)"
if [ -z "$SERVER" ]; then
  echo "Cannot determine server IP, please set SERVER_IP in .env" >&2
  exit 1
fi

# SS
SS_NAME="${SS_NAME:-ss}"
SS_PORT="${SS_PORT:-18388}"
SS_CIPHER="${SS_CIPHER:-chacha20-ietf-poly1305}"
SS_PASSWORD="${SS_PASSWORD:-}"
SS_TFO="${SS_TFO:-false}"

if [ -n "$SS_PASSWORD" ]; then
  printf '%s\n' "  - {name: $SS_NAME, server: $SERVER, port: $SS_PORT, type: ss, cipher: $SS_CIPHER, password: $SS_PASSWORD, tfo: $SS_TFO}"
fi

# HY2
HY2_NAME="${HY2_NAME:-hy2}"
HY2_PORT="${HY2_PORT:-443}"
HY2_PASSWORD="${HY2_PASSWORD:-}"
HY2_SNI="${HY2_SNI:-bing.com}"
HY2_SKIP_CERT_VERIFY="${HY2_SKIP_CERT_VERIFY:-true}"

if [ -n "$HY2_PASSWORD" ]; then
  printf '%s\n' "  - {name: $HY2_NAME, server: $SERVER, port: $HY2_PORT, type: hysteria2, password: $HY2_PASSWORD, sni: $HY2_SNI, skip-cert-verify: $HY2_SKIP_CERT_VERIFY}"
fi

# VLESS
VLESS_NAME="${VLESS_NAME:-vless}"
VLESS_PORT="${VLESS_PORT:-443}"
VLESS_UUID="${VLESS_UUID:-}"
VLESS_PUBLIC_KEY="${VLESS_PUBLIC_KEY:-}"
VLESS_SHORT_ID="${VLESS_SHORT_ID:-}"
VLESS_SERVERNAME="${VLESS_SERVERNAME:-${VLESS_REALITY_SNI:-www.cloudflare.com}}"
VLESS_CLIENT_FINGERPRINT="${VLESS_CLIENT_FINGERPRINT:-chrome}"

if [ -n "$VLESS_UUID" ] && [ -n "$VLESS_PUBLIC_KEY" ] && [ -n "$VLESS_SHORT_ID" ]; then
  printf '%s\n' "  - {name: $VLESS_NAME, server: $SERVER, port: $VLESS_PORT, type: vless, uuid: $VLESS_UUID, network: tcp, udp: true, tls: true, flow: xtls-rprx-vision, servername: $VLESS_SERVERNAME, client-fingerprint: $VLESS_CLIENT_FINGERPRINT, reality-opts: {public-key: $VLESS_PUBLIC_KEY, short-id: $VLESS_SHORT_ID}}"
fi
