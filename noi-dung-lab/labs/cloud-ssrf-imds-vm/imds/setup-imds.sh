#!/bin/bash
#
# setup-imds.sh - dung VM `imds` (gia lap Instance Metadata Service).
# Chay bang root TREN VM imds, trong thu muc chua app.py/creds_template.json/imdsapp.service.
#   sudo WEB_IP=10.10.10.20 bash setup-imds.sh
#
# Can file secrets.env (do gen-secrets.sh sinh) de bom credential vao creds_template.json.
# Dat secrets.env canh script nay, hoac tro bien SECRETS_ENV toi duong dan cua no.
set -euo pipefail

WEB_IP="${WEB_IP:-10.10.10.20}"
SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
SECRETS_ENV="${SECRETS_ENV:-$SRC_DIR/secrets.env}"

echo "[*] Cai goi can thiet..."
apt-get update -y
apt-get install -y --no-install-recommends python3 python3-pip ca-certificates
pip3 install --no-cache-dir flask==3.0.3

echo "[*] Tao user dich vu 'imds'..."
id -u imds >/dev/null 2>&1 || useradd --system --home /opt/imds --shell /usr/sbin/nologin imds

echo "[*] Trien khai ma nguon vao /opt/imds ..."
mkdir -p /opt/imds
install -o imds -g imds -m 0644 "$SRC_DIR/app.py" /opt/imds/app.py

echo "[*] Bom credential vao creds_template.json tu $SECRETS_ENV ..."
if [ ! -f "$SECRETS_ENV" ]; then
  echo "    [!] Khong thay secrets.env. Hay chay gen-secrets.sh va copy sang day truoc."
  exit 1
fi
# shellcheck disable=SC1090
source "$SECRETS_ENV"
sed -e "s|REPLACE_ACCESS_KEY|${LAB_ACCESS_KEY}|" \
    -e "s|REPLACE_SECRET_KEY|${LAB_SECRET_KEY}|" \
    -e "s|REPLACE_SESSION_TOKEN|${LAB_SESSION_TOKEN}|" \
    "$SRC_DIR/creds_template.json" > /opt/imds/creds_template.json
chown imds:imds /opt/imds/creds_template.json
chmod 0640 /opt/imds/creds_template.json
touch /opt/imds/imds_access.log && chown imds:imds /opt/imds/imds_access.log

echo "[*] Cai systemd service..."
sed "s/^Environment=WEB_IP=.*/Environment=WEB_IP=${WEB_IP}/" \
    "$SRC_DIR/imdsapp.service" > /etc/systemd/system/imdsapp.service
systemctl daemon-reload
systemctl enable --now imdsapp.service

echo "[*] Firewall: CHI cho may web (${WEB_IP}) goi cong 80..."
if command -v ufw >/dev/null 2>&1; then
  ufw --force reset
  ufw default deny incoming
  ufw default allow outgoing
  ufw allow from "${WEB_IP}" to any port 80 proto tcp
  ufw --force enable
fi

echo "[+] Xong. Tu web, thu:  curl -s http://imds/health"
