#!/bin/sh
set -e

CONFIG_TEMPLATE="/etc/xray/config.template.json"
CONFIG_FILE="/etc/xray/config.json"
ENV_FILE="/etc/xray/runtime.env"

touch "$ENV_FILE"

set_kv() {
  KEY="$1"
  VALUE="$2"
  if grep -q "^${KEY}=" "$ENV_FILE" 2>/dev/null; then
    sed -i "s#^${KEY}=.*#${KEY}=${VALUE}#g" "$ENV_FILE"
  else
    echo "${KEY}=${VALUE}" >> "$ENV_FILE"
  fi
}

if [ -z "$VLESS_UUID" ]; then
  VLESS_UUID="$(xray uuid)"
  set_kv VLESS_UUID "$VLESS_UUID"
fi

if [ -z "$VLESS_PRIVATE_KEY" ] || [ -z "$VLESS_PUBLIC_KEY" ]; then
  KEY_OUTPUT="$(xray x25519)"

  VLESS_PRIVATE_KEY="$(printf '%s\n' "$KEY_OUTPUT" | awk -F': ' '
    /^Private key:/ {print $2}
    /^PrivateKey:/ {print $2}
  ')"

  VLESS_PUBLIC_KEY="$(printf '%s\n' "$KEY_OUTPUT" | awk -F': ' '
    /^Public key:/ {print $2}
    /^Password \(PublicKey\):/ {print $2}
    /^Password:/ {print $2}
  ')"

  if [ -z "$VLESS_PRIVATE_KEY" ] || [ -z "$VLESS_PUBLIC_KEY" ]; then
    echo "failed to parse xray x25519 output:"
    printf '%s\n' "$KEY_OUTPUT"
    exit 1
  fi

  set_kv VLESS_PRIVATE_KEY "$VLESS_PRIVATE_KEY"
  set_kv VLESS_PUBLIC_KEY "$VLESS_PUBLIC_KEY"
fi

VLESS_PORT="${VLESS_PORT:-443}"
VLESS_REALITY_SERVER="${VLESS_REALITY_SERVER:-www.cloudflare.com}"
VLESS_REALITY_SNI="${VLESS_REALITY_SNI:-www.cloudflare.com}"
VLESS_SHORT_ID="${VLESS_SHORT_ID:-6ba85179e30d4fc2}"

escape() {
  printf '%s' "$1" | sed 's/[\/&]/\\&/g'
}

sed \
  -e "s|\${VLESS_PORT}|$(escape "$VLESS_PORT")|g" \
  -e "s|\${VLESS_UUID}|$(escape "$VLESS_UUID")|g" \
  -e "s|\${VLESS_REALITY_SERVER}|$(escape "$VLESS_REALITY_SERVER")|g" \
  -e "s|\${VLESS_REALITY_SNI}|$(escape "$VLESS_REALITY_SNI")|g" \
  -e "s|\${VLESS_PRIVATE_KEY}|$(escape "$VLESS_PRIVATE_KEY")|g" \
  -e "s|\${VLESS_SHORT_ID}|$(escape "$VLESS_SHORT_ID")|g" \
  "$CONFIG_TEMPLATE" > "$CONFIG_FILE"

echo "VLESS_UUID=$VLESS_UUID"
echo "VLESS_PUBLIC_KEY=$VLESS_PUBLIC_KEY"
echo "VLESS_SHORT_ID=$VLESS_SHORT_ID"

exec xray run -c "$CONFIG_FILE"
