# Link IModule các bài lab — Học phần Nhập môn DevOps (PTIT)

Bộ 10 bài lab DevSecOps được phân phối qua cơ chế **Labtainer IModule**. Sinh viên chỉ cần nạp IModule rồi khởi động bài; lần đầu `labtainer` sẽ **tự động tải (pull) image từ Docker Hub**, không cần build cục bộ.

- **Repo phân phối (chứa 10 file `.tar`):** https://github.com/namlt04/introduction_to_devops
- **Image Docker Hub (public):** namespace `namlt04` — https://hub.docker.com/u/namlt04

## Cách dùng (cho mỗi bài)

```bash
# 1) Nạp IModule của bài (một lần)
imodule <link .tar của bài bên dưới>

# 2) Khởi động bài (lần đầu sẽ tự pull image từ Docker Hub)
labtainer devops-<tên-bài>

# 3) Chấm điểm
checkwork devops-<tên-bài>
```

## Danh sách link IModule 10 bài

| # | Bài lab | Lệnh `imodule` |
|---|---------|----------------|
| 1 | devops-iac-scan | `imodule https://raw.githubusercontent.com/namlt04/introduction_to_devops/main/devops-iac-scan.tar` |
| 2 | devops-image-scan | `imodule https://raw.githubusercontent.com/namlt04/introduction_to_devops/main/devops-image-scan.tar` |
| 3 | devops-secrets-git | `imodule https://raw.githubusercontent.com/namlt04/introduction_to_devops/main/devops-secrets-git.tar` |
| 4 | devops-supplychain-sca | `imodule https://raw.githubusercontent.com/namlt04/introduction_to_devops/main/devops-supplychain-sca.tar` |
| 5 | devops-s3-misconfig | `imodule https://raw.githubusercontent.com/namlt04/introduction_to_devops/main/devops-s3-misconfig.tar` |
| 6 | devops-waf-crs | `imodule https://raw.githubusercontent.com/namlt04/introduction_to_devops/main/devops-waf-crs.tar` |
| 7 | devops-ssrf-imds | `imodule https://raw.githubusercontent.com/namlt04/introduction_to_devops/main/devops-ssrf-imds.tar` |
| 8 | devops-cicd-jenkins | `imodule https://raw.githubusercontent.com/namlt04/introduction_to_devops/main/devops-cicd-jenkins.tar` |
| 9 | devops-docker-escape | `imodule https://raw.githubusercontent.com/namlt04/introduction_to_devops/main/devops-docker-escape.tar` |
| 10 | devops-k8s-rbac | `imodule https://raw.githubusercontent.com/namlt04/introduction_to_devops/main/devops-k8s-rbac.tar` |

> Ghi chú: image là public nên sinh viên **không cần đăng nhập Docker Hub**. Đã kiểm thử đầu-cuối trên Ubuntu 24.04 (Docker 27): `imodule` tải `.tar` từ GitHub → `labtainer` tự pull image từ `namlt04` → bài chạy và `checkwork` chấm được, 10/10 bài PASS.
