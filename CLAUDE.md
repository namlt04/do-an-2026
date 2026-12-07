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

`bao-cao-do-an/Bao-cao-do-an-tot-nghiep.docx` — **theo MẪU CHUẨN MỚI `mau_chuan.docx`** (style `CTDT-*`, Times New Roman 14pt, A4), **88 trang** (cập nhật 2026-12-06). Bản theo mẫu cũ (`Mẫu.docx`, style `BTL-*`) còn trong git ở commit `3e716ef`.

- **Bìa**: "ĐỀ TÀI: NGHIÊN CỨU VÀ XÂY DỰNG CÁC BÀI LAB CHO MÔN HỌC NHẬP MÔN DEVOPS TRÊN NỀN TẢNG LABTAINER" (tên do chủ dự án tự sửa trên bìa ngày 3/12; câu nêu tên đề tài trong Mở đầu đã thống nhất theo). File `Bao-cao-phan-cong-nhom.docx` vẫn dùng tên cũ "Nghiên cứu, xây dựng bộ bài thực hành…".
- **Phần đầu (số trang La Mã)**: Phân công nhiệm vụ nhóm + Nhóm tự đánh giá (lấy từ `Bao-cao-phan-cong-nhom.docx`; KHÔNG đưa "Nhật ký họp nhóm" vì mẫu không có) → Lời cam đoan (nguyên văn mẫu) → Lời cám ơn (+ khối chữ ký) → Mục lục → Danh mục hình (94) → Danh mục bảng biểu (21) → Danh mục từ viết tắt (24).
- **Mục 2.4 Lộ trình độ khó** dùng **4 mức, KHÔNG kèm tên gọi** (chủ dự án yêu cầu bỏ "Cơ bản/Trung bình/Nâng cao/Chuyên sâu"): Mức 1 = bài 1–2, Mức 2 = 3–5, Mức 3 = 6–8, Mức 4 = 9–10 (khớp "Mức độ: x/4" trong 10 hướng dẫn SV). Có Bảng tiêu chí phân mức (môi trường/nhiệm vụ + mức hỗ trợ: bài 1–5 dùng "Gợi ý", 6–10 dùng "Hướng tiếp cận") và Hình lộ trình 4 màu (`roadmap2.js`, sửa bằng `edit-24.js`). Mục 2.3 đối chiếu đề cương giữ nguyên ●/○. **Còn lệch:** slide (slide 16, 21) vẫn 5 cấp có tên; 10 hướng dẫn vẫn ghi kèm tên "(Cơ bản)…".
- **MỞ ĐẦU** (không đánh số chương; mục con là đoạn in đậm: Lý do chọn đề tài, Mục tiêu, Đối tượng và phạm vi của đề tài, Phương pháp, Tóm tắt nội dung đồ án).
- **Chương 1** Tổng quan DevOps/DevSecOps/Labtainer · **Chương 2** Phân tích, thiết kế VÀ xây dựng (thiết kế chung + chuỗi công việc + khung chung + **từng bài**: mục tiêu, môi trường/tiêu chí chấm, **Cấu hình = ảnh chụp file thật trên VM**, giải pháp kỹ thuật; mục Đóng gói & phân phối) · **Chương 3** Báo cáo thực hiện từng bài (bước làm + ảnh). Cuối mỗi chương là "Kết chương".
- **KẾT LUẬN** (mục con in đậm: Các kết quả đạt được, Các hạn chế của đồ án, Hướng phát triển) → **TÀI LIỆU THAM KHẢO** → **KẾT QUẢ KIỂM TRA ĐẠO VĂN TRÊN TURNITIN.COM** (còn để trống, SV tự dán ảnh sau).
- Chú thích hình dạng "Hình N - …", bảng "Bảng N. …" (số tự sinh từ style).

**Script** (ở scratchpad của phiên, không nằm trong repo): `convert-mau.js` (JSZip) lấy `mau_chuan.docx` làm nền, chèn bìa/phân công từ file phân công và toàn bộ nội dung từ báo cáo cũ (đổi style `BTL-*`→`CTDT-*`, Mở đầu thành mục không số, lùi số chương, chép ảnh/rels); `word-update2.ps1` (Word COM) cập nhật Mục lục + **TablesOfFigures** (danh mục hình/bảng của mẫu là TOC có `\c`, phải update riêng) + xuất PDF. Bản cũ hơn dựng từ md: `build-report.js`. Ảnh cấu hình chụp qua **noVNC** trên VM (`cat` từng file rồi `import -window`), cắt bằng `trim-mat.js`. Sửa nội dung về sau nên sửa **trực tiếp trên docx bằng Word** (chủ dự án hay chỉnh tay), không dựng lại từ md cũ.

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

**Đã xong (cập nhật 2026-12):**
- **Build + test lại 10 lab trên lab24 (Ubuntu 24.04, Docker 27)** từ nguồn đầy đủ máy `.144` → **10/10 PASS 2 chiều**. Lý do dùng `.144`: repo git **thiếu binary lớn** (minio/mc…), mất bit +x & thư mục rỗng (`public/`) nên không build trực tiếp được. Khác biệt môi trường U24.04: build bằng `rebuild` (KHÔNG `labtainer` — nó đòi pull image), set `DISPLAY=:0` (máy không X), chạy solver `docker exec -u ubuntu <lab>.<grade>.student bash /tmp/solver.sh </dev/null` (KHÔNG pipe qua stdin — nikto của waf ăn mất script).
- **Phân phối 2 kênh (auto-pull):** (a) 10 tar nhỏ (chỉ source) → repo public **github.com/namlt04/introduction_to_devops** (commit "init repo", không co-author); (b) 25 image (có binary) → **Docker Hub `namlt04`** (public). Mỗi `start.config` thêm `REGISTRY namlt04` + `BASE_REGISTRY labtainers`, image gắn label `base` → SV `imodule <link raw .tar>` rồi `labtainer <bài>` là **tự pull image, không cần build**. Đã test đầu-cuối. Tổng hợp link: `LINK-IMODULE.md`.
- Ghi **link imodule** vào mục "Khởi động bài lab" của 10 docx hướng dẫn SV + xuất PDF; thêm mục "Đóng gói & phân phối" vào báo cáo (Ch3). Đã push `do-an-2026` (commit gần nhất `ed2c63c`). (Báo cáo chính: `9311c4d`; slide; ảnh terminal/GUI/nguyên liệu.)

- **Báo cáo đã chuyển sang mẫu chuẩn mới `mau_chuan.docx` (2026-12-06)** — đủ Phân công, Tự đánh giá, Lời cam đoan; xem mục 5. Làm hoàn toàn trên Windows (Node + JSZip + Word COM), không cần VM. **Còn lại: SV tự chạy Turnitin và dán ảnh kết quả vào mục cuối.**

**Còn tồn khác:**
- `noi-dung-lab/labs-gui/` và các thư mục `cloud-*`/`dso-*`, `imodule/cloud-*.tar` là nhánh công việc song song (bản cũ) — **không trộn lẫn với bản `devops-*`**.

## 9. Quy ước

- **Commit KHÔNG thêm attribution/Co-Authored-By của Claude** vào repo đồ án.
- Mọi chuỗi sinh viên nhìn thấy trong môi trường lab viết bằng **tiếng Anh**; tài liệu hướng dẫn và báo cáo viết bằng **tiếng Việt**.
- Văn phong tài liệu hướng dẫn: giọng dạy học (làm gì → vì sao → thế nào), có "Trong đó:" giảng từng tham số, giữ chỗ `<...>` chống copy-paste; bài khó để ít lệnh sẵn.

## 10. Rà soát nhanh khi mở dự án

1. `git log --oneline -10` — xem lịch sử gần nhất.
2. Mở `bao-cao-do-an/Bao-cao-do-an-tot-nghiep.docx` — deliverable chính.
3. `ls noi-dung-lab/labs/devops-*` — mã 10 bài; đọc `config/`, `instr_config/`, `dockerfiles/` của một bài để hiểu khuôn.
4. `git status` — các file đang sửa dở (có thể thuộc công việc song song cloud-*/dso-*).
