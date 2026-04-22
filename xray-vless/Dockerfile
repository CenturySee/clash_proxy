FROM alpine:3.20

ARG XRAY_VERSION=26.3.27

RUN apk add --no-cache ca-certificates bash curl unzip \
 && curl -L "https://github.com/XTLS/Xray-core/releases/download/v${XRAY_VERSION}/Xray-linux-64.zip" -o /tmp/xray.zip \
 && unzip /tmp/xray.zip -d /tmp/xray \
 && install -m 755 /tmp/xray/xray /usr/local/bin/xray \
 && rm -rf /tmp/xray /tmp/xray.zip

WORKDIR /etc/xray
