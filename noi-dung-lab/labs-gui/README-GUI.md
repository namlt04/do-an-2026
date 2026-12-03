# labs-gui — Bản lab hybrid (GUI + dòng lệnh)

Thư mục này là **bản sao của toàn bộ `labs/`**, trong đó một số bài được chuyển sang
**hybrid**: thao tác quan sát/tấn công bằng **trình duyệt Firefox** thay cho `curl`,
giữ dòng lệnh cho phần cấu hình, đọc log, quét (nikto/syft/trivy), pivot nhị phân,
và **bước lưu flag vào file** (bắt buộc giữ CLI vì autograder đọc nội dung file).

Bản gốc trong `../labs/` KHÔNG bị thay đổi.

## Nguyên tắc hybrid (không phải 100% GUI)
- GUI dùng cho: gửi request HTTP và **nhìn trực quan** kết quả (200 vs trang chặn 403),
  giao diện web thật (Jenkins dashboard/Script Console), XML liệt kê bucket.
- CLI giữ cho: cấu hình dịch vụ, đọc audit log, chạy DAST/scanner, API nhị phân
  (Docker Registry v2, S3 SigV4), và **lưu `~/flagN.txt`** để chấm điểm không vỡ.

## Các lab đã chuyển
| Lab | Mức GUI | Thay đổi |
|---|---|---|
| `dso-waf-crs` (10) | Cao | Firefox gửi payload SQLi/XSS/traversal, xem 200 vs 403 (NV1,2,4); CLI: cấu hình WAF, audit log, nikto, lưu flag. |
| `dso-cicd-jenkins` (3) | Cao | Firefox: dashboard/recon, **Script Console RCE**, console log, hardening; CLI: lưu flag, pivot registry. |
| `cloud-s3-misconfig` (5) | Thấp | Firefox xem XML liệt kê bucket ẩn danh (NV1); CLI: tải object, policy, versioning (ký SigV4). |
| `dso-supplychain-sca` (4) | Thấp | Firefox xem app lỗ hổng + flag rò ở `/leak.txt`; CLI: syft/trivy/npm, kích hoạt SSTI, lưu flag. |
| `cloud-ssrf-imds` (7) | Cao | Đã có GUI (FinPortal) từ trước — giữ nguyên. |

Mỗi client/dev container của các lab trên đã thêm gói `firefox` trong Dockerfile.

## Các lab GIỮ nguyên CLI (không chuyển — có lý do)
`dso-docker-escape` (1), `dso-image-scan` (6), `dso-secrets-git` (2),
`cloud-k8s-rbac` (8), `dso-iac-scan` (9): lõi là shell escape / docker-trivy /
git-gitleaks / kubectl / quét IaC tĩnh, hoặc chỉ gọi API kèm header `Authorization`
(trình duyệt khó đặt) — GUI không tự nhiên hoặc không có web UI.

## CÒN LẠI cần làm trên VM lab (chưa chạy được vì VM đang tắt / đổi IP DHCP)
1. **Rebuild** từng lab: copy `labs-gui/<lab>` đè lên `$LABTAINER_DIR/labs/<lab>` trên VM,
   rồi `rebuild <lab>` (làm **lần lượt từng bài**, `stoplab` giữa các bài — VM ~3GB RAM).
2. **Sinh lại `.docx`** guide từ `<lab>-guide.md` đã sửa (python-docx, chạy trên VM).
   Máy Windows hiện không có Python nên không build `.docx` tại chỗ.
3. **Kiểm thử GUI**: mở Firefox trong noVNC, làm theo guide, chạy `checkwork` — xác nhận
   vẫn PASS (các bước lưu flag giữ CLI nên chấm điểm không đổi).
