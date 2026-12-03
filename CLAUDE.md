# Ngữ cảnh dự án — Đồ án tốt nghiệp DevSecOps/Labtainer

> File này tóm tắt toàn bộ ngữ cảnh dự án để một phiên Claude bất kỳ (kể cả tài khoản khác, không có bộ nhớ) mở thư mục này là hiểu được ngay. Claude Code tự nạp `CLAUDE.md`; nếu cần, cứ yêu cầu "rà soát dự án" và đọc kèm `git log`, thư mục `bao-cao-do-an/` và `noi-dung-lab/labs/`.

## 1. Đề tài và nhóm

- **Đề tài:** Nghiên cứu, xây dựng bộ bài thực hành cho học phần **Nhập môn DevOps** — 10 bài lab DevSecOps chạy trên nền tảng **Labtainer** (container, chấm điểm tự động, offline).
- **Trường:** Học viện Công nghệ Bưu chính Viễn thông (PTIT), Khoa An toàn thông tin.
- **Sinh viên:** Lê Thành Nam (B22DCAT202), Nguyễn Hồng Minh (B22DCAT190). **GVHD:** TS. Đinh Trường Duy. Học kỳ 1, năm học 2026–2027.
- **Repo:** `github.com/namlt04/do-an-2026`, nhánh `master`.

## 2. Bố cục thư mục chính

| Đường dẫn | Nội dung |
|---|---|
| `noi-dung-lab/labs/devops-*/` | **Mã nguồn 10 bài lab** Labtainer (bản chính thức, tên `devops-*`) |
| `noi-dung-lab/labs-gui/` | Bản hybrid GUI (chuyển sang Firefox) cho một số bài — **chưa đồng bộ hết** |
| `imodule/` | File `.tar` đóng gói từng bài để phân phối qua lệnh `imodule` |
| `bao-cao-do-an/Bao-cao-do-an-tot-nghiep.docx` | **Báo cáo đồ án chính** (deliverable chính) |
| `bao-cao-do-an/anh-lab/` | Ảnh terminal chụp khi làm từng bài (`l<N>_*`) |
| `bao-cao-do-an/anh-lab-gui/` | Ảnh thao tác Firefox 5 bài có GUI (`l<N>_g*`) |
| `bao-cao-do-an/anh-nguyen-lieu/` | Ảnh chụp file cấu hình "nguyên liệu" từng bài trên VM (`m<N>_*`) |
| `slide-bao-cao/` | Slide báo cáo (pptx) |
| `noi-dung-lab/huong-dan-bao-cao/` | 10 docx hướng dẫn lab (tài liệu phát cho sinh viên) |
| `Mẫu.docx` | Mẫu định dạng (style BTL-*) dùng để dựng báo cáo/hướng dẫn |
| `solver/` | `solver.sh` của từng bài (lời giải tự động, tách riêng, không để trong lab) |
| `bao-cao-tuan-1..5/`, `bao-cao-labs/` | Báo cáo tiến độ các tuần |

## 3. Mười bài lab

Thứ tự bài = độ khó tăng dần. Mỗi bài theo mô hình **tấn công rồi phòng thủ**, flag/credential tham số hóa theo mã sinh viên, mạng riêng (172.31–172.40.0.0/24).

| # | Mã bài | Chủ đề | Công cụ chính |
|---|---|---|---|
| 1 | devops-iac-scan | Bảo mật hạ tầng mô tả bằng mã (IaC) | tfsec, Trivy, Terraform |
| 2 | devops-image-scan | Secret sót trong layer image | docker, Trivy |
| 3 | devops-secrets-git | Secret lộ trong lịch sử Git | git, gitleaks, mc (MinIO) |
| 4 | devops-supplychain-sca | SBOM + lỗ hổng phụ thuộc (EJS RCE) | Syft, Trivy, npm, Firefox |
| 5 | devops-s3-misconfig | Bucket lưu trữ cấu hình sai | aws-cli, mc, MinIO, Firefox |
| 6 | devops-waf-crs | Tường lửa ứng dụng web | Caddy+Coraza, OWASP CRS, nikto, Firefox |
| 7 | devops-ssrf-imds | SSRF tới dịch vụ metadata cloud (**bài tiêu biểu**) | Firefox, curl, aws-cli, MinIO |
| 8 | devops-cicd-jenkins | Bảo mật máy chủ CI/CD | Jenkins, Docker Registry, Firefox |
| 9 | devops-docker-escape | Thoát khỏi container | docker, Docker-in-Docker |
| 10 | devops-k8s-rbac | Phân quyền RBAC trong Kubernetes | kubectl, k3s |

Bài có giao diện (Firefox trong container): **4, 5, 6, 7, 8**.

## 4. Cơ chế Labtainer (cách một bài được tạo)

Mỗi bài là một thư mục cấu trúc cố định. Các "nguyên liệu" cần viết:

- `config/start.config` — khai báo container, mạng, IP, `GRADE_CONTAINER` (container thu dấu vết để chấm), `LAB_MASTER_SEED`. Container có terminal: `TERMINALS 1`; dịch vụ nền: `TERMINALS -1`; bài GUI thêm `X11 YES`.
- `config/parameter.config` — `HASH_REPLACE`: băm hạt giống + mã SV rồi thay chuỗi giữ chỗ trong 1 hoặc nhiều tệp → flag/credential **duy nhất theo sinh viên**, có thể gieo cùng giá trị lên nhiều container để chúng khớp (chống gian lận).
- `dockerfiles/Dockerfile.*.student` — kế thừa image nền Labtainer, cài công cụ **phiên bản cố định** + nạp sẵn DB lỗ hổng/kho provider để **chạy offline**. Khuôn chung: `ADD $lab.tar.gz` + `CMD /sbin/init` (có systemd).
- `<container>/_bin/fixlocal.sh` — chạy 1 lần khi khởi động (dựng kho Git, bucket, trạng thái phụ thuộc tham số).
- `instr_config/pregrade.sh` + `results.config` + `goals.config` — chấm điểm offline. `checkwork` gọi `pregrade.sh` trích dấu vết → `results.config` đọc (REGEX/CONTAINS) → `goals.config` so khớp (`string_equal`/`boolean`, `#DOC:` là dòng mô tả hiển thị). Flag so với `parameter.*`, không so hằng số. Mục tiêu phụ tiền tố `_` gộp qua `boolean`.

**Kiểm thử 2 chiều:** rỗng → `checkwork` ra N hết; làm đúng theo guide → Y hết. **10/10 bài đã PASS 2 chiều** (xem commit `4ca268f`).

## 5. Báo cáo đồ án chính

`bao-cao-do-an/Bao-cao-do-an-tot-nghiep.docx` — **4 chương, ~80 trang**, dựng trên `Mẫu.docx` (giữ bìa + style BTL-* + 3 field mục lục TOC).

- **Chương 1** Mở đầu · **Chương 2** Tổng quan DevOps/DevSecOps/Labtainer.
- **Chương 3** Phân tích, thiết kế VÀ xây dựng: thiết kế chung + "chuỗi công việc kỹ sư DevOps" + "Khung chung" (vai trò các loại file) + **từng bài** (mục tiêu/kịch bản, môi trường/tiêu chí chấm, **Nguyên liệu = ẢNH chụp file thật trên VM**, giải pháp kỹ thuật).
- **Chương 4** Báo cáo thực hiện từng bài: chỉ các bước thực hiện + ảnh thao tác/checkwork.
- **KHÔNG** có Lời cam đoan (chủ dự án đã bỏ). Tiêu đề rút gọn: "NGHIÊN CỨU, XÂY DỰNG BỘ BÀI THỰC HÀNH CHO HỌC PHẦN NHẬP MÔN DEVOPS".

**Script dựng báo cáo** (ở scratchpad của phiên, không nằm trong repo — dựng lại khi cần): `build-report.js` ghép `md/*.md` + ảnh trong `fig/` vào `Mẫu.docx` bằng JSZip; `word-update.ps1` (Word COM) cập nhật mục lục + xuất PDF; `trim-mat.js` cắt sát nội dung ảnh terminal. Ảnh nguyên liệu Ch3 chụp qua **noVNC** trên VM (`cat` từng file cấu hình rồi `import -window`, font thu nhỏ).

## 6. Môi trường máy ảo (VM)

- Labtainer chạy trên **VM Ubuntu (VMware)**. SSH: `student@<IP>` bằng khóa `~/.ssh/lab_vm`. **IP đổi theo DHCP** (gần đây `192.168.17.144`) — kiểm tra lại trước khi kết nối. Mã bài trên VM ở `~/labtainer/trunk/labs/devops-*/`.
- Có VM thứ hai Ubuntu 22.04: `namlt@192.168.17.132` (cùng khóa lab_vm).
- Mật khẩu sudo và các bí mật thao tác **không ghi trong repo** — hỏi chủ dự án.
- Xem GUI: noVNC (`novnc_proxy --vnc localhost:5901 --listen 6080`, x11vnc trên display `:0`).

## 7. Bài học / lỗi đã gặp (tránh lặp lại)

- **CRLF trong pregrade.sh** (`\r` ở shebang) → "Error occurred within the grader container"; sửa bằng `sed` về LF (grader đọc tươi, khỏi rebuild).
- **`matchany` trong biểu thức boolean crash khi tệp kết quả chưa tồn tại** → dùng kiểu `CONTAINS` (trả sai thay vì lỗi).
- **Gõ tay `bash ~/x.sh`** trong terminal Labtainer làm `capinout` segfault → chạy `~/x.sh` trực tiếp.
- **X11 cho container**: chỉ thêm `X11 YES` chưa đủ — phải **`rebuild`** bài thì Labtainer mới mount socket X11.
- **Email store lẫn sinh viên**: `labtainer -r` KHÔNG xóa `~/.local/share/labtainers/email.txt`; nếu email store khác email đã parameterize container → grader thu artifact lẫn 2 SV → N oan. Trước mỗi lần làm phải đặt lại email + xóa container + xóa `labtainer_xfer/<lab>` + `<lab>-igrader`.
- **WAF (bài 6)**: nikto qua WAF chậm, `-maxtime` <60s làm log rỗng → dùng ≥100s. Coraza trả 403 body rỗng → đã thêm trang 403 có nội dung trong `Caddyfile` (`handle_errors 403`).
- **SSRF (bài 7)**: nhiệm vụ harden cần gọi `/admin/imdsv2-demo` để tạo bản ghi token hợp lệ, nếu không `g_harden`=N dù đã bật IMDSv2.

## 8. Trạng thái hiện tại & việc còn lại

**Đã xong:** 10 lab PASS 2 chiều; báo cáo đồ án chính (commit `9311c4d`); slide; 10 docx hướng dẫn; ảnh terminal/GUI/nguyên liệu.

**Còn tồn (cần làm tiếp):**
- `imodule/devops-waf-crs.tar` và `devops-supplychain-sca.tar` **đã cũ so với mã nguồn** sau khi sửa Caddyfile (trang 403) + thêm `X11 YES`/Firefox → **cần đóng gói lại tar** trước khi phân phối.
- `noi-dung-lab/labs-gui/` chưa đồng bộ thay đổi hybrid GUI của bài 4/6/8.
- Docx hướng dẫn một số bài chưa cập nhật bước Firefox.
- Thư mục `noi-dung-lab/labs/cloud-*` và `imodule/cloud-*.tar` là nhánh công việc song song (bản cloud-/dso- cũ) — có thể đang được chỉnh ở phiên/công việc khác; **không trộn lẫn với bản `devops-*`**.

## 9. Quy ước

- **Commit KHÔNG thêm attribution/Co-Authored-By của Claude** vào repo đồ án.
- Mọi chuỗi sinh viên nhìn thấy trong môi trường lab viết bằng **tiếng Anh**; tài liệu hướng dẫn và báo cáo viết bằng **tiếng Việt**.
- Văn phong tài liệu hướng dẫn: giọng dạy học (làm gì → vì sao → thế nào), có "Trong đó:" giảng từng tham số, giữ chỗ `<...>` chống copy-paste; bài khó để ít lệnh sẵn.

## 10. Rà soát nhanh khi mở dự án

1. `git log --oneline -10` — xem lịch sử gần nhất.
2. Mở `bao-cao-do-an/Bao-cao-do-an-tot-nghiep.docx` — deliverable chính.
3. `ls noi-dung-lab/labs/devops-*` — mã 10 bài; đọc `config/`, `instr_config/`, `dockerfiles/` của một bài để hiểu khuôn.
4. `git status` — các file đang sửa dở (có thể thuộc công việc song song cloud-*/dso-*).
