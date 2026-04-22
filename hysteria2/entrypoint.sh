#!/bin/sh
set -e

CERT_FILE="/etc/hysteria/cert.pem"
KEY_FILE="/etc/hysteria/key.pem"
TEMPLATE_FILE="/etc/hysteria/server.template.yaml"
CONFIG_FILE="/etc/hysteria/server.yaml"

if [ ! -f "$CERT_FILE" ] || [ ! -f "$KEY_FILE" ]; then
  echo "cert.pem or key.pem not found, generating self-signed certificate..."

  openssl ecparam -genkey -name prime256v1 -out "$KEY_FILE"
  openssl req -new -x509 \
    -key "$KEY_FILE" \
    -out "$CERT_FILE" \
    -days 3650 \
    -subj "/CN=${HY2_CERT_SUBJECT:-bing.com}"

  chmod 600 "$KEY_FILE"
  chmod 644 "$CERT_FILE"
else
  echo "cert.pem and key.pem already exist, skipping generation."
fi

if [ -z "$HY2_PASSWORD" ]; then
  echo "HY2_PASSWORD is empty"
  exit 1
fi

sed "s|\${HY2_PASSWORD}|$HY2_PASSWORD|g" \
  "$TEMPLATE_FILE" > "$CONFIG_FILE"

exec hysteria server -c "$CONFIG_FILE"
