# Lab cloud-ssrf-imds — bản chạy trên VM thật (không Labtainer/Docker)

Tái hiện chuỗi Capital One: **SSRF → IMDS → credential tạm thời → object storage → flag**,
triển khai trên 4 máy ảo thật. Toàn bộ mã nguồn + script dựng nằm trong thư mục này.

## 1. Sơ đồ & địa chỉ (mặc định, đổi cho khớp hệ thống của bạn)

| VM | IP | Dịch vụ | SSH cho sinh viên |
|---|---|---|---|
| `client` | 10.10.10.10 | công cụ tấn công (curl, jq, aws-cli) | ✅ Có |
| `web` | 10.10.10.20 | Flask `imgproxy-portal` :8080 (dính SSRF) | ❌ Không |
| `imds` | 10.10.10.40 | Flask IMDS giả :80 | ❌ Không |
| `storage` | 10.10.10.30 | MinIO :9000, bucket `fin-reports` | ❌ Không |

Đặt cả 4 VM trên một mạng nội bộ (host-only/internal). Nếu đổi IP, sửa:
`provision/hosts.snippet`, biến `IMDS_IP`/`WEB_IP`/`CLIENT_IP` khi chạy các `setup-*.sh`,
và `ALLOWED_SOURCES`/`IMDS_IP` trong 2 app (đã đọc từ biến môi trường của service).

## 2. Cây thư mục
```
cloud-ssrf-imds-vm/
├─ web/      app.py  config.yaml  webapp.service  setup-web.sh
├─ imds/     app.py  creds_template.json  imdsapp.service  setup-imds.sh
├─ storage/  minio.service  setup-storage.sh
├─ client/   setup-client.sh  solver.sh
└─ provision/ gen-secrets.sh  hosts.snippet  grade.sh
```

## 3. Các bước dựng (theo thứ tự)

**B0 — Mạng chung (cả 4 VM):** gán IP tĩnh (netplan) và nối tên:
```bash
sudo tee -a /etc/hosts < provision/hosts.snippet   # dán nội dung hosts.snippet
```

**B1 — Sinh credential + flag (máy admin, 1 lần/bộ lab):**
```bash
bash provision/gen-secrets.sh                 # hoặc: STUDENT_ID=B21DCAT123 bash provision/gen-secrets.sh
```
→ ra `secrets.env` (chứa `LAB_ACCESS_KEY`, `LAB_SECRET_KEY`, `LAB_FLAG`).
**Mẹo cốt lõi của lab:** access/secret key này được dùng chung cho cả IMDS (credential
"trộm" được) và MinIO (root key) — nên attacker buộc phải lấy đúng key qua SSRF mới vào được storage.

**B2 — VM storage:** copy cả thư mục `storage/` + `secrets.env` lên, rồi:
```bash
sudo WEB_IP=10.10.10.20 CLIENT_IP=10.10.10.10 bash setup-storage.sh
```

**B3 — VM imds:** copy `imds/` + `secrets.env` lên, rồi:
```bash
sudo WEB_IP=10.10.10.20 bash setup-imds.sh
```

**B4 — VM web:** copy `web/` lên, rồi:
```bash
sudo CLIENT_IP=10.10.10.10 IMDS_IP=10.10.10.40 bash setup-web.sh
# (tuỳ chọn, cho giống cloud thật) thêm ENABLE_IMDS_DNAT=1 để 169.254.169.254 trỏ về imds:
# sudo ENABLE_IMDS_DNAT=1 CLIENT_IP=10.10.10.10 IMDS_IP=10.10.10.40 bash setup-web.sh
```

**B5 — VM client:**
```bash
sudo bash setup-client.sh
```

## 4. Vì sao không bypass được (những thứ Labtainer làm hộ, ở đây ta tự làm)

- **Chỉ web gọi được imds / storage private:** ép bằng firewall (`ufw allow from <web>`)
  trên imds + check `ALLOWED_SOURCES` trong app. Client không đọc thẳng metadata được.
- **Không shell ở web/imds/storage:** không cấp SSH cho sinh viên ở 3 VM này; chỉ client có SSH.
- **Credential = key MinIO:** `gen-secrets.sh` bơm cùng giá trị vào imds + MinIO → phải khai thác thật.
- **Flag per-student:** chạy `gen-secrets.sh` với `STUDENT_ID` khác nhau cho mỗi sinh viên.
- **Reset giữa các lượt:** chụp **snapshot** cả 4 VM lúc sạch, rollback sau mỗi sinh viên.

## 5. Kiểm thử & chấm điểm

- **Tự kiểm:** trên `client`, chạy `solver.sh` → phải lấy được flag và thấy SSRF bị chặn sau hardening.
- **Chấm:** trên máy admin, `LAB_FLAG='PTIT{...}' bash provision/grade.sh` (sửa biến SSH trong script).
  Logic giống `pregrade.sh` của Labtainer: đọc `fetch.log`/`imds_access.log` thật, không tin file sinh viên tự khai.

## 6. Tự động hoá (khuyến nghị nếu dựng nhiều bộ)
Các `setup-*.sh` này có thể gói thành role Ansible hoặc provisioner trong Vagrantfile để nhân bản nhanh.
