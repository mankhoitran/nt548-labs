# NT548 – Bài thực hành 02: CI/CD cho hạ tầng AWS và ứng dụng microservices

Repo này tự động hoá việc kiểm tra và triển khai cho 3 thứ: hạ tầng AWS viết bằng Terraform (Câu 1), cùng hạ tầng đó viết bằng CloudFormation (Câu 2), và một ứng dụng cửa hàng gồm 3 dịch vụ chạy trên Docker và Kubernetes (Câu 3).

README đi theo thứ tự: bài làm gì → thuật ngữ → đọc repo thế nào → môi trường → từng câu (hiểu nhanh, cách chạy, cách kiểm tra, kết quả đã đạt).

---

## 1. Bài này làm gì

**CI/CD** là để máy tự làm thay người các việc lặp đi lặp lại mỗi khi mã nguồn thay đổi: kiểm tra mã (CI, tích hợp liên tục) rồi triển khai (CD, triển khai liên tục). Mỗi câu của bài dựng một **pipeline**, tức là một chuỗi bước chạy tự động theo thứ tự; bước nào lỗi thì pipeline dừng, không triển khai bản hỏng.

| Câu | Đề yêu cầu | Nhóm làm | Thư mục |
| --- | --- | --- | --- |
| 1 (3đ) | Terraform triển khai VPC, Route Tables, NAT Gateway, EC2, Security Groups (như Lab 1); tự động hoá bằng GitHub Actions; quét bảo mật bằng Checkov | Workflow GitHub Actions 5 job: kiểm tra (fmt, validate, Checkov) → plan → apply + kiểm tra sau triển khai → `terraform test` → destroy. State lưu trên S3 | `cau1-terraform/`, `.github/` |
| 2 (3đ) | CloudFormation triển khai cùng hạ tầng; CodeBuild chạy cfn-lint và Taskcat; CodePipeline lấy mã từ CodeCommit, tự build và deploy | Pipeline 3 bước: Nguon (CodeCommit) → KiemTra (CodeBuild: cfn-lint, đóng gói, Taskcat) → TrienKhai (CloudFormation). Toàn bộ pipeline cũng viết bằng CloudFormation | `cau2-cloudformation/` |
| 3 (4đ) | Jenkins tự động build, test, deploy ứng dụng microservices lên Docker, Kubernetes; SonarQube kiểm tra chất lượng mã; (tuỳ chọn) Snyk hoặc Trivy | Jenkins pipeline: unit test → SonarQube + Quality Gate → build image → **Trivy** → đẩy lên registry → deploy lên k3s → kiểm thử sau triển khai. Push lên GitHub là Jenkins tự chạy | `cau3-microservices/` |

### Ba pipeline nhìn chung

| | Câu 1 | Câu 2 | Câu 3 |
| --- | --- | --- | --- |
| Công cụ CI/CD | GitHub Actions | AWS CodePipeline + CodeBuild | Jenkins |
| Mã nguồn lấy từ | GitHub | AWS CodeCommit | GitHub |
| Kích hoạt khi | Push, pull request, hoặc bấm chạy tay | Push lên CodeCommit (EventBridge bắt sự kiện) | Push lên GitHub (Jenkins kiểm tra 2 phút một lần) |
| Kiểm tra | `terraform fmt`, `validate`, Checkov, `terraform test` | cfn-lint, Taskcat | pytest, SonarQube, Trivy |
| Triển khai | `terraform apply` lên AWS | CloudFormation tạo/cập nhật stack | `kubectl apply` lên k3s |
| Chạy ở | AWS Academy Learner Lab | Sandbox AWS giảng viên cấp | Learner Lab (1 máy EC2) |

---

## 2. Thuật ngữ cần biết

| Thuật ngữ | Hiểu đơn giản | Trong bài này |
| --- | --- | --- |
| Pipeline | Chuỗi bước tự động: lấy mã → kiểm tra → triển khai | 3 pipeline cho 3 câu |
| **GitHub Actions**: workflow, job | Dịch vụ CI/CD của GitHub. Workflow là file YAML mô tả pipeline, gồm nhiều job | `.github/workflows/cau1-terraform.yml` |
| GitHub Secrets | Nơi cất khoá bí mật cho workflow; trong log chỉ hiện `***` | Khoá AWS tạm thời và IP quản trị |
| Terraform state, backend S3 | File ghi lại Terraform đã tạo những gì. Để trên S3 thì máy nào chạy cũng thấy cùng một state | Bucket `nt548-lab02-tfstate-<account-id>` |
| **Checkov** | Công cụ quét mã hạ tầng tìm cấu hình thiếu an toàn | Quét Terraform ở Câu 1, quét manifest k8s, Dockerfile ở Câu 3 |
| `terraform test` | Kiểm thử có sẵn của Terraform: tạo tài nguyên thật, kiểm tra điều kiện, rồi tự xoá | 14 khối `run` trong `cau1-terraform/tests/` |
| CloudFormation: stack, nested stack | Dịch vụ hạ tầng dưới dạng mã của AWS. Stack là một lần triển khai; nested stack là stack con | Stack gốc gọi 5 nested stack (vpc, nat-gateway, route-tables, security-groups, ec2) |
| **CodeCommit** | Kho git của AWS | Repo `nt548-lab02` trên CodeCommit |
| **CodeBuild**, `buildspec.yml` | Máy build tạm thời của AWS; `buildspec.yml` ghi các lệnh cần chạy | Chạy cfn-lint, đóng gói template, Taskcat |
| **CodePipeline** | Dịch vụ nối các bước nguồn → build → deploy | `nt548-lab02-pipeline` |
| EventBridge | Dịch vụ bắt sự kiện trên AWS | Bắt sự kiện có commit mới để chạy pipeline |
| **cfn-lint** | Kiểm tra cú pháp và lỗi thường gặp trong template CloudFormation | Bước đầu của CodeBuild |
| **Taskcat** | Thử triển khai template thật trên AWS rồi xoá | Tạo stack thử, chờ `CREATE_COMPLETE` rồi xoá |
| IAM role | Bộ quyền mà một dịch vụ AWS được dùng | Pipeline tự tạo 5 role, mỗi role cho một việc |
| **Jenkins**, Jenkinsfile | Máy chủ CI/CD tự cài. Jenkinsfile mô tả các stage | `cau3-microservices/Jenkinsfile` |
| JCasC | Cấu hình Jenkins bằng file YAML thay vì bấm tay | `cau3-microservices/jenkins/casc.yaml`, tạo sẵn job |
| **SonarQube**, Quality Gate | Phân tích chất lượng mã (bug, code smell, trùng lặp, độ phủ test). Quality Gate là ngưỡng đạt/không đạt | Pipeline dừng nếu Quality Gate đỏ |
| **Trivy** | Quét lỗ hổng bảo mật trong image Docker, thư viện và file cấu hình | Chặn image có lỗ hổng CRITICAL đã có bản vá |
| Docker image, registry | Image là gói ứng dụng chạy được; registry là kho chứa image | Registry nội bộ ở cổng 5000 |
| Kubernetes (k3s), NodePort | k3s là bản Kubernetes gọn. NodePort mở dịch vụ ra một cổng của máy | Ứng dụng ở cổng 30080 |
| NetworkPolicy | Luật tường lửa giữa các pod | Chặn mặc định, chỉ mở đúng đường cần thiết |

---

## 3. Repo có gì và nên đọc theo thứ tự nào

```
.github/
  workflows/cau1-terraform.yml        workflow Câu 1 (5 job)
  actions/chuan-bi-terraform/         bước dùng chung: cài Terraform, nạp khoá AWS, tạo backend S3
scripts/cap_nhat_secret_aws.ps1       đẩy khoá Learner Lab và IP quản trị lên GitHub Secrets
cau1-terraform/                       Câu 1
  main.tf, variables.tf, outputs.tf   module gốc gọi các module
  modules/                            vpc, nat_gateway, route_tables, security_groups, ec2, flow_logs
  tests/                              5 file *.tftest.hcl (14 run)
  scripts/                            tạo backend S3, tạo/xoá bucket Flow Logs, kiểm tra sau triển khai
cau2-cloudformation/                  Câu 2
  templates/main.yaml                 stack gốc
  templates/modules/                  5 nested stack
  pipeline/pipeline.yaml              dựng cả pipeline: CodeCommit, CodeBuild, CodePipeline, EventBridge, 5 IAM role
  buildspec.yml                       lệnh CodeBuild chạy: cfn-lint, package, taskcat
  .taskcat.yml                        cấu hình Taskcat
  scripts/                            tạo pipeline, đẩy mã, xoá; script kiểm chứng quyền Learner Lab và sandbox
  tests/kiem_tra_cfn.ps1              13 test case trên stack thật
cau3-microservices/                   Câu 3
  services/                           san-pham, don-hang (FastAPI + test), cong-vao (nginx)
  Jenkinsfile                         pipeline Jenkins
  jenkins/                            Dockerfile, plugin, casc.yaml, script cho từng stage
  k8s/                                manifest: namespace, 3 dịch vụ, NetworkPolicy
  ha-tang/                            Terraform tạo máy EC2; cai_dat.sh cài Docker, k3s, SonarQube, Jenkins
  sonar-project.properties            cấu hình phân tích SonarQube
  docker-compose.yml                  chạy thử 3 dịch vụ ở máy local
```

Thứ tự đọc gợi ý:

1. **Câu 1:** `cau1-terraform/main.tf` → một module bất kỳ trong `modules/` → `.github/workflows/cau1-terraform.yml` → `tests/`.
2. **Câu 2:** `templates/main.yaml` → `pipeline/pipeline.yaml` (phần CodePipeline ở cuối file) → `buildspec.yml`.
3. **Câu 3:** `services/san-pham/app/main.py` → `Jenkinsfile` → `jenkins/scripts/` → `k8s/` → `ha-tang/cai_dat.sh`.

---

## 4. Môi trường

| Thành phần | Phiên bản / giá trị |
| --- | --- |
| Tài khoản AWS | Câu 1 và Câu 3: AWS Academy Learner Lab; Câu 2: sandbox AWS do giảng viên cấp. Region `us-east-1` |
| Terraform | 1.17.3 (máy local và GitHub Actions) |
| AWS CLI | v2 |
| GitHub CLI | `gh` (dùng để cập nhật GitHub Secrets) |
| Máy quản trị | Windows 11, PowerShell 5.1 |

Khoá AWS của Learner Lab là khoá tạm thời, đổi sau mỗi lần **Start Lab**. Learner Lab cũng không cho tạo IAM role, nên GitHub Actions không dùng được OIDC; khoá tạm thời được lưu trong GitHub Secrets và phải cập nhật lại mỗi phiên.

---

## 5. Câu 1: Terraform + GitHub Actions + Checkov

### Hiểu nhanh

Hạ tầng giống Lab 1: VPC, 2 subnet, Internet Gateway, NAT Gateway, Route Tables, Security Groups, 2 máy EC2 (bastion ở public subnet, máy private ở private subnet). Mỗi dịch vụ là một module trong `cau1-terraform/modules/`. Mỗi khi có push, GitHub Actions tự kiểm tra mã; khi chạy tay (hoặc bật tự động triển khai) thì nó triển khai thật lên AWS và kiểm tra hạ tầng vừa tạo.

### Pipeline

```mermaid
flowchart LR
  A[push / pull request / chạy tay] --> B[kiem_tra<br/>fmt, validate, Checkov]
  B -->|PR hoặc chạy tay: plan| C[ke_hoach<br/>terraform plan]
  B -->|push main hoặc chạy tay: apply| D[trien_khai<br/>plan + apply<br/>kiểm tra sau triển khai]
  B -->|chạy tay: test| E[kiem_thu<br/>terraform test]
  F[chạy tay: destroy] --> G[huy<br/>terraform destroy]
```

| Job | Khi nào chạy | Làm gì |
| --- | --- | --- |
| `kiem_tra` | Mọi push, pull request và lần chạy tay | `terraform fmt -check`, `terraform validate`, quét Checkov; kết quả Checkov đưa lên tab **Security → Code scanning** |
| `ke_hoach` | Pull request (khi bật `TU_DONG_TRIEN_KHAI`) hoặc chạy tay `plan` | `terraform plan` với state trên S3 |
| `trien_khai` | Push lên `main` (khi bật `TU_DONG_TRIEN_KHAI`) hoặc chạy tay `apply` | `plan` + `apply`, sau đó chạy `scripts/kiem_tra_sau_trien_khai.sh` kiểm tra hạ tầng thật bằng AWS CLI |
| `kiem_thu` | Chạy tay `test` | `terraform test`: tạo tài nguyên thật, kiểm tra rồi tự xoá |
| `huy` | Chạy tay `destroy` | `terraform destroy` |

State Terraform nằm trong bucket S3 `nt548-lab02-tfstate-<account-id>`. Bucket được tạo tự động ở lần chạy đầu, bật versioning, mã hoá và chặn truy cập public. Khoá state dùng cơ chế `use_lockfile` của S3, không cần DynamoDB.

### Checkov đã giúp sửa gì so với Lab 1

| Check | Vấn đề | Cách xử lý |
| --- | --- | --- |
| CKV_AWS_394 | Data source `aws_availability_zones` không cố định AZ | Bỏ data source, dùng biến `availability_zone = "us-east-1a"` |
| CKV_AWS_126 | EC2 chưa bật detailed monitoring | `monitoring = true` |
| CKV_AWS_135 | EC2 chưa bật EBS optimized | `ebs_optimized = true` |
| CKV_AWS_130 | Public subnet tự gán IP public cho mọi máy | Tắt `map_public_ip_on_launch`; chỉ bastion được gán IP public (`associate_public_ip_address = true`) |
| CKV2_AWS_11 | VPC chưa bật Flow Logs | Thêm `aws_flow_log` trong module `vpc`, ghi vào S3; module `flow_logs` cấu hình bucket: chặn public, tắt ACL, mã hoá, tự xoá log cũ, chỉ cho HTTPS |

Các check được **bỏ qua có lý do** (ghi bằng `#checkov:skip` ngay trong resource, Checkov in ra mục *Skipped* kèm lý do):

| Check | Resource | Lý do |
| --- | --- | --- |
| CKV_AWS_88 | `aws_instance.cong_khai` | Bastion bắt buộc có IP public để quản trị viên SSH vào (yêu cầu đề bài) |
| CKV_AWS_24 | `aws_vpc_security_group_ingress_rule.rieng_tu_ssh_tu_bastion` | Báo nhầm: rule dùng `referenced_security_group_id`, Checkov chỉ đọc `cidr_ipv4` nên tưởng là mở `0.0.0.0/0` |
| CKV2_AWS_5 | 2 Security Group | SG được gắn vào EC2 ở module `ec2`; Checkov không nối được tham chiếu giữa hai module |

Kết quả Checkov hiện tại: **82 passed, 0 failed, 4 skipped**.

### Giới hạn của Learner Lab cần biết

- Tài khoản Learner Lab có Service Control Policy cấm `s3:GetBucketObjectLockConfiguration`, mà Terraform luôn gọi quyền này khi tạo `aws_s3_bucket`. Vì vậy bucket Flow Logs (`<ten_du_an>-flow-logs-<account-id>`) được tạo trước bằng AWS CLI (`scripts/chuan_bi_bucket_flow_log.sh`, workflow tự chạy), còn Terraform chỉ cấu hình bảo mật cho bucket. Job `huy` xoá luôn bucket này sau `terraform destroy`.
- Flow Logs không ghi được vào CloudWatch Logs vì `LabRole` không cho dịch vụ `vpc-flow-logs.amazonaws.com` sử dụng, nên ghi vào S3.
- Máy chạy GitHub Actions không nằm trong danh sách IP được SSH, nên TC12 và TC13 chạy từ máy quản trị (xem bên dưới).

### Thiết lập lần đầu

1. Tạo repo trống `nt548-lab02` trên GitHub, rồi push mã nguồn lên:

   ```powershell
   cd $HOME\Documents\nt548-lab02
   git remote add origin https://github.com/MINHMHNIM/nt548-lab02.git
   git push -u origin main
   ```

2. Cài GitHub CLI và đăng nhập (chỉ làm một lần):

   ```powershell
   winget install --id GitHub.cli
   gh auth login
   ```

3. Bấm **Start Lab**, cập nhật `~/.aws/credentials` như Lab 1, rồi đẩy khoá lên GitHub Secrets. Script tự đọc file credentials, kiểm tra khoá còn hạn, và đặt luôn `MY_IP_CIDR` theo IP hiện tại:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\cap_nhat_secret_aws.ps1
   ```

   Không muốn cài `gh` thì có thể nhập tay 4 secret ở **Settings → Secrets and variables → Actions**: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`, `MY_IP_CIDR` (dạng `x.x.x.x/32`). Mỗi lần Start Lab mới phải chạy lại bước này vì khoá đổi.

4. (Tuỳ chọn) Bật tự động triển khai khi push lên `main`:

   ```powershell
   gh variable set TU_DONG_TRIEN_KHAI --body true --repo MINHMHNIM/nt548-lab02
   ```

   Khi biến này chưa bật, push chỉ chạy job `kiem_tra`, nên không bị lỗi đỏ lúc khoá AWS đã hết hạn.

### Chạy pipeline

Vào tab **Actions → Cau 1 - Terraform + Checkov → Run workflow**, chọn `hanh_dong` (`plan`, `apply`, `test` hoặc `destroy`), hoặc chạy bằng lệnh:

```powershell
gh workflow run "Cau 1 - Terraform + Checkov" -f hanh_dong=apply --repo MINHMHNIM/nt548-lab02
gh run watch --repo MINHMHNIM/nt548-lab02
```

Thứ tự demo gợi ý: `test` → `apply` → kiểm tra SSH (bên dưới) → `destroy`.

**Luôn chạy `destroy` sau khi kiểm tra xong**, vì NAT Gateway tính phí theo giờ và vẫn chạy khi phiên Learner Lab kết thúc.

### Kiểm tra SSH từ máy quản trị (TC12, TC13)

Chạy sau khi `apply`:

```powershell
cd cau1-terraform
terraform init -backend-config="bucket=nt548-lab02-tfstate-<account-id>" -backend-config="key=cau1/terraform.tfstate" -backend-config="region=us-east-1" -backend-config="use_lockfile=true"
terraform output -raw ssh_config | Set-Content $HOME\.ssh\nt548_lab02_config -Encoding ascii
ssh -F $HOME\.ssh\nt548_lab02_config nt548-bastion "hostname"
ssh -F $HOME\.ssh\nt548_lab02_config nt548-private "curl -s https://checkip.amazonaws.com"
terraform output nat_public_ip
ssh -i $HOME\.ssh\labsuser.pem -o ConnectTimeout=5 ec2-user@<private_ip>
```

Lệnh `ssh` thứ hai phải in ra đúng `nat_public_ip`: máy private ra Internet qua NAT Gateway (TC12). Lệnh cuối phải timeout: không SSH thẳng được vào máy private (TC13).

### Test case

| Mã | Dịch vụ | Nội dung | Kiểm tra bằng |
| --- | --- | --- | --- |
| TC01 | VPC | CIDR `10.0.0.0/16`, bật DNS hostnames | `terraform test`, script sau triển khai |
| TC02 | VPC | Public subnet `10.0.1.0/24`, không tự gán IP public | `terraform test`, script sau triển khai |
| TC03 | VPC | Private subnet không tự gán IP public | `terraform test`, script sau triển khai |
| TC04 | VPC | Internet Gateway gắn vào VPC | `terraform test`, script sau triển khai |
| TC05 | NAT Gateway | Available, nằm trong public subnet, có Elastic IP | `terraform test`, script sau triển khai |
| TC06 | Route Tables | Public RT → IGW, private RT → NAT, gắn đúng subnet | `terraform test`, script sau triển khai |
| TC07 | VPC | Default SG không còn rule nào | `terraform test`, script sau triển khai |
| TC08 | Security Groups | SG public chỉ có 1 rule SSH 22 từ IP /32; chặn `0.0.0.0/0` | `terraform test`, script sau triển khai |
| TC09 | Security Groups | SG private chỉ nhận SSH 22 từ SG public | `terraform test`, script sau triển khai |
| TC10 | EC2 | Bastion ở public subnet, có IP public, IMDSv2, detailed monitoring | `terraform test`, script sau triển khai, SSH |
| TC11 | EC2 | Máy private không có IP public, vào được qua bastion | `terraform test`, script sau triển khai, SSH |
| TC12 | NAT Gateway | Máy private ra Internet bằng IP của NAT | SSH + `curl` |
| TC13 | Security Groups | SSH thẳng vào máy private bị chặn | SSH |
| TC14 | VPC Flow Logs | Flow log ACTIVE, ghi mọi luồng vào bucket S3 an toàn | `terraform test`, script sau triển khai |

### Chạy ở máy local

```powershell
cd cau1-terraform
terraform fmt -recursive
terraform init -backend=false
terraform validate
pip install checkov
checkov -d . --framework terraform
```

### Kết quả nhóm đã đạt

- Checkov: 82 passed, 0 failed, 4 skipped (có lý do).
- `terraform test`: 14 passed, 0 failed.
- `apply`: plan 30 tài nguyên; kiểm tra sau triển khai 12 đạt, 0 trượt (TC01–TC11, TC14); SSH đạt TC10–TC13.
- `destroy`: xoá đủ 30 tài nguyên và bucket Flow Logs.

---

## 6. Câu 2: CloudFormation + CodeBuild + CodePipeline

### Hiểu nhanh

Cùng hạ tầng như Lab 1, viết bằng CloudFormation: stack gốc `templates/main.yaml` gọi 5 nested stack trong `templates/modules/`. Khi push mã lên CodeCommit, EventBridge kích hoạt CodePipeline: CodeBuild kiểm tra template bằng cfn-lint, đóng gói, rồi dùng Taskcat thử tạo stack thật và xoá; nếu đạt, CloudFormation triển khai stack chính. Bản thân pipeline (repo, CodeBuild, CodePipeline, IAM role…) cũng được dựng bằng một template CloudFormation: `pipeline/pipeline.yaml`.

### Vì sao chạy trên sandbox của giảng viên

Learner Lab chặn cả CodeBuild lẫn CodePipeline: `codebuild:CreateProject` bị policy `Pvoclabs2` cấm thẳng (explicit deny), CodePipeline không được phép dùng `LabRole`, tạo IAM role mới cũng bị từ chối. Vì vậy Câu 2 chạy trên **sandbox AWS do giảng viên cấp** (user `cloud_user`, region `us-east-1`, dữ liệu tự xoá sau 4 giờ). Sandbox cho tạo IAM role và dùng CodeCommit, CodeBuild, CodePipeline.

Hai script dùng để kiểm chứng quyền của từng tài khoản: `scripts\cau2_chung_minh_learner_lab.ps1` (Learner Lab: cả 4 việc bị chặn) và `scripts\kiem_tra_sandbox.ps1` (sandbox: tạo được IAM role, repo CodeCommit, dự án CodeBuild và CodePipeline; thử xong tự xoá).

### Pipeline

```mermaid
flowchart LR
  A[git push lên CodeCommit] --> B[EventBridge rule]
  B --> C[Nguon<br/>CodeCommit]
  C --> D[KiemTra<br/>CodeBuild]
  D --> E[TrienKhai<br/>CloudFormation CREATE_UPDATE]
  subgraph D1[CodeBuild - buildspec.yml]
    direction TB
    L[cfn-lint] --> P[aws cloudformation package] --> T[taskcat test run<br/>tạo stack thật rồi xoá]
  end
  D -.-> D1
```

| Bước | Dịch vụ | Làm gì |
| --- | --- | --- |
| Nguồn | CodeCommit | Lấy mã nguồn nhánh `main` của repo `nt548-lab02` |
| Kích hoạt | EventBridge | Rule bắt sự kiện commit mới trên `main` và chạy pipeline |
| Kiểm tra | CodeBuild | `cfn-lint` cho 6 template hạ tầng và template pipeline; `aws cloudformation package` đưa 5 nested stack lên S3; `taskcat test run` tạo stack thật trong `us-east-1`, chờ `CREATE_COMPLETE` rồi xoá |
| Triển khai | CloudFormation | Tạo hoặc cập nhật stack `nt548-lab02-cfn` từ template đã đóng gói |

Stack pipeline tự tạo 5 IAM role, mỗi role chỉ dùng cho một việc:

| Role | Dùng cho | Quyền |
| --- | --- | --- |
| `RoleCodePipeline` | CodePipeline | Đọc/ghi bucket artifact, lấy mã từ repo, chạy dự án CodeBuild, tạo/cập nhật stack `nt548-lab02-cfn`, chuyển `RoleCloudFormation` cho bước deploy |
| `RoleCodeBuild` | CodeBuild (cfn-lint, package, taskcat) | `PowerUserAccess` (taskcat phải tạo VPC, NAT, EC2, Lambda thật) và chuyển role Lambda |
| `RoleCloudFormation` | Bước TrienKhai | `PowerUserAccess`, chuyển role Lambda và chuyển chính nó (nested stack dùng chung role deploy) |
| `RoleLambdaKhoaSg` | Lambda custom resource khoá Default SG | Ghi log, đọc rule và gỡ rule của Security Group |
| `RoleEventBridge` | Rule EventBridge | Chỉ được chạy đúng pipeline này |

### Chạy

1. Đăng nhập console sandbox, tạo access key cho `cloud_user` (**IAM → Users → cloud_user → Security credentials → Create access key → Command Line Interface**). Cấu hình vào một profile riêng để không đè khoá Learner Lab:

   ```powershell
   aws configure --profile sandbox
   $env:AWS_PROFILE = "sandbox"
   ```

   Nhập region `us-east-1`. Các lệnh bên dưới chạy trong cùng cửa sổ PowerShell này. Làm xong Câu 2 thì chạy `Remove-Item Env:AWS_PROFILE` (hoặc mở cửa sổ mới) trước khi quay lại Learner Lab; quên bước này thì Terraform sẽ báo `InvalidClientTokenId`.

2. Tạo pipeline và đẩy mã nguồn lên CodeCommit:

   ```powershell
   cd $HOME\Documents\nt548-lab02\cau2-cloudformation
   powershell -ExecutionPolicy Bypass -File scripts\tao_pipeline.ps1
   powershell -ExecutionPolicy Bypass -File scripts\day_code_len_codecommit.ps1
   ```

   - `tao_pipeline.ps1` tạo key pair `nt548-lab02` nếu chưa có (khoá lưu ở `~\.ssh\nt548-lab02.pem`), rồi tạo stack `nt548-lab02-pipeline` gồm repo CodeCommit, bucket artifact, 5 IAM role, dự án CodeBuild, CodePipeline và EventBridge rule.
   - `day_code_len_codecommit.ps1` push nhánh `main` lên CodeCommit (dùng `aws codecommit credential-helper`, không cần cài thêm gì). EventBridge tự chạy pipeline sau khi push.
   - Ngay khi được tạo, CodePipeline tự chạy thử một lần và lần này lỗi ở bước Nguon vì repo còn trống. Đó là bình thường; lần chạy do push mới là lần cần xem.

   Nếu tài khoản không có CodeCommit, dùng nguồn S3: `tao_pipeline.ps1 -LoaiNguon S3`, rồi `scripts\day_code_len_s3.ps1` (nén commit hiện tại thành zip và đưa lên bucket artifact; EventBridge bắt sự kiện file mới và chạy pipeline).

3. Theo dõi trên console **CodePipeline → nt548-lab02-pipeline**, hoặc:

   ```powershell
   aws codepipeline get-pipeline-state --name nt548-lab02-pipeline --query "stageStates[].[stageName,latestExecution.status]" --output table
   ```

   Thời gian thực tế trên sandbox: bước KiemTra khoảng 10 phút (taskcat chiếm khoảng 9 phút), bước TrienKhai khoảng 5 phút.

4. Kiểm tra stack thật bằng 13 test case như Lab 1:

   ```powershell
   powershell -ExecutionPolicy Bypass -File tests\kiem_tra_cfn.ps1 -KhoaSsh $HOME\.ssh\nt548-lab02.pem
   ```

### Dọn tài nguyên

```powershell
powershell -ExecutionPolicy Bypass -File scripts\xoa_tat_ca.ps1
```

Script xoá stack hạ tầng, làm rỗng bucket artifact, xoá stack pipeline và bucket taskcat. Repo CodeCommit được giữ lại; thêm `-XoaRepo` nếu muốn xoá luôn. Sandbox tự xoá mọi thứ sau 4 giờ, nhưng vẫn nên dọn ngay khi xong.

### Khi gặp lỗi

| Tình huống | Cách xử lý |
| --- | --- |
| TrienKhai báo `Stack ... ROLLBACK_COMPLETE` hoặc `non-updatable status` | Lần deploy trước lỗi để lại stack rỗng; chế độ `CREATE_UPDATE` không tự xoá stack hỏng. Chạy `aws cloudformation delete-stack --stack-name nt548-lab02-cfn` rồi `aws cloudformation wait stack-delete-complete --stack-name nt548-lab02-cfn`, sau đó bấm **Retry** ở bước TrienKhai |
| `Provided region_name 'us-east-1.' doesn't match` | Gõ thừa ký tự khi `aws configure`: chạy `aws configure set region us-east-1 --profile sandbox` |
| Taskcat lỗi quyền hoặc hết thời gian | Xem log CodeBuild trong CloudWatch Logs `/codebuild/nt548-lab02-pipeline`; tạm thời có thể chạy `tao_pipeline.ps1 -ChayTaskcat false` để kiểm tra phần còn lại |
| Lambda khoá Default SG lỗi | Như Lab 1: truyền `KhoaDefaultSg=false` (TC07 sẽ trượt) |
| Chạy trên Learner Lab | Không chạy được (xem mục "Vì sao chạy trên sandbox"). `scripts\kiem_tra_labrole.ps1` cho thấy `LabRole` không tin cậy CodeBuild và CodePipeline |

### Kết quả nhóm đã đạt

- Push lên CodeCommit → EventBridge tự kích hoạt pipeline; ở commit `31eb7de` cả 3 bước Nguon → KiemTra → TrienKhai đều xanh.
- CodeBuild: mọi phase Succeeded (bước BUILD 535 giây); taskcat tạo stack thử `CREATE_COMPLETE` rồi `DELETE_COMPLETE`.
- Stack `nt548-lab02-cfn` và 5 nested stack `CREATE_COMPLETE`; `kiem_tra_cfn.ps1` 13 đạt, 0 trượt.
- Hai lỗi gặp và đã sửa: role deploy thiếu `iam:PassRole` trên chính nó khi tạo nested stack (thêm policy `ChinhSachCfnTuChuyenRole`); stack hỏng `ROLLBACK_COMPLETE` không cập nhật được ở chế độ `CREATE_UPDATE` (xoá stack rỗng rồi Retry).

---

## 7. Câu 3: Jenkins + SonarQube + Trivy + microservices

### Hiểu nhanh

Một máy EC2 chạy đủ bộ CI/CD: Jenkins, SonarQube, Docker registry nội bộ và Kubernetes (k3s). Khi có commit mới trên GitHub, Jenkins tự kéo mã về, chạy unit test, gửi mã lên SonarQube chấm chất lượng, build 3 image Docker, quét lỗ hổng bằng Trivy, đẩy image lên registry, triển khai lên k3s và gọi thử các API. Bước nào không đạt thì dừng, bản lỗi không được triển khai.

### Ứng dụng

Một cửa hàng nhỏ gồm 3 microservices, mỗi dịch vụ là một image Docker riêng:

| Dịch vụ | Công nghệ | Vai trò |
| --- | --- | --- |
| `san-pham` | Python 3.12, FastAPI | Danh sách sản phẩm, tồn kho |
| `don-hang` | Python 3.12, FastAPI | Tạo đơn hàng; gọi `san-pham` để kiểm tra sản phẩm, tồn kho và tính tiền |
| `cong-vao` | nginx trên Alpine 3.24, chạy bằng user 10001 | Cổng vào duy nhất: phục vụ trang web và chuyển `/san-pham`, `/don-hang` tới dịch vụ tương ứng |

Unit test: 6 test cho `san-pham`, 7 test cho `don-hang`, độ phủ 100%.

### Hạ tầng

Một máy EC2 `t3.large` (Ubuntu 24.04) trong Learner Lab, tạo bằng Terraform (`ha-tang/`). Script `ha-tang/cai_dat.sh` chạy tự động khi máy khởi động lần đầu:

| Thành phần | Chạy ở đâu | Cổng |
| --- | --- | --- |
| Jenkins (cấu hình bằng JCasC, job tạo sẵn) | Docker, mạng host | 8080 |
| SonarQube Community Build | Docker | 9000 |
| Docker registry nội bộ | Docker, chỉ nghe `127.0.0.1` | 5000 |
| Kubernetes (k3s, 1 node) | systemd | 6443 (nội bộ) |
| Ứng dụng (NodePort) | k3s | 30080 |

Security Group chỉ mở 22, 8080, 9000, 30080 cho IP của quản trị viên.

### Pipeline Jenkins

```mermaid
flowchart LR
  A[push GitHub] -->|poll 2 phút| B[Chuan bi]
  B --> C[Unit test<br/>song song 2 dịch vụ]
  C --> D[SonarQube<br/>+ Quality Gate]
  D --> E[Build 3 image]
  E --> F[Trivy<br/>image + mã nguồn]
  F --> G[Push registry]
  G --> H[Deploy k3s<br/>rollout status]
  H --> I[Kiểm thử sau<br/>triển khai]
```

| Stage | Làm gì | Dừng pipeline khi |
| --- | --- | --- |
| Unit test | `pytest` trong container `python:3.12-slim`, xuất JUnit và coverage | Có test trượt |
| SonarQube + Quality Gate | `sonar-scanner` gửi mã nguồn và coverage lên SonarQube, chờ Quality Gate | Quality Gate đỏ |
| Build Docker image | Build `san-pham`, `don-hang`, `cong-vao`, tag `<số build>-<commit>` | Build lỗi |
| Trivy | Quét lỗ hổng 3 image; quét thư viện Python, secret, Dockerfile và manifest Kubernetes | Image có lỗ hổng CRITICAL đã có bản vá; mã nguồn có lỗi HIGH/CRITICAL |
| Push registry | Đẩy 3 image lên registry nội bộ | Đẩy lỗi |
| Deploy | `kubectl apply` với tag mới, chờ `rollout status` | Pod không lên trong 3 phút |
| Kiểm thử sau triển khai | Gọi 7 API qua NodePort 30080 | Mã HTTP sai |

Báo cáo Trivy được lưu thành artifact của mỗi lần build.

### Bảo mật

- Container chạy non-root (UID 10001), root filesystem chỉ đọc, bỏ hết Linux capabilities, không cho leo quyền.
- Namespace `nt548` bật Pod Security Standard mức `restricted`.
- NetworkPolicy chặn mặc định; chỉ `cong-vao` nhận kết nối từ ngoài, `san-pham` chỉ nhận từ `cong-vao` và `don-hang`, `don-hang` chỉ nhận từ `cong-vao`.
- Mật khẩu Jenkins, SonarQube và token được sinh ngẫu nhiên khi cài đặt, lưu trong `/etc/nt548/thong-tin.txt` (chỉ root đọc được), không có trong mã nguồn.
- Checkov quét manifest Kubernetes, Dockerfile và Terraform đều không lỗi.

### Chạy

Repo phải ở chế độ **public** trên GitHub để Jenkins tải mã nguồn mà không cần khoá.

```powershell
cd $HOME\Documents\nt548-lab02\cau3-microservices\ha-tang
$ip = (curl.exe -s https://checkip.amazonaws.com).Trim()
"my_ip_cidr = `"$ip/32`"" | Set-Content terraform.tfvars -Encoding ascii
terraform init
terraform apply
```

Máy cần khoảng 10–15 phút để cài Docker, k3s, SonarQube và Jenkins. Theo dõi và lấy tài khoản:

```powershell
ssh -i $HOME\.ssh\labsuser.pem ubuntu@<public_ip> "sudo tail -n 30 /var/log/nt548-cai-dat.log"
ssh -i $HOME\.ssh\labsuser.pem ubuntu@<public_ip> "sudo cat /etc/nt548/thong-tin.txt"
```

Sau đó:

1. Mở Jenkins (`terraform output jenkins_url`), đăng nhập `admin`. Job `nt548-microservices` đã có sẵn và tự chạy lần đầu trong vòng 2 phút.
2. Mở SonarQube (`terraform output sonarqube_url`) để xem kết quả phân tích dự án `nt548-microservices`.
3. Mở ứng dụng (`terraform output ung_dung_url`), chọn số lượng rồi bấm **Đặt hàng** để tạo đơn hàng.
4. Demo CI/CD: sửa mã (ví dụ thêm sản phẩm trong `services/san-pham/app/main.py` kèm test), push lên GitHub; trong vòng 2 phút Jenkins tự chạy và triển khai bản mới.

Khi Learner Lab hết phiên, máy EC2 dừng; lần Start Lab sau máy chạy lại, mọi dịch vụ tự khởi động nhưng **IP public đổi**. Chạy `terraform apply -refresh-only` để xem IP mới. Nếu IP nhà bạn đổi, chạy lại `terraform apply` với IP mới.

### Dọn tài nguyên

```powershell
terraform destroy
```

### Chạy thử trên máy local

```powershell
cd cau3-microservices\services\san-pham
pip install -r requirements.txt -r requirements-test.txt
pytest
```

Nếu có Docker Desktop: `docker compose up --build` trong `cau3-microservices`, rồi mở `http://localhost:8088`.

### Kết quả nhóm đã đạt

- Build #1 và #2 bị Trivy chặn vì image `cong-vao` (dựa trên `nginxinc/nginx-unprivileged`) có 5 lỗ hổng CRITICAL đã có bản vá (`brotli-libs`, `nginx`). Nhóm đổi sang `alpine:3.24` + nginx của Alpine + `apk upgrade`; build #3 xanh toàn bộ.
- SonarQube: Quality Gate Passed, 0 issue, trùng lặp 0.0%, độ phủ 100%.
- Kiểm thử sau triển khai: 7 đạt, 0 trượt; kubectl thấy đủ 3 deployment, 5 pod Running, NodePort 30080, 4 NetworkPolicy.
- Demo CI/CD: push commit `5e3afdd` (làm lại giao diện), Jenkins tự chạy build #4, mọi stage xanh, giao diện mới lên k3s.
