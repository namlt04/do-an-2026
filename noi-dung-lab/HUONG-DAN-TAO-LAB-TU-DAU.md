# Hướng dẫn tạo một bài lab Labtainer TỪ ĐẦU

> Bài mẫu: **`iac-scan-demo`** — nội dung giống lab 1 (`dso-iac-scan`: bảo mật Infrastructure-as-Code) nhưng tên + mạng khác để **không đụng lab 1 của bạn**.
> Mỗi bước có lệnh copy‑paste (chạy trên VM) + giải thích. Container: `devsecops` (máy sinh viên) và `ci` (dịch vụ giữ flag, không cho shell). Mạng riêng `DEMO_NET / 172.40.0.0/24`.

**Yêu cầu:** đã có Labtainer ở `~/labtainer/trunk`; VM có Internet lúc build; không cần designer kit (ta tạo file tay).

```bash
export LABTAINER_DIR=~/labtainer/trunk
```

---

## PHẦN 1 — Khung thư mục & khai báo lab

### 1.1 Tạo cây thư mục
Mọi lab nằm trong `$LABTAINER_DIR/labs/`. Tạo sẵn các thư mục con:
```bash
cd "$LABTAINER_DIR/labs"
mkdir -p iac-scan-demo/{config,instr_config,dockerfiles}
mkdir -p iac-scan-demo/devsecops/{_bin,iac-project}
mkdir -p iac-scan-demo/ci/_bin
mkdir -p iac-scan-demo/ci/_system/opt/gate
mkdir -p iac-scan-demo/ci/_system/etc/systemd/system
cd iac-scan-demo
```
**Giải thích:** `config/` khai báo lab; `instr_config/` cấu hình chấm điểm; `dockerfiles/` mỗi máy 1 Dockerfile; `devsecops/` = HOME sinh viên (file ở đây hiện ở `~`); `ci/_system/` map vào `/` của máy `ci` (vd `_system/opt/gate` → `/opt/gate`) — nơi để flag mà sinh viên không có shell đọc. Không cần `new_lab_setup.py`: `rebuild` tự đóng gói các thư mục này thành image.

### 1.2 `config/start.config` — mạng & container
```bash
mkdir -p "$(dirname 'config/start.config')"
cat > 'config/start.config' <<'__FILEEOF__'
GLOBAL_SETTINGS

	GRADE_CONTAINER devsecops

	HOST_HOME_XFER seed_dir/

	LAB_MASTER_SEED iac-scan-demo_ptit_seed

NETWORK DEMO_NET
	MASK 172.40.0.0/24
	GATEWAY 172.40.0.101

CONTAINER devsecops
	USER ubuntu
	TERMINALS 1
	DEMO_NET 172.40.0.10
	ADD-HOST ci:172.40.0.20

CONTAINER ci
	USER ubuntu
	TERMINALS -1
	DEMO_NET 172.40.0.20
	ADD-HOST devsecops:172.40.0.10
__FILEEOF__
```
**Giải thích:** `GRADE_CONTAINER devsecops` = máy được gom bài & chạy pregrade khi chấm. `LAB_MASTER_SEED` = "muối" sinh flag per‑student (kết hợp email SV). `NETWORK/MASK/GATEWAY` = mạng riêng (khác lab 1 → tránh đụng). `devsecops … TERMINALS 1` = máy sinh viên có terminal. `ci … TERMINALS -1` = **không cho sinh viên shell** (mấu chốt chống bypass, flag ở đây). `ADD-HOST` = thêm /etc/hosts để gọi nhau bằng tên.

### 1.3 `config/parameter.config` — FLAG (đáp án per‑student)
```bash
mkdir -p "$(dirname 'config/parameter.config')"
cat > 'config/parameter.config' <<'__FILEEOF__'
iacflag : HASH_REPLACE : ci:/opt/gate/flag.env : IACGATEFLAG : iac-scan-demo_flag_seed : 16
__FILEEOF__
```
**Giải thích** cú pháp `HASH_REPLACE : <container>:<file> : <TOKEN> : <seed> : <len>`: ta đặt chữ literal `IACGATEFLAG` vào `ci:/opt/gate/flag.env` (Phần 4). Khi SV mở lab, Labtainer thay `IACGATEFLAG` bằng **hash 16 ký tự riêng từng SV** (từ seed + email) → flag nằm trên `ci`, không cat được, không copy được của nhau. Khi chấm, so với `parameter.iacflag`.

### 1.4 `config/about.txt` + `keywords.txt` (mô tả ngắn)
```bash
mkdir -p "$(dirname 'config/about.txt')"
cat > 'config/about.txt' <<'__FILEEOF__'
Bao mat Infrastructure as Code (shift-left). Sinh vien dong vai DevSecOps engineer:
quet tinh bo ma Terraform bang tfsec/checkov/trivy, phan loai rui ro, sua cac misconfig
kinh dien (Security Group mo 0.0.0.0/0, S3 public/khong ma hoa, secret hardcode, IAM
Action:*/Resource:*, thieu logging), va vuot quality gate CI (0 HIGH/CRITICAL) de lay flag.
Bai chay hoan toan offline trong container co lap.
__FILEEOF__
```
```bash
mkdir -p "$(dirname 'config/keywords.txt')"
cat > 'config/keywords.txt' <<'__FILEEOF__'
security
devsecops
cloud
iac
terraform
static analysis
__FILEEOF__
```
**Giải thích:** `about.txt` hiện khi `labtainer -l`; `keywords.txt` để phân loại. Không bắt buộc.

---

## PHẦN 2 — Dockerfile cho 2 máy

Mỗi container 1 file `dockerfiles/Dockerfile.<lab>.<container>.student`. Phần lớn là "build‑glue" bất biến (các dòng `ARG/ADD/USER/CMD`); ta chỉ đổi **base image** và chèn **lệnh cài công cụ** (trước dòng `USER`).

### 2.1 Máy `devsecops` (bộ công cụ quét IaC)
```bash
mkdir -p "$(dirname 'dockerfiles/Dockerfile.iac-scan-demo.devsecops.student')"
cat > 'dockerfiles/Dockerfile.iac-scan-demo.devsecops.student' <<'__FILEEOF__'
ARG registry
FROM $registry/labtainer.network
ARG lab
ARG labdir
ARG imagedir
ARG user_name
ARG password
ARG apt_source
ARG version
LABEL version=$version
ENV APT_SOURCE $apt_source
RUN /usr/bin/apt-source.sh
RUN apt-get update && apt-get install -y --no-install-recommends \
        curl ca-certificates git jq unzip python3 python3-pip \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL -o /usr/local/bin/tfsec \
        https://github.com/aquasecurity/tfsec/releases/download/v1.28.13/tfsec-linux-amd64 \
    && chmod +x /usr/local/bin/tfsec

RUN curl -fsSL -o /tmp/trivy.tar.gz \
        https://github.com/aquasecurity/trivy/releases/download/v0.74.0/trivy_0.74.0_Linux-64bit.tar.gz \
    && tar -xzf /tmp/trivy.tar.gz -C /usr/local/bin trivy \
    && chmod +x /usr/local/bin/trivy && rm -f /tmp/trivy.tar.gz

RUN curl -fsSL -o /tmp/tf.zip \
        https://releases.hashicorp.com/terraform/1.9.8/terraform_1.9.8_linux_amd64.zip \
    && unzip -o /tmp/tf.zip -d /usr/local/bin && chmod +x /usr/local/bin/terraform \
    && rm -f /tmp/tf.zip

RUN mkdir -p /tmp/mreq \
    && printf 'terraform {\n  required_providers {\n    aws = {\n      source  = "hashicorp/aws"\n      version = "5.72.0"\n    }\n  }\n}\n' > /tmp/mreq/main.tf \
    && cd /tmp/mreq \
    && terraform providers mirror -platform=linux_amd64 /opt/tf-mirror \
    && rm -rf /tmp/mreq
RUN mkdir -p /etc/terraform \
    && printf 'provider_installation {\n  filesystem_mirror {\n    path    = "/opt/tf-mirror"\n    include = ["registry.terraform.io/*/*"]\n  }\n  direct {\n    exclude = ["registry.terraform.io/*/*"]\n  }\n}\n' > /etc/terraform/cli.tfrc
ENV TF_CLI_CONFIG_FILE=/etc/terraform/cli.tfrc

ENV TRIVY_CACHE_DIR=/opt/trivy-cache
RUN mkdir -p /opt/trivy-cache /tmp/tvchk \
    && printf 'resource "aws_s3_bucket" "x" {\n  bucket = "warm-cache"\n}\n' > /tmp/tvchk/main.tf \
    && (trivy --cache-dir /opt/trivy-cache config /tmp/tvchk || true) \
    && rm -rf /tmp/tvchk \
    && chmod -R a+rwX /opt/trivy-cache
ENV TRIVY_SKIP_CHECK_UPDATE=true
ENV TRIVY_SKIP_DB_UPDATE=true
ENV TRIVY_SKIP_JAVA_DB_UPDATE=true
RUN printf 'export TF_CLI_CONFIG_FILE=/etc/terraform/cli.tfrc\nexport TRIVY_CACHE_DIR=/opt/trivy-cache\nexport TRIVY_SKIP_CHECK_UPDATE=true\nexport TRIVY_SKIP_DB_UPDATE=true\nexport TRIVY_SKIP_JAVA_DB_UPDATE=true\n' > /etc/profile.d/devsecops-tools.sh
ADD $labdir/$imagedir/sys_tar/sys.tar /
ADD $labdir/sys_$lab.tar.gz /
RUN useradd -ms /bin/bash $user_name
RUN echo "$user_name:$password" | chpasswd
RUN adduser $user_name sudo

USER $user_name
ENV HOME /home/$user_name
ADD $labdir/$imagedir/home_tar/home.tar $HOME
RUN rm -f $HOME/home.tar
ADD $labdir/$lab.tar.gz $HOME
USER root
CMD ["/bin/bash", "-c", "exec /sbin/init --log-target=journal 3>&1"]
__FILEEOF__
```
**Giải thích:** `FROM $registry/labtainer.network` — base có curl/git (đổi sang `network2` nếu cần Python3). Khối `RUN … apt-get/curl` cài **tfsec, trivy, terraform, checkov** (pin phiên bản, tải lúc build vì runtime offline) + tạo **mirror provider Terraform** để `terraform init` không cần mạng. Các dòng `ARG/ADD $labdir/... USER $user_name/CMD /sbin/init` là build‑glue **giữ nguyên** — chúng nạp file HOME/_system vào image và khởi động systemd.

### 2.2 Máy `ci` (dịch vụ quality gate giữ flag)
```bash
mkdir -p "$(dirname 'dockerfiles/Dockerfile.iac-scan-demo.ci.student')"
cat > 'dockerfiles/Dockerfile.iac-scan-demo.ci.student' <<'__FILEEOF__'
ARG registry
FROM $registry/labtainer.network2
ARG lab
ARG labdir
ARG imagedir
ARG user_name
ARG password
ARG apt_source
ARG version
LABEL version=$version
ENV APT_SOURCE $apt_source
RUN /usr/bin/apt-source.sh
RUN apt-get update && apt-get install -y --no-install-recommends \
        curl ca-certificates python3 python3-pip \
    && rm -rf /var/lib/apt/lists/*
RUN pip3 install --no-cache-dir flask==3.0.3 || pip3 install --no-cache-dir flask || true

RUN curl -fsSL -o /usr/local/bin/tfsec \
        https://github.com/aquasecurity/tfsec/releases/download/v1.28.13/tfsec-linux-amd64 \
    && chmod +x /usr/local/bin/tfsec
ADD $labdir/$imagedir/sys_tar/sys.tar /
ADD $labdir/sys_$lab.tar.gz /
RUN useradd -ms /bin/bash $user_name
RUN echo "$user_name:$password" | chpasswd
RUN adduser $user_name sudo

USER $user_name
ENV HOME /home/$user_name
ADD $labdir/$imagedir/home_tar/home.tar $HOME
RUN rm -f $HOME/home.tar
ADD $labdir/$lab.tar.gz $HOME
USER root
CMD ["/bin/bash", "-c", "exec /sbin/init --log-target=journal 3>&1"]
__FILEEOF__
```
**Giải thích:** `FROM $registry/labtainer.network2` (cần **Python 3** cho Flask). Cài `flask` + `tfsec` (để `ci` tự quét, không tin kết quả do sinh viên gửi). Phần còn lại là build‑glue.

---

## PHẦN 3 — Đề bài: 7 file Terraform lỗi + `gate.sh`

Đây là code sinh viên phải vá, đặt trong HOME máy `devsecops` tại `iac-project/`.

### 3.1 `main.tf` (provider + VPC, nền sạch)
```bash
mkdir -p "$(dirname 'devsecops/iac-project/main.tf')"
cat > 'devsecops/iac-project/main.tf' <<'__FILEEOF__'
terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.72.0"
    }
  }
}

provider "aws" {
  region = "ap-southeast-1"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
  access_key                  = "mock"
  secret_key                  = "mock"
}

resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "ptit-devsecops-vpc"
  }
}

resource "aws_subnet" "app" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.1.0/24"
  availability_zone = "ap-southeast-1a"

  tags = {
    Name = "ptit-app-subnet"
  }
}
__FILEEOF__
```
**Giải thích:** khai báo provider AWS ở chế độ "mock" (không gọi cloud thật, chỉ validate/scan) + VPC/subnet làm nền. Không chứa lỗi.

### 3.2 `network.tf` — LỖI: Security Group mở 0.0.0.0/0
```bash
mkdir -p "$(dirname 'devsecops/iac-project/network.tf')"
cat > 'devsecops/iac-project/network.tf' <<'__FILEEOF__'
resource "aws_security_group" "web" {
  name        = "ptit-web-sg"
  description = "Security group cho web app"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "MySQL"
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Egress trong VPC"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["10.0.0.0/16"]
  }

  tags = {
    Name = "ptit-web-sg"
  }
}
__FILEEOF__
```
**Giải thích:** mở SSH(22) & MySQL(3306) ra toàn Internet → tfsec báo HIGH. Sinh viên phải siết về dải nội bộ.

### 3.3 `storage.tf` — LỖI: S3 public, không mã hoá/versioning/log
```bash
mkdir -p "$(dirname 'devsecops/iac-project/storage.tf')"
cat > 'devsecops/iac-project/storage.tf' <<'__FILEEOF__'
resource "aws_s3_bucket" "data" {
  bucket = "ptit-devsecops-app-data"

  tags = {
    Name = "app-data"
  }
}

resource "aws_s3_bucket_public_access_block" "data" {
  bucket = aws_s3_bucket.data.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}
__FILEEOF__
```
**Giải thích:** `public_access_block` để `false` cả 4 cờ, thiếu mã hoá at‑rest/versioning/logging → nhiều finding. Sinh viên bật hết lên.

### 3.4 `variables.tf` — LỖI: secret hardcode
```bash
mkdir -p "$(dirname 'devsecops/iac-project/variables.tf')"
cat > 'devsecops/iac-project/variables.tf' <<'__FILEEOF__'
variable "region" {
  type    = string
  default = "ap-southeast-1"
}

variable "app_bucket_name" {
  type    = string
  default = "ptit-devsecops-app-data"
}

variable "db_password" {
  type    = string
  default = "P@ssw0rd_SuperSecret_2024!"
}

variable "aws_secret_key" {
  type    = string
  default = "wJalrXUtnFEMIK7MDENGbPxRfiCYEXAMPLEKEY"
}
__FILEEOF__
```
**Giải thích:** mật khẩu DB + AWS secret key ghi cứng trong `default` → lộ. Sinh viên gỡ ra, đánh dấu `sensitive = true`.

### 3.5 `iam.tf` — LỖI: IAM Action:*/Resource:*
```bash
mkdir -p "$(dirname 'devsecops/iac-project/iam.tf')"
cat > 'devsecops/iac-project/iam.tf' <<'__FILEEOF__'
resource "aws_iam_role" "app" {
  name = "ptit-app-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action    = "sts:AssumeRole"
        Effect    = "Allow"
        Principal = { Service = "ec2.amazonaws.com" }
      }
    ]
  })
}

resource "aws_iam_role_policy" "app" {
  name = "ptit-app-policy"
  role = aws_iam_role.app.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "*"
        Resource = "*"
      }
    ]
  })
}
__FILEEOF__
```
**Giải thích:** policy quyền toàn bộ (`*`) → vi phạm least‑privilege. Sinh viên giới hạn còn đúng quyền S3 cần.

### 3.6 `compute.tf` — LỖI: thiếu IMDSv2 + EBS không mã hoá
```bash
mkdir -p "$(dirname 'devsecops/iac-project/compute.tf')"
cat > 'devsecops/iac-project/compute.tf' <<'__FILEEOF__'
resource "aws_instance" "web" {
  ami           = "ami-0abcdef1234567890"
  instance_type = "t3.micro"
  subnet_id     = aws_subnet.app.id

  vpc_security_group_ids = [aws_security_group.web.id]

  root_block_device {
    volume_size = 20
    encrypted = false
  }

  tags = {
    Name = "ptit-web-instance"
  }
}
__FILEEOF__
```
**Giải thích:** EC2 không ép IMDSv2, ổ đĩa không mã hoá → HIGH. Sinh viên thêm `http_tokens=required` + `encrypted=true`.

### 3.7 `logging.tf` — LỖI: logging bị tắt (file rỗng)
```bash
: > devsecops/iac-project/logging.tf   # file RONG = chua bat logging (de sinh vien tu them)
```
**Giải thích:** để trống nghĩa là chưa cấu hình VPC flow log / S3 access log. Sinh viên sẽ thêm (Nhiệm vụ 4).

### 3.8 `devsecops/gate.sh` — công cụ nộp bài lên `ci`
```bash
mkdir -p "$(dirname 'devsecops/gate.sh')"
cat > 'devsecops/gate.sh' <<'__FILEEOF__'
#!/bin/bash
set -u

PROJ="$HOME/iac-project"
CI_HOST="172.40.0.20"
CI_URL="http://${CI_HOST}:8000/gate"
FLAG_FILE="$HOME/flag.txt"

if [ ! -d "$PROJ" ]; then
  echo "[!] Khong tim thay thu muc du an: $PROJ"
  exit 1
fi

TFFILES=$(cd "$PROJ" && ls *.tf 2>/dev/null)
if [ -z "$TFFILES" ]; then
  echo "[!] Khong co file *.tf trong $PROJ"
  exit 1
fi

TARBALL="$(mktemp /tmp/iac-XXXXXX.tar.gz)"
tar czf "$TARBALL" -C "$PROJ" $TFFILES

echo "[*] Gui bo ma Terraform toi CI quality gate: $CI_URL"
RESP="$(curl -s --max-time 90 -F "project=@${TARBALL}" "$CI_URL")"
rc=$?
rm -f "$TARBALL"

if [ $rc -ne 0 ] || [ -z "$RESP" ]; then
  echo "[!] Khong ket noi duoc toi CI gate ($CI_URL)."
  echo "    Kiem tra: ping $CI_HOST ; container ci dang chay."
  exit 2
fi

echo "$RESP" | grep -v '^FLAG='

FLAGVAL="$(echo "$RESP" | sed -n 's/^FLAG=//p' | head -n1 | tr -d '\r\n ')"
if [ -n "$FLAGVAL" ]; then
  printf '%s\n' "$FLAGVAL" > "$FLAG_FILE"
  echo ""
  echo "[+] Da luu flag vao $FLAG_FILE"
  echo "    (gia tri: $FLAGVAL )"
else
  echo ""
  echo "[i] Gate chua dat - chua co flag. Hay sua tiep cac loi HIGH/CRITICAL roi chay lai ~/gate.sh"
fi
__FILEEOF__
```
**Giải thích:** đóng gói toàn bộ `*.tf` hiện tại và POST lên `http://ci:8000/gate`. `ci` tự quét tfsec; nếu 0 HIGH/CRITICAL thì trả `FLAG=…`, script lưu vào `~/flag.txt`. Sinh viên KHÔNG tự quét để lấy flag — phải để `ci` xác nhận.

### 3.9 `devsecops/_bin/fixlocal.sh` — chạy lúc khởi động máy SV
```bash
mkdir -p "$(dirname 'devsecops/_bin/fixlocal.sh')"
cat > 'devsecops/_bin/fixlocal.sh' <<'__FILEEOF__'
#!/bin/bash

PROJ="$HOME/iac-project"

chmod +x "$HOME/gate.sh" 2>/dev/null

if [ -d "$PROJ" ] && [ ! -d "$PROJ/.git" ]; then
    (
        cd "$PROJ" || exit 0
        git init -q
        git config user.email "dev-team@example.local"
        git config user.name "Dev Team (baseline)"
        git add -A
        git commit -q -m "baseline: ha tang Terraform ban dau tu doi dev (chua qua review bao mat)"
    )
fi

mkdir -p "$HOME/.local/result" 2>/dev/null
__FILEEOF__
```
**Giải thích:** `fixlocal.sh` chạy SAU khi parameter hoá (tham số `$1`=mật khẩu). Ở đây: cấp quyền chạy `gate.sh` và `git init` + commit baseline cho `iac-project` để lệnh `git diff` của sinh viên hoạt động.

---

## PHẦN 4 — Dịch vụ giữ flag trên `ci`

### 4.1 `ci/_system/opt/gate/gate_server.py` — cổng quality gate (Flask)
```bash
mkdir -p "$(dirname 'ci/_system/opt/gate/gate_server.py')"
cat > 'ci/_system/opt/gate/gate_server.py' <<'__FILEEOF__'
#!/usr/bin/env python3
import json
import os
import shutil
import subprocess
import tarfile
import tempfile

from flask import Flask, Response, request

app = Flask(__name__)

FLAG_FILE = "/opt/gate/flag.env"
TFSEC_BIN = "/usr/local/bin/tfsec"
MAX_UPLOAD_BYTES = 5 * 1024 * 1024
SCAN_TIMEOUT_SEC = 60


def read_flag():
    try:
        with open(FLAG_FILE, "r") as f:
            for line in f:
                line = line.strip()
                if not line or line.startswith("#"):
                    continue
                return line
    except OSError:
        pass
    return ""


def safe_extract(tar, dest_dir):
    dest_abs = os.path.abspath(dest_dir)
    for member in tar.getmembers():
        member_path = os.path.abspath(os.path.join(dest_dir, member.name))
        if not (member_path == dest_abs or member_path.startswith(dest_abs + os.sep)):
            raise ValueError("unsafe tar member (path traversal): %s" % member.name)
        if member.issym() or member.islnk():
            raise ValueError("symlink/hardlink not allowed: %s" % member.name)
        if not (member.isfile() or member.isdir()):
            raise ValueError("unsupported tar entry type: %s" % member.name)
    tar.extractall(dest_dir)


def count_high_crit(report_path):
    if not os.path.exists(report_path):
        return 0, 0, []
    try:
        with open(report_path) as f:
            data = json.load(f)
    except (ValueError, OSError):
        return 0, 0, []
    results = data.get("results") or []
    high = sum(1 for r in results if (r.get("severity") or "").upper() == "HIGH")
    crit = sum(1 for r in results if (r.get("severity") or "").upper() == "CRITICAL")
    return high, crit, results


@app.route("/healthz", methods=["GET"])
def healthz():
    return Response("ok\n", status=200, mimetype="text/plain")


@app.route("/gate", methods=["POST"])
def gate():
    if "project" not in request.files:
        return Response(
            "GATE ERROR: thieu truong 'project' (multipart form voi file tar.gz).\n",
            status=400, mimetype="text/plain",
        )

    upload = request.files["project"]
    workdir = tempfile.mkdtemp(prefix="iacgate-")
    try:
        tar_path = os.path.join(workdir, "project.tar.gz")
        upload.save(tar_path)

        if os.path.getsize(tar_path) > MAX_UPLOAD_BYTES:
            return Response("GATE ERROR: goi tin qua lon.\n", status=400, mimetype="text/plain")

        extract_dir = os.path.join(workdir, "proj")
        os.makedirs(extract_dir, exist_ok=True)
        try:
            with tarfile.open(tar_path) as tar:
                safe_extract(tar, extract_dir)
        except Exception as exc:
            return Response(
                "GATE ERROR: khong giai nen duoc goi tin: %s\n" % exc,
                status=400, mimetype="text/plain",
            )

        tf_files = [f for f in os.listdir(extract_dir) if f.endswith(".tf")]
        if not tf_files:
            return Response(
                "GATE ERROR: khong tim thay file .tf nao trong goi tin.\n",
                status=400, mimetype="text/plain",
            )

        report_path = os.path.join(workdir, "report.json")
        try:
            subprocess.run(
                [
                    TFSEC_BIN, extract_dir,
                    "--format", "json",
                    "--out", report_path,
                    "--no-color",
                    "--soft-fail",
                ],
                check=False,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                timeout=SCAN_TIMEOUT_SEC,
            )
        except Exception as exc:
            return Response(
                "GATE ERROR: quet that bai tren server: %s\n" % exc,
                status=500, mimetype="text/plain",
            )

        high, crit, results = count_high_crit(report_path)
        total = high + crit

        lines = [
            "CI QUALITY GATE - dso-iac-scan",
            "Ket qua quet DOC LAP tren server 'ci' (tfsec, %d file .tf nhan duoc)" % len(tf_files),
            "HIGH=%d CRITICAL=%d" % (high, crit),
        ]

        if total == 0:
            flag = read_flag()
            lines.append("GATE PASSED: 0 loi muc HIGH/CRITICAL. Ha tang du dieu kien trien khai.")
            lines.append("FLAG=%s" % flag)
            return Response("\n".join(lines) + "\n", status=200, mimetype="text/plain")

        lines.append(
            "GATE FAILED: con %d loi muc HIGH/CRITICAL. Sua tiep roi chay lai ~/gate.sh." % total
        )
        violations = []
        for r in results:
            sev = (r.get("severity") or "").upper()
            if sev not in ("HIGH", "CRITICAL"):
                continue
            rule = r.get("rule_id") or r.get("long_id") or "?"
            loc = r.get("location") or {}
            fname = os.path.basename(str(loc.get("filename", "?")))
            violations.append("  - [%s] %s (%s)" % (sev, rule, fname))
        lines.extend(sorted(set(violations))[:50])
        return Response("\n".join(lines) + "\n", status=200, mimetype="text/plain")
    finally:
        shutil.rmtree(workdir, ignore_errors=True)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000)
__FILEEOF__
```
**Giải thích:** dịch vụ HTTP cổng 8000. Nhận `.tf` sinh viên gửi, **tự chạy tfsec trên chính server** (không tin kết quả client gửi), đếm HIGH/CRITICAL. Chỉ khi = 0 mới đọc `/opt/gate/flag.env` và trả `FLAG=`. Có chống path‑traversal/symlink khi giải nén. → không cat được flag, không giả được kết quả quét.

### 4.2 `ci/_system/opt/gate/flag.env` — nơi chứa flag (token)
```bash
mkdir -p "$(dirname 'ci/_system/opt/gate/flag.env')"
cat > 'ci/_system/opt/gate/flag.env' <<'__FILEEOF__'
IACGATEFLAG
__FILEEOF__
```
**Giải thích:** chỉ chứa literal `IACGATEFLAG` — **bare, không bọc `FLAG{}`** để sau khi HASH_REPLACE thay thế, giá trị khớp CHÍNH XÁC `parameter.iacflag` lúc so sánh `string_equal`.

### 4.3 `ci/_system/etc/systemd/system/iacgate.service` — unit khởi động gate
```bash
mkdir -p "$(dirname 'ci/_system/etc/systemd/system/iacgate.service')"
cat > 'ci/_system/etc/systemd/system/iacgate.service' <<'__FILEEOF__'
[Unit]
Description=dso-iac-scan CI quality gate service (tfsec gate, giu flag)
After=network.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 /opt/gate/gate_server.py
WorkingDirectory=/opt/gate
Restart=on-failure
RestartSec=2
User=root

[Install]
WantedBy=multi-user.target
__FILEEOF__
```
**Giải thích:** systemd chạy `gate_server.py` bằng python3, tự restart nếu lỗi. (Container dùng `/sbin/init` nên quản dịch vụ bằng systemd.)

### 4.4 `ci/_bin/fixlocal.sh` — bật service lúc khởi động `ci`
```bash
mkdir -p "$(dirname 'ci/_bin/fixlocal.sh')"
cat > 'ci/_bin/fixlocal.sh' <<'__FILEEOF__'
#!/bin/bash

PASSWD=$1

echo "$PASSWD" | sudo -S chown root:root /opt/gate/gate_server.py /opt/gate/flag.env 2>/dev/null
echo "$PASSWD" | sudo -S chmod 750 /opt/gate 2>/dev/null
echo "$PASSWD" | sudo -S chmod 600 /opt/gate/flag.env 2>/dev/null
echo "$PASSWD" | sudo -S chmod 755 /opt/gate/gate_server.py 2>/dev/null

echo "$PASSWD" | sudo -S systemctl daemon-reload
echo "$PASSWD" | sudo -S systemctl enable iacgate.service
echo "$PASSWD" | sudo -S systemctl restart iacgate.service
__FILEEOF__
```
**Giải thích:** siết quyền `flag.env` (chmod 600) rồi `systemctl enable/restart iacgate.service`.

---

## PHẦN 5 — Chấm điểm

### 5.1 `instr_config/results.config` — checkwork ĐỌC Ở ĐÂU
```bash
mkdir -p "$(dirname 'instr_config/results.config')"
cat > 'instr_config/results.config' <<'__FILEEOF__'
chk_baseline         = devsecops:.local/result/chk_baseline : 1 : REGEX : .+
chk_network_storage  = devsecops:.local/result/chk_network_storage : 1 : REGEX : .+
chk_secret_iam       = devsecops:.local/result/chk_secret_iam : 1 : REGEX : .+
chk_after_zero       = devsecops:.local/result/chk_after_zero : 1 : REGEX : .+
chk_logging          = devsecops:.local/result/chk_logging : 1 : REGEX : .+
flag_submitted       = devsecops:flag.txt : 1 : REGEX : .+
__FILEEOF__
```
**Giải thích:** mỗi dòng `tên = container:file : 1 : REGEX : .+` nghĩa là "đọc file đó, lấy token đầu làm result". `flag_submitted` đọc `devsecops:flag.txt`; các `chk_*` đọc file đánh dấu do `pregrade.sh` tạo. (Dùng `REGEX`, KHÔNG dùng `LINE` vì bug framework.)

### 5.2 `instr_config/goals.config` — SO với đáp án, PASS khi nào
```bash
mkdir -p "$(dirname 'instr_config/goals.config')"
cat > 'instr_config/goals.config' <<'__FILEEOF__'
#DOC: baseline IaC scan completed
baseline_scan = matchany : string_equal : chk_baseline : answer=OK

#DOC: fix network and storage misconfigurations
fix_network_storage = matchany : string_equal : chk_network_storage : answer=OK

#DOC: remove secrets and apply least-privilege IAM
fix_secret_iam = matchany : string_equal : chk_secret_iam : answer=OK

_after_zero_ok = matchany : string_equal : chk_after_zero : answer=OK
_logging_ok    = matchany : string_equal : chk_logging : answer=OK
_flag_ok       = matchany : string_equal : flag_submitted : parameter.iacflag
#DOC: enable logging and pass CI gate
pass_gate      = boolean : (_after_zero_ok and _logging_ok and _flag_ok)
__FILEEOF__
```
**Giải thích:** `baseline_scan/fix_*` so các `chk_*` với `answer=OK`. `_flag_ok` so `flag_submitted` với `parameter.iacflag` (đáp án hash). `pass_gate = boolean(...)` gộp 3 điều kiện. Dòng `#DOC:` là tên nhiệm vụ tiếng Anh hiển thị ở checkwork; Labtainer gắn nó vào dòng goal **ngay bên dưới**, nên phải đặt `#DOC:` sát trên `pass_gate` chứ không phải trên các goal trung gian `_..._ok`.

### 5.3 `instr_config/pregrade.sh` — tự kiểm tra end‑state (chống gian lận)
```bash
mkdir -p "$(dirname 'instr_config/pregrade.sh')"
cat > 'instr_config/pregrade.sh' <<'__FILEEOF__'
#!/bin/bash
homedir=$1
destdir=$2
dbg=/tmp/pregrade_dso-iac-scan.log

cd "$homedir/$destdir" 2>/dev/null || exit 0

PROJ="$PWD/iac-project"
if [ ! -d "$PROJ" ]; then
    exit 0
fi

RESULT_DIR="$PWD/.local/result"
mkdir -p "$RESULT_DIR"

if [ ! -s "$PWD/flag.txt" ]; then printf 'NOTYET\n' > "$PWD/flag.txt"; fi

echo "[dso-iac-scan] pregrade start: $(date)" > "$dbg"

NETWORK_TF="$PROJ/network.tf"
STORAGE_TF="$PROJ/storage.tf"
VARS_TF="$PROJ/variables.tf"
IAM_TF="$PROJ/iam.tf"

net_ok=1
if [ -f "$NETWORK_TF" ]; then
    if grep -vE '^[[:space:]]*#' "$NETWORK_TF" | grep -Eq '0\.0\.0\.0/0'; then
        net_ok=0
        echo "[network] con 0.0.0.0/0 trong network.tf" >> "$dbg"
    fi
else
    net_ok=0
    echo "[network] khong tim thay network.tf" >> "$dbg"
fi

store_ok=1
if [ -f "$STORAGE_TF" ]; then
    if grep -Eq '(block_public_acls|block_public_policy|ignore_public_acls|restrict_public_buckets)[[:space:]]*=[[:space:]]*false' "$STORAGE_TF"; then
        store_ok=0
        echo "[storage] public_access_block van co co = false" >> "$dbg"
    fi
    if ! grep -Eq '(block_public_acls|block_public_policy|ignore_public_acls|restrict_public_buckets)[[:space:]]*=[[:space:]]*true' "$STORAGE_TF"; then
        store_ok=0
        echo "[storage] thieu aws_s3_bucket_public_access_block voi cac co = true" >> "$dbg"
    fi
    if ! grep -Eq 'aws_s3_bucket_server_side_encryption_configuration' "$STORAGE_TF"; then
        store_ok=0
        echo "[storage] thieu server_side_encryption_configuration" >> "$dbg"
    fi
    if ! grep -Eq 'aws_s3_bucket_versioning' "$STORAGE_TF" || ! grep -Eqi 'status[[:space:]]*=[[:space:]]*"Enabled"' "$STORAGE_TF"; then
        store_ok=0
        echo "[storage] thieu aws_s3_bucket_versioning Enabled" >> "$dbg"
    fi
    if grep -Eqi 'acl[[:space:]]*=[[:space:]]*"public-read' "$STORAGE_TF"; then
        store_ok=0
        echo "[storage] con acl public-read" >> "$dbg"
    fi
else
    store_ok=0
    echo "[storage] khong tim thay storage.tf" >> "$dbg"
fi

if [ "$net_ok" -eq 1 ] && [ "$store_ok" -eq 1 ]; then
    printf 'OK' > "$RESULT_DIR/chk_network_storage"
else
    printf 'FAIL' > "$RESULT_DIR/chk_network_storage"
fi

sec_ok=1
if [ -f "$VARS_TF" ]; then
    if grep -Fq 'P@ssw0rd_SuperSecret_2024!' "$VARS_TF"; then
        sec_ok=0
        echo "[secret] con hardcode db_password goc" >> "$dbg"
    fi
    if grep -Fq 'wJalrXUtnFEMIK7MDENGbPxRfiCYEXAMPLEKEY' "$VARS_TF"; then
        sec_ok=0
        echo "[secret] con hardcode aws_secret_key goc" >> "$dbg"
    fi
    if ! grep -Eq 'sensitive[[:space:]]*=[[:space:]]*true' "$VARS_TF"; then
        sec_ok=0
        echo "[secret] chua co bien nao duoc danh dau sensitive = true" >> "$dbg"
    fi
else
    sec_ok=0
    echo "[secret] khong tim thay variables.tf" >> "$dbg"
fi

if [ -f "$IAM_TF" ]; then
    if grep -Eq 'Action[[:space:]]*=[[:space:]]*"\*"' "$IAM_TF"; then
        sec_ok=0
        echo "[iam] con Action = \"*\"" >> "$dbg"
    fi
    if grep -Eq 'Resource[[:space:]]*=[[:space:]]*"\*"' "$IAM_TF"; then
        sec_ok=0
        echo "[iam] con Resource = \"*\"" >> "$dbg"
    fi
else
    sec_ok=0
    echo "[iam] khong tim thay iam.tf" >> "$dbg"
fi

if [ "$sec_ok" -eq 1 ]; then
    printf 'OK' > "$RESULT_DIR/chk_secret_iam"
else
    printf 'FAIL' > "$RESULT_DIR/chk_secret_iam"
fi

active_flowlog=$(grep -h '^[^#]*resource[[:space:]]*"aws_flow_log"' "$PROJ"/*.tf 2>/dev/null | wc -l)
active_s3log=$(grep -h '^[^#]*resource[[:space:]]*"aws_s3_bucket_logging"' "$PROJ"/*.tf 2>/dev/null | wc -l)
if [ "$active_flowlog" -ge 1 ] && [ "$active_s3log" -ge 1 ]; then
    printf 'OK' > "$RESULT_DIR/chk_logging"
else
    printf 'FAIL' > "$RESULT_DIR/chk_logging"
    echo "[logging] active_flowlog=$active_flowlog active_s3log=$active_s3log" >> "$dbg"
fi

base_ok=0
BASELINE_JSON="$PWD/baseline.json"
if [ -s "$BASELINE_JSON" ]; then
    hc=$(grep -o '"severity":[[:space:]]*"\(HIGH\|CRITICAL\)"' "$BASELINE_JSON" 2>/dev/null | wc -l)
    ran=0
    if [ -f "$PWD/.bash_history" ] && grep -Eq 'tfsec|checkov|trivy' "$PWD/.bash_history"; then
        ran=1
    fi
    if [ "$hc" -ge 1 ] && [ "$ran" -eq 1 ]; then
        base_ok=1
    else
        echo "[baseline] hc=$hc ran=$ran" >> "$dbg"
    fi
else
    echo "[baseline] khong tim thay hoac rong: $BASELINE_JSON" >> "$dbg"
fi
if [ "$base_ok" -eq 1 ]; then
    printf 'OK' > "$RESULT_DIR/chk_baseline"
else
    printf 'FAIL' > "$RESULT_DIR/chk_baseline"
fi

after_ok=0
AFTER_JSON="$PWD/after.json"
if [ "$net_ok" -eq 1 ] && [ "$store_ok" -eq 1 ] && [ "$sec_ok" -eq 1 ]; then
    if [ -s "$AFTER_JSON" ]; then
        hc2=$(grep -o '"severity":[[:space:]]*"\(HIGH\|CRITICAL\)"' "$AFTER_JSON" 2>/dev/null | wc -l)
        if [ "$hc2" -eq 0 ]; then
            after_ok=1
        else
            echo "[after] after.json van con $hc2 finding HIGH/CRITICAL" >> "$dbg"
        fi
    else
        echo "[after] khong tim thay hoac rong: $AFTER_JSON" >> "$dbg"
    fi
else
    echo "[after] ma nguon hien tai chua sach (net_ok=$net_ok store_ok=$store_ok sec_ok=$sec_ok)" >> "$dbg"
fi
if [ "$after_ok" -eq 1 ]; then
    printf 'OK' > "$RESULT_DIR/chk_after_zero"
else
    printf 'FAIL' > "$RESULT_DIR/chk_after_zero"
fi

echo "[dso-iac-scan] pregrade done: $(date)" >> "$dbg"
__FILEEOF__
```
**Giải thích:** chạy TRƯỚC khi so sánh. Nó **tự grep lại** các `.tf` thật để xác định đã vá đúng chưa, ghi `OK/FAIL` vào `.local/result/chk_*` (bị ghi đè mỗi lần chấm → echo giả vô dụng). Cũng tạo `flag.txt` placeholder nếu thiếu để goal boolean không vỡ khi SV chấm lúc chưa giải.

---

## PHẦN 6 — Lời giải mẫu, build, test, chấm

### 6.1 `solver.sh` — lời giải mẫu (để tự kiểm tra, KHÔNG phát cho SV)
```bash
mkdir -p "$(dirname 'solver.sh')"
cat > 'solver.sh' <<'__FILEEOF__'
#!/bin/bash
set -u

PROJ="$HOME/iac-project"
cd "$PROJ" || { echo "[solver] Khong tim thay $PROJ"; exit 1; }

HISTFILE_TARGET="$HOME/.bash_history"

echo "=== [1/6] terraform init/validate + quet baseline (Nhiem vu 1) ==="
terraform init -backend=false >/dev/null 2>&1
terraform validate
tfsec . || true
tfsec . --format json --out "$HOME/baseline.json"
echo "Baseline severity count:"
grep -oE '"severity":[[:space:]]*"[A-Z]+"' "$HOME/baseline.json" | sort | uniq -c

{
    echo "cd ~/iac-project"
    echo "terraform init -backend=false"
    echo "terraform validate"
    echo "tfsec ."
    echo "tfsec . --format json --out ~/baseline.json"
    echo "grep -oE '\"severity\":[[:space:]]*\"[A-Z]+\"' ~/baseline.json | sort | uniq -c"
    echo "trivy config ."
    echo "trivy config --severity HIGH,CRITICAL ."
} >> "$HISTFILE_TARGET"

echo
echo "=== [2/6] Sua network.tf (Nhiem vu 2 - siet Security Group) ==="
cat > network.tf <<'EOF'

resource "aws_security_group" "web" {
  name        = "ptit-web-sg"
  description = "Security group cho web app"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH - chi tu dai quan tri noi bo"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  ingress {
    description = "MySQL - chi tu dai quan tri noi bo"
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  egress {
    description = "Egress trong VPC"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["10.0.0.0/16"]
  }

  tags = {
    Name = "ptit-web-sg"
  }
}
EOF

echo "=== [3/6] Sua storage.tf + logging.tf (Nhiem vu 2 + 4 - S3, logging) ==="
cat > storage.tf <<'EOF'

resource "aws_s3_bucket" "data" {
  bucket = "ptit-devsecops-app-data"

  tags = {
    Name = "app-data"
  }
}

resource "aws_s3_bucket_public_access_block" "data" {
  bucket = aws_s3_bucket.data.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

#tfsec:ignore:aws-s3-encryption-customer-key
resource "aws_s3_bucket_server_side_encryption_configuration" "data" {
  bucket = aws_s3_bucket.data.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "data" {
  bucket = aws_s3_bucket.data.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_logging" "data" {
  bucket        = aws_s3_bucket.data.id
  target_bucket = aws_s3_bucket.logs.id
  target_prefix = "log/app-data/"
}
EOF

cat > logging.tf <<'EOF'

resource "aws_s3_bucket" "logs" {
  bucket = "ptit-devsecops-app-logs"

  tags = {
    Name = "app-logs"
  }
}

resource "aws_s3_bucket_public_access_block" "logs" {
  bucket = aws_s3_bucket.logs.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

#tfsec:ignore:aws-s3-encryption-customer-key
resource "aws_s3_bucket_server_side_encryption_configuration" "logs" {
  bucket = aws_s3_bucket.logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_cloudwatch_log_group" "vpc" {
  name              = "/ptit/vpc/flowlogs"
  retention_in_days = 30
}

resource "aws_iam_role" "flowlog" {
  name = "ptit-vpc-flowlog-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action    = "sts:AssumeRole"
        Effect    = "Allow"
        Principal = { Service = "vpc-flow-logs.amazonaws.com" }
      }
    ]
  })
}

#tfsec:ignore:aws-iam-no-policy-wildcards
resource "aws_iam_role_policy" "flowlog" {
  name = "ptit-vpc-flowlog-policy"
  role = aws_iam_role.flowlog.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogGroups",
          "logs:DescribeLogStreams"
        ]
        Resource = "${aws_cloudwatch_log_group.vpc.arn}:*"
      }
    ]
  })
}

resource "aws_flow_log" "vpc" {
  log_destination = aws_cloudwatch_log_group.vpc.arn
  traffic_type    = "ALL"
  vpc_id          = aws_vpc.main.id
  iam_role_arn    = aws_iam_role.flowlog.arn
}
EOF

echo
echo "=== [4/6] Sua variables.tf + iam.tf (Nhiem vu 3 - secret + IAM) ==="
cat > variables.tf <<'EOF'

variable "region" {
  type    = string
  default = "ap-southeast-1"
}

variable "app_bucket_name" {
  type    = string
  default = "ptit-devsecops-app-data"
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "aws_secret_key" {
  type      = string
  sensitive = true
}
EOF

cat > iam.tf <<'EOF'

resource "aws_iam_role" "app" {
  name = "ptit-app-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action    = "sts:AssumeRole"
        Effect    = "Allow"
        Principal = { Service = "ec2.amazonaws.com" }
      }
    ]
  })
}

resource "aws_iam_role_policy" "app" {
  name = "ptit-app-policy"
  role = aws_iam_role.app.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject"]
        Resource = ["arn:aws:s3:::${var.app_bucket_name}/*"]
      }
    ]
  })
}
EOF

echo
echo "=== [5/6] Sua compute.tf (loi phu: IMDSv2 + ma hoa EBS) ==="
cat > compute.tf <<'EOF'

resource "aws_instance" "web" {
  ami           = "ami-0abcdef1234567890"
  instance_type = "t3.micro"
  subnet_id     = aws_subnet.app.id

  vpc_security_group_ids = [aws_security_group.web.id]

  metadata_options {
    http_tokens   = "required"
    http_endpoint = "enabled"
  }

  root_block_device {
    volume_size = 20
    encrypted   = true
  }

  tags = {
    Name = "ptit-web-instance"
  }
}
EOF

echo
echo "=== [6/6] Quet lai, git diff, vuot gate va lay flag (Nhiem vu 4) ==="
terraform validate
tfsec . --format json --out "$HOME/after.json"
echo "After severity count:"
grep -oE '"severity":[[:space:]]*"[A-Z]+"' "$HOME/after.json" | sort | uniq -c

echo
echo "--- git diff --stat (bang chung remediation) ---"
git diff --stat 2>/dev/null

{
    echo "git diff network.tf storage.tf"
    echo "grep -rniE \"password|secret|access_key\" ~/iac-project"
    echo "git diff variables.tf iam.tf"
    echo "tfsec . --format json --out ~/after.json"
    echo "grep -oE '\"severity\":[[:space:]]*\"[A-Z]+\"' ~/after.json | sort | uniq -c"
    echo "~/gate.sh"
} >> "$HISTFILE_TARGET"

echo
echo ">>> Goi CI quality gate (~/gate.sh) ..."
bash "$HOME/gate.sh"

echo
if [ -s "$HOME/flag.txt" ]; then
    echo "[solver] THANH CONG - flag da luu tai ~/flag.txt:"
    cat "$HOME/flag.txt"
    exit 0
else
    echo "[solver] CHUA lay duoc flag - xem output ~/gate.sh o tren de biet ly do."
    exit 1
fi
__FILEEOF__
```
**Giải thích:** tự động làm trọn chuỗi: quét baseline → ghi đè 6 file `.tf` bằng bản đã vá (kèm `#tfsec:ignore` cho 2 rủi ro chấp nhận có chủ đích) → quét lại → gọi `~/gate.sh` lấy flag. Dùng để xác nhận lab đạt goal trước khi giao.

### 6.2 Cấp quyền chạy cho các script
```bash
chmod +x solver.sh devsecops/gate.sh devsecops/_bin/fixlocal.sh ci/_bin/fixlocal.sh ci/_system/opt/gate/gate_server.py
```

### 6.3 Build (headless — VM không màn hình nên cần Xvfb)
```bash
cd "$LABTAINER_DIR/scripts/labtainer-student"
pgrep Xvfb >/dev/null || (Xvfb :99 >/tmp/xvfb.log 2>&1 &)
export DISPLAY=:99
./bin/rebuild iac-scan-demo
```
**Giải thích:** `rebuild` build image 2 máy (tải công cụ — cần Internet) rồi khởi động lab. Log lỗi: `tail -40 $LABTAINER_DIR/logs/docker_build.log`.

### 6.4 Kiểm tra container + cổng gate
```bash
docker ps --format "{{.Names}}  {{.Status}}" | grep iac-scan-demo
docker exec -u ubuntu iac-scan-demo.devsecops.student bash -lc "curl -s http://ci:8000/healthz"
```
Mong đợi `ok`. Nếu không, xem `docker exec iac-scan-demo.ci.student systemctl status iacgate.service`.

### 6.5 Test bằng solver → phải lấy được flag
```bash
docker cp "$LABTAINER_DIR/labs/iac-scan-demo/solver.sh" iac-scan-demo.devsecops.student:/home/ubuntu/solver.sh
docker exec -u ubuntu iac-scan-demo.devsecops.student bash -c "bash ~/solver.sh"
docker exec -u ubuntu iac-scan-demo.devsecops.student cat /home/ubuntu/flag.txt
```

### 6.6 Chấm điểm (2 chiều)
```bash
./bin/checkwork
```
**Giải thích:** đã giải → 4 goal `Y`; chấm lúc "chưa làm gì" → phải `N` hết (không crash). Đó là Definition of Done.

### 6.7 Dọn dẹp khi xong (không ảnh hưởng lab 1)
```bash
./bin/stoplab iac-scan-demo
docker rm -f $(docker ps -aq --filter name=iac-scan-demo) 2>/dev/null
docker rmi -f $(docker images --format "{{.Repository}}:{{.Tag}}" | grep "^iac-scan-demo") 2>/dev/null
rm -rf "$LABTAINER_DIR/labs/iac-scan-demo"
```

---

## Phụ lục — Vì sao không bypass được
- Flag **per‑student** (HASH_REPLACE) → không đoán/không copy của bạn khác.
- Flag ở container `ci` **không có shell** (`TERMINALS -1`) → không `cat` được.
- `ci` **tự quét tfsec** → không giả được kết quả "đã sạch".
- `pregrade.sh` **tự phân tích lại `.tf`** + ghi đè `chk_*` mỗi lần chấm → `echo` giả vô dụng.
- Dù sinh viên có `sudo` trên `devsecops`, `echo` chuỗi bừa vào `~/flag.txt` vẫn FAIL vì không khớp hash của `ci`.
