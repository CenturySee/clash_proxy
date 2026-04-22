#!/bin/sh
set -e

BASE_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
ENV_FILE="$BASE_DIR/.env"
XRAY_ENV_FILE="$BASE_DIR/xray-vless/runtime.env"
OUT_FILE="$BASE_DIR/sub.txt"

load_env_file() {
  FILE="$1"
  if [ -f "$FILE" ]; then
    set -a
    . "$FILE"
    set +a
  fi
}

uri_encode() {
  python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1], safe=""))' "$1"
}

b64() {
  printf '%s' "$1" | base64 | tr -d '\n'
}

load_env_file "$ENV_FILE"
load_env_file "$XRAY_ENV_FILE"

get_server_ip() {
  if [ -n "$SERVER_IP" ]; then
    printf '%s\n' "$SERVER_IP"
    return
  fi
  IP="$(curl -4 -fsS https://api.ipify.org 2>/dev/null || true)"
  [ -n "$IP" ] && { printf '%s\n' "$IP"; return; }
  IP="$(hostname -I 2>/dev/null | awk '{print $1}')"
  [ -n "$IP" ] && { printf '%s\n' "$IP"; return; }
  return 1
}

SERVER="$(get_server_ip || true)"
if [ -z "$SERVER" ]; then
  echo "Cannot determine server IP, please set SERVER_IP in .env" >&2
  exit 1
fi

: > "$OUT_FILE"

# SS
SS_NAME="${SS_NAME:-ss}"
SS_PORT="${SS_PORT:-18388}"
SS_CIPHER="${SS_CIPHER:-chacha20-ietf-poly1305}"
SS_PASSWORD="${SS_PASSWORD:-}"

if [ -n "$SS_PASSWORD" ]; then
  SS_USERINFO_B64="$(b64 "${SS_CIPHER}:${SS_PASSWORD}")"
  printf 'ss://%s@%s:%s#%s\n' \
    "$SS_USERINFO_B64" "$SERVER" "$SS_PORT" "$(uri_encode "$SS_NAME")" >> "$OUT_FILE"
fi

# HY2
HY2_NAME="${HY2_NAME:-hy2}"
HY2_PORT="${HY2_PORT:-443}"
HY2_PASSWORD="${HY2_PASSWORD:-}"
HY2_SNI="${HY2_SNI:-bing.com}"
HY2_INSECURE="${HY2_SKIP_CERT_VERIFY:-true}"

if [ -n "$HY2_PASSWORD" ]; then
  if [ "$HY2_INSECURE" = "true" ]; then
    HY2_INSECURE_VAL="1"
  else
    HY2_INSECURE_VAL="0"
  fi

  printf 'hy2://%s@%s:%s/?sni=%s&insecure=%s#%s\n' \
    "$(uri_encode "$HY2_PASSWORD")" \
    "$SERVER" \
    "$HY2_PORT" \
    "$(uri_encode "$HY2_SNI")" \
    "$HY2_INSECURE_VAL" \
    "$(uri_encode "$HY2_NAME")" >> "$OUT_FILE"
fi

# VLESS REALITY
VLESS_NAME="${VLESS_NAME:-vless}"
VLESS_PORT="${VLESS_PORT:-443}"
VLESS_UUID="${VLESS_UUID:-}"
VLESS_PUBLIC_KEY="${VLESS_PUBLIC_KEY:-}"
VLESS_SHORT_ID="${VLESS_SHORT_ID:-}"
VLESS_SERVERNAME="${VLESS_SERVERNAME:-${VLESS_REALITY_SNI:-www.cloudflare.com}}"
VLESS_CLIENT_FINGERPRINT="${VLESS_CLIENT_FINGERPRINT:-chrome}"

if [ -n "$VLESS_UUID" ] && [ -n "$VLESS_PUBLIC_KEY" ] && [ -n "$VLESS_SHORT_ID" ]; then
  printf 'vless://%s@%s:%s?encryption=none&security=reality&sni=%s&fp=%s&pbk=%s&sid=%s&type=tcp&flow=xtls-rprx-vision#%s\n' \
    "$VLESS_UUID" \
    "$SERVER" \
    "$VLESS_PORT" \
    "$(uri_encode "$VLESS_SERVERNAME")" \
    "$(uri_encode "$VLESS_CLIENT_FINGERPRINT")" \
    "$(uri_encode "$VLESS_PUBLIC_KEY")" \
    "$(uri_encode "$VLESS_SHORT_ID")" \
    "$(uri_encode "$VLESS_NAME")" >> "$OUT_FILE"
fi

cat "$OUT_FILE"
