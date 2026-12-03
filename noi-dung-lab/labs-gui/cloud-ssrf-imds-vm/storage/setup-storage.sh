#!/bin/bash
#
# setup-storage.sh - dung VM `storage` (MinIO, S3-compatible) + audit log de cham diem.
# Chay bang root TREN VM storage.
#   sudo WEB_IP=10.10.10.20 CLIENT_IP=10.10.10.10 bash setup-storage.sh
#
# Can secrets.env (gen-secrets.sh) de dat root key = credential ma IMDS tra ve.
set -euo pipefail

WEB_IP="${WEB_IP:-10.10.10.20}"
CLIENT_IP="${CLIENT_IP:-10.10.10.10}"
SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
SECRETS_ENV="${SECRETS_ENV:-$SRC_DIR/secrets.env}"
MINIO_VER="${MINIO_VER:-RELEASE.2024-10-13T13-34-11Z}"
MC_VER="${MC_VER:-RELEASE.2024-10-08T09-37-26Z}"

if [ ! -f "$SECRETS_ENV" ]; then
  echo "[!] Khong thay $SECRETS_ENV. Chay gen-secrets.sh va copy sang day truoc."
  exit 1
fi
# shellcheck disable=SC1090
source "$SECRETS_ENV"

echo "[*] Cai goi + tai binary MinIO/mc..."
apt-get update -y
apt-get install -y --no-install-recommends ca-certificates wget python3 python3-pip
pip3 install --no-cache-dir flask==3.0.3
wget -q "https://dl.min.io/server/minio/release/linux-amd64/archive/minio.${MINIO_VER}" -O /usr/local/bin/minio
wget -q "https://dl.min.io/client/mc/release/linux-amd64/archive/mc.${MC_VER}" -O /usr/local/bin/mc
chmod +x /usr/local/bin/minio /usr/local/bin/mc

echo "[*] Tao user + thu muc..."
id -u minio-user >/dev/null 2>&1 || useradd --system --home /var/lib/minio --shell /usr/sbin/nologin minio-user
mkdir -p /var/lib/minio /opt/minio-audit
chown -R minio-user:minio-user /var/lib/minio /opt/minio-audit

echo "[*] Trien khai audit-sink (ghi access log de cham diem)..."
install -o minio-user -g minio-user -m 0755 "$SRC_DIR/audit-sink.py" /opt/minio-audit/audit-sink.py
touch /opt/minio-audit/access.log && chown minio-user:minio-user /opt/minio-audit/access.log
install -m 0644 "$SRC_DIR/audit-sink.service" /etc/systemd/system/audit-sink.service

echo "[*] Dat root credential (= credential IMDS tra ve) + bat audit webhook..."
cat > /etc/default/minio <<EOF
MINIO_ROOT_USER="${LAB_ACCESS_KEY}"
MINIO_ROOT_PASSWORD="${LAB_SECRET_KEY}"
# Gui moi su kien API (ke ca GetObject) toi audit-sink de cham diem Chang 3:
MINIO_AUDIT_WEBHOOK_ENABLE_primary="on"
MINIO_AUDIT_WEBHOOK_ENDPOINT_primary="http://127.0.0.1:9100/audit"
EOF
chmod 0600 /etc/default/minio

echo "[*] Cai + khoi dong service (audit-sink truoc, roi minio)..."
install -m 0644 "$SRC_DIR/minio.service" /etc/systemd/system/minio.service
systemctl daemon-reload
systemctl enable --now audit-sink.service
systemctl enable --now minio.service

echo "[*] Cho MinIO san sang..."
for _ in $(seq 1 40); do
  curl -s -o /dev/null "http://127.0.0.1:9000/minio/health/live" && break
  sleep 0.5
done

echo "[*] Tao bucket private fin-reports + nap flag..."
/usr/local/bin/mc alias set local http://127.0.0.1:9000 "${LAB_ACCESS_KEY}" "${LAB_SECRET_KEY}" --api S3v4
/usr/local/bin/mc mb -p local/fin-reports || true
printf '%s' "${LAB_FLAG}" > /tmp/flag.txt
/usr/local/bin/mc cp /tmp/flag.txt local/fin-reports/flag.txt
/usr/local/bin/mc anonymous set none local/fin-reports
rm -f /tmp/flag.txt

echo "[*] Firewall: chi mo S3 API :9000 cho web va client; KHONG mo console :9001..."
if command -v ufw >/dev/null 2>&1; then
  ufw --force reset
  ufw default deny incoming
  ufw default allow outgoing
  ufw allow from "${WEB_IP}"    to any port 9000 proto tcp
  ufw allow from "${CLIENT_IP}" to any port 9000 proto tcp
  ufw --force enable
fi

echo "[+] Xong. Bucket fin-reports da co flag.txt (private). Audit log: /opt/minio-audit/access.log"
