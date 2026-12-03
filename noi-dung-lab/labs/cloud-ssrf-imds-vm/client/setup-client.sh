#!/bin/bash
#
# setup-client.sh - dung VM `client` (may attacker ma sinh vien dung).
# Chay bang root TREN VM client.
#   sudo bash setup-client.sh
#
# Sinh vien dung Firefox cho Chang 1-2 (khai thac SSRF, doc credential) va aws-cli
# cho Chang 3 (lay flag). Vi vay may client can moi truong desktop + trinh duyet.
set -euo pipefail

echo "[*] Cai cong cu dong lenh..."
apt-get update -y
apt-get install -y --no-install-recommends curl jq unzip ca-certificates less python3

echo "[*] Cai Firefox (can desktop environment de hien giao dien)..."
# Ghi chu: desktop environment (vd xfce/gnome) tuy he cua ban - cai rieng neu chua co.
apt-get install -y --no-install-recommends firefox-esr || apt-get install -y --no-install-recommends firefox || true

echo "[*] Cai aws-cli v2..."
if ! command -v aws >/dev/null 2>&1; then
  curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
  unzip -q /tmp/awscliv2.zip -d /tmp
  /tmp/aws/install
  rm -rf /tmp/awscliv2.zip /tmp/aws
fi

echo "[+] Xong. Sinh vien dang nhap vao may nay de lam bai."
echo "    Firefox:  mo http://web:8080  (FinPortal)"
echo "    Kiem tra ten mien noi bo:  getent hosts web imds storage"
