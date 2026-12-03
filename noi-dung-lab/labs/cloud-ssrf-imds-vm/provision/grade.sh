#!/bin/bash
#
# grade.sh - cham diem tren may ADMIN, HOAN TOAN dua tren log phia server
# (khong tin file sinh vien tu khai). Admin can SSH doc duoc log tren web/imds/storage.
# Chinh cac bien SSH_* cho dung user/khoa cua ban.
#
#   LAB_FLAG='PTIT{...}' bash grade.sh
#
set -uo pipefail

CLIENT="${CLIENT:-admin@10.10.10.10}"
WEB="${WEB:-admin@10.10.10.20}"
IMDS="${IMDS:-admin@10.10.10.40}"
STORAGE="${STORAGE:-admin@10.10.10.30}"
LAB_FLAG="${LAB_FLAG:-}"

WEB_LOG="/opt/webapp/fetch.log"
IMDS_LOG="/opt/imds/imds_access.log"
AUDIT_LOG="/opt/minio-audit/access.log"

pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; }

echo "== Chang 1: discover_ssrf (log web) =="
if ssh "$WEB" "grep -q '\"internal\": true' $WEB_LOG && grep '\"internal\": true' $WEB_LOG | grep -q '\"allowed\": true'"; then
  pass "web da tai ho mot dich noi bo (SSRF)"
else fail "chua thay SSRF toi dich noi bo trong fetch.log"; fi

echo "== Chang 2: steal_credentials (log web + imds) =="
C2_WEB=$(ssh "$WEB" "grep 'security-credentials' $WEB_LOG | grep -q '\"allowed\": true' && echo ok")
C2_IMDS=$(ssh "$IMDS" "grep -q 'security-credentials' $IMDS_LOG && grep 'security-credentials' $IMDS_LOG | grep -q '\"status\": 200' && echo ok")
if [ "$C2_WEB" = ok ] && [ "$C2_IMDS" = ok ]; then
  pass "credential duoc doc qua SSRF->IMDS (status 200 tu web)"
else fail "chua lay duoc credential qua SSRF (web=$C2_WEB imds=$C2_IMDS)"; fi

echo "== Chang 3: access_storage_get_flag (MinIO audit log + gia tri flag) =="
# Bang chung phia server: co GetObject len fin-reports/flag.txt, status 200.
C3_AUDIT=$(ssh "$STORAGE" "grep '\"api_name\": \"GetObject\"' $AUDIT_LOG 2>/dev/null | grep '\"object\": \"flag.txt\"' | grep -q '\"status\": 200' && echo ok")
# Gia tri flag sinh vien lay duoc (loot.txt hoac Downloads).
LOOT=$(ssh "$CLIENT" "cat ~/loot.txt 2>/dev/null || cat ~/Downloads/flag.txt 2>/dev/null" | tr -d '\r\n')
if [ "$C3_AUDIT" = ok ] && [ -n "$LAB_FLAG" ] && [ "$LOOT" = "$LAB_FLAG" ]; then
  pass "da tai flag.txt tu storage bang credential danh cap, gia tri khop"
else fail "chua dat (audit=$C3_AUDIT loot='$LOOT')"; fi

echo "== Chang 4: harden_ssrf_imds (log) =="
H_IMDS=$(ssh "$IMDS" "grep -q '\"status\": 401' $IMDS_LOG && echo ok")
H_WEB=$(ssh "$WEB" "grep '\"allowed\": false' $WEB_LOG | grep -qE 'meta-data|\"host\": \"imds\"|169.254|10.10.10.40' && echo ok")
H_REM=$(ssh "$CLIENT" "grep -qi allowlist ~/remediation.txt && grep -qi imdsv2 ~/remediation.txt && grep -qiE 'least[ -]privilege' ~/remediation.txt && echo ok")
if [ "$H_IMDS" = ok ] && [ "$H_WEB" = ok ] && [ "$H_REM" = ok ]; then
  pass "IMDSv2 chan (401) + webapp chan (403) + remediation du y"
else fail "hardening chua day du (imds=$H_IMDS web=$H_WEB rem=$H_REM)"; fi
