#!/bin/bash
#
# setup-web.sh - dung VM `web` (imgproxy-portal, co loi SSRF).
# Chay bang root TREN VM web, trong thu muc chua app.py/config.yaml/webapp.service.
#   sudo bash setup-web.sh
#
# Bien moi truong co the doi:
#   CLIENT_IP (mac dinh 10.10.10.10) - may attacker, duoc phep goi :8080
#   IMDS_IP   (mac dinh 10.10.10.40) - VM imds
#   ENABLE_IMDS_DNAT=1 - bat DNAT 169.254.169.254 -> IMDS_IP (giong cloud that)
set -euo pipefail

CLIENT_IP="${CLIENT_IP:-10.10.10.10}"
IMDS_IP="${IMDS_IP:-10.10.10.40}"
ENABLE_IMDS_DNAT="${ENABLE_IMDS_DNAT:-0}"
SRC_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "[*] Cai goi can thiet..."
apt-get update -y
apt-get install -y --no-install-recommends python3 python3-pip ca-certificates iptables
pip3 install --no-cache-dir flask==3.0.3 requests==2.32.3 pyyaml==6.0.2

echo "[*] Tao user dich vu 'webapp' (khong login shell)..."
id -u webapp >/dev/null 2>&1 || useradd --system --home /opt/webapp --shell /usr/sbin/nologin webapp

echo "[*] Trien khai ma nguon vao /opt/webapp ..."
mkdir -p /opt/webapp
install -o webapp -g webapp -m 0644 "$SRC_DIR/app.py"      /opt/webapp/app.py
# config.yaml phai GHI DUOC (harden ghi de) -> de webapp lam chu
install -o webapp -g webapp -m 0664 "$SRC_DIR/config.yaml" /opt/webapp/config.yaml
touch /opt/webapp/fetch.log && chown webapp:webapp /opt/webapp/fetch.log

echo "[*] Cai systemd service..."
sed -e "s/^Environment=IMDS_IP=.*/Environment=IMDS_IP=${IMDS_IP}/" \
    -e "s|^Environment=IMDS_BASE=.*|Environment=IMDS_BASE=http://${IMDS_IP}|" \
    "$SRC_DIR/webapp.service" > /etc/systemd/system/webapp.service
systemctl daemon-reload
systemctl enable --now webapp.service

if [ "$ENABLE_IMDS_DNAT" = "1" ]; then
  echo "[*] Bat DNAT 169.254.169.254:80 -> ${IMDS_IP}:80 (mo phong IMDS that)..."
  sysctl -w net.ipv4.conf.all.route_localnet=1
  iptables -t nat -C OUTPUT -d 169.254.169.254 -p tcp --dport 80 -j DNAT --to-destination "${IMDS_IP}:80" 2>/dev/null \
    || iptables -t nat -A OUTPUT -d 169.254.169.254 -p tcp --dport 80 -j DNAT --to-destination "${IMDS_IP}:80"
fi

echo "[*] Firewall: chi cho CLIENT goi :8080; dong SSH voi sinh vien..."
if command -v ufw >/dev/null 2>&1; then
  ufw --force reset
  ufw default deny incoming
  ufw default allow outgoing
  ufw allow from "${CLIENT_IP}" to any port 8080 proto tcp
  # Mo SSH cho admin tu dai noi bo neu can; BO dong duoi neu khong muon SSH gi ca:
  # ufw allow from 10.10.10.0/24 to any port 22 proto tcp
  ufw --force enable
fi

echo "[+] Xong. Kiem tra:  curl -s http://127.0.0.1:8080/health"
