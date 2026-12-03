#!/bin/bash
#
# gen-secrets.sh - sinh credential + flag cho mot bo lab (thay cho HASH_REPLACE cua Labtainer).
# Chay 1 lan tren may admin. Tao file secrets.env; COPY secrets.env sang VM imds va VM storage
# truoc khi chay setup-imds.sh / setup-storage.sh.
#
#   bash gen-secrets.sh                 # flag ngau nhien
#   STUDENT_ID=B21DCAT123 bash gen-secrets.sh   # flag/credential gan voi ma SV (tai lap duoc)
set -euo pipefail

OUT="${OUT:-secrets.env}"
STUDENT_ID="${STUDENT_ID:-}"
SALT="${SALT:-cloud-ssrf-imds_ptit_2026}"

rand_hex() { openssl rand -hex "$1" 2>/dev/null | head -c "$2"; }

if [ -n "$STUDENT_ID" ]; then
  # Tat dinh theo ma SV: moi SV ra credential/flag khac nhau nhung tai lap duoc khi cham.
  H() { printf '%s' "$1|$STUDENT_ID|$SALT" | sha256sum | awk '{print $1}'; }
  AKID="AKIA$(H akid | tr 'a-f' 'A-F' | head -c 12)"
  SECRET="$(H secret | head -c 28)"
  TOKEN="$(H token | head -c 24)"
  FLAG="PTIT{$(H flag | head -c 16)}"
else
  AKID="AKIA$(rand_hex 8 16 | tr 'a-f' 'A-F' | head -c 12)"
  SECRET="$(rand_hex 20 28)"
  TOKEN="$(rand_hex 16 24)"
  FLAG="PTIT{$(rand_hex 8 16)}"
fi

cat > "$OUT" <<EOF
# Sinh boi gen-secrets.sh $( [ -n "$STUDENT_ID" ] && echo "cho SV=$STUDENT_ID" )
# LAB_ACCESS_KEY / LAB_SECRET_KEY phai GIONG NHAU o ca imds (creds) va storage (MinIO root).
LAB_ACCESS_KEY="$AKID"
LAB_SECRET_KEY="$SECRET"
LAB_SESSION_TOKEN="$TOKEN"
LAB_FLAG="$FLAG"
EOF

chmod 600 "$OUT"
echo "[+] Da ghi $OUT"
echo "    AccessKey = $AKID"
echo "    Flag      = $FLAG   (dap an de cham ~/loot.txt)"
echo
echo "    Buoc tiep: copy '$OUT' sang VM imds va VM storage, roi chay setup-*.sh."
