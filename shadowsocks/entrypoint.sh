#!/bin/sh
set -e

TEMPLATE_FILE="/work/config.template.json"
CONFIG_FILE="/work/config.json"

if [ -z "$SS_PASSWORD" ]; then
  echo "SS_PASSWORD is empty"
  exit 1
fi

sed "s|\${SS_PASSWORD}|$SS_PASSWORD|g" \
  "$TEMPLATE_FILE" > "$CONFIG_FILE"

exec ssserver -c "$CONFIG_FILE"
