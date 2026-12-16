# NT548 – Bài thực hành 01: Triển khai hạ tầng AWS bằng Terraform và CloudFormation

Repo này dựng **cùng một hạ tầng mạng trên AWS** bằng hai công cụ: **Terraform** và **AWS CloudFormation**. Mỗi dịch vụ được viết thành một module (Terraform) hoặc một nested stack (CloudFormation), và có test case kiểm tra từng dịch vụ.

README đi theo thứ tự: bài làm gì → hạ tầng trông thế nào → thuật ngữ → đọc repo thế nào → chạy Terraform → chạy CloudFormation → test case → khác biệt giữa hai bản.

---

## 1. Bài này làm gì

Đề yêu cầu viết hạ tầng dưới dạng mã (Infrastructure as Code): thay vì bấm tay trên console AWS, mọi tài nguyên được mô tả trong file, chạy một lệnh là tạo đủ, chạy một lệnh khác là xoá sạch.

| Dịch vụ (điểm) | Đề yêu cầu | Nhóm làm |
| --- | --- | --- |
| VPC (3đ) | Public subnet (qua Internet Gateway), private subnet (qua NAT Gateway), Internet Gateway, Default Security Group | VPC `10.0.0.0/16`, public subnet `10.0.1.0/24`, private subnet `10.0.2.0/24`, Internet Gateway; Default SG bị gỡ hết rule |
| Route Tables (2đ) | Public RT đi ra Internet qua Internet Gateway; private RT đi qua NAT Gateway | Public RT `0.0.0.0/0 → IGW`, private RT `0.0.0.0/0 → NAT Gateway`, mỗi bảng gắn đúng subnet |
| NAT Gateway (1đ) | Cho máy trong private subnet ra Internet mà vẫn an toàn | NAT Gateway + Elastic IP đặt trong public subnet |
| EC2 (2đ) | Máy public truy cập được từ Internet; máy private chỉ vào được từ máy public | Máy **bastion** ở public subnet; máy private ở private subnet, chỉ SSH được qua bastion |
| Security Groups (2đ) | SG public chỉ cho SSH từ một IP cụ thể; SG private chỉ nhận kết nối từ máy public | SG bastion: SSH 22 chỉ từ IP `/32` của người quản trị; SG private: SSH 22 chỉ từ SG bastion |

Yêu cầu chung: viết dạng module, bảo đảm an toàn cho EC2, có test case cho từng dịch vụ, mã nguồn và README trên GitHub.

---

## 2. Hạ tầng trông thế nào

```mermaid
flowchart TB
  QT[Máy quản trị<br/>IP /32] -->|SSH 22| IGW[Internet Gateway]
  NET((Internet)) <--> IGW
  subgraph VPC[VPC 10.0.0.0/16 - us-east-1a]
    subgraph PUB[Public subnet 10.0.1.0/24]
      BA[EC2 bastion<br/>có IP public]
      NAT[NAT Gateway<br/>+ Elastic IP]
    end
    subgraph PRI[Private subnet 10.0.2.0/24]
      PR[EC2 private<br/>không có IP public]
    end
  end
  IGW --> BA
  BA -->|SSH 22| PR
  PR -->|ra Internet một chiều| NAT
  NAT --> IGW
```

Hiểu theo hai đường đi:

- **Đường quản trị:** người quản trị SSH vào **bastion** (chỉ IP của người quản trị mới vào được), từ bastion SSH tiếp sang **máy private**. Máy private không có IP public nên không ai từ Internet vào thẳng được.
- **Đường ra Internet của máy private:** khi cần tải gói, máy private đi qua **NAT Gateway** rồi ra Internet Gateway. Chiều ngược lại, Internet không thể chủ động kết nối vào.

Chi tiết cấu hình:

| Thành phần | Cấu hình |
| --- | --- |
| VPC | `10.0.0.0/16`, bật DNS support và DNS hostnames, một Availability Zone `us-east-1a` |
| Public subnet | `10.0.1.0/24`, tự gán IP public khi tạo máy |
| Private subnet | `10.0.2.0/24`, không gán IP public |
| NAT Gateway | Loại public, đặt trong public subnet, dùng một Elastic IP |
| EC2 | 2 máy `t3.micro`, Amazon Linux 2023, key pair `vockey`, bắt buộc IMDSv2, ổ đĩa mã hoá |
| Default Security Group | Không còn rule inbound/outbound nào |

Nhóm chỉ dùng một Availability Zone vì đề không yêu cầu tính sẵn sàng cao; như vậy chỉ cần một NAT Gateway, đỡ tốn tiền trên Learner Lab.

---

## 3. Thuật ngữ cần biết

| Thuật ngữ | Hiểu đơn giản |
| --- | --- |
| VPC | Mạng riêng của mình trên AWS |
| Subnet (public, private) | Một dải địa chỉ con trong VPC. Public subnet có đường ra Internet Gateway; private subnet thì không |
| Internet Gateway (IGW) | Cửa nối VPC với Internet |
| NAT Gateway | Cho máy trong private subnet đi ra Internet, nhưng Internet không đi vào được |
| Route Table | Bảng chỉ đường: gói tin tới địa chỉ nào thì đi qua cửa nào |
| Security Group (SG) | Tường lửa gắn vào máy EC2: cho phép cổng nào, từ đâu |
| Default Security Group | SG AWS tự tạo cho mỗi VPC; mặc định cho các máy trong cùng SG nói chuyện thoải mái, nên nhóm gỡ hết rule |
| Bastion host | Máy "cửa ngõ" duy nhất để quản trị viên SSH vào hệ thống |
| IMDSv2 | Cách an toàn hơn để máy EC2 đọc thông tin của chính nó, chống tấn công đánh cắp khoá |
| **Terraform**, module, state | Công cụ hạ tầng dưới dạng mã viết bằng HCL. Module là một thư mục mã dùng lại được. State là file ghi lại Terraform đã tạo những gì |
| `terraform test` | Kiểm thử có sẵn của Terraform: tạo tài nguyên thật, kiểm tra điều kiện, rồi tự xoá |
| **CloudFormation**, stack, nested stack | Công cụ hạ tầng dưới dạng mã của AWS, viết bằng YAML. Stack là một lần triển khai; nested stack là stack con được stack gốc gọi |
| Custom resource (Lambda) | Cách tự viết code để CloudFormation làm việc mà nó không có sẵn |
| cfn-lint | Công cụ kiểm tra lỗi trong template CloudFormation |

---

## 4. Repo có gì và nên đọc theo thứ tự nào

```text
nt548-lab01/
├── terraform/
│   ├── main.tf, variables.tf, outputs.tf, providers.tf, versions.tf
│   ├── terraform.tfvars.example
│   ├── modules/
│   │   ├── vpc/              VPC, 2 subnet, IGW, Default SG
│   │   ├── nat_gateway/      Elastic IP + NAT Gateway
│   │   ├── route_tables/     public RT, private RT, gắn subnet
│   │   ├── security_groups/  SG bastion, SG private
│   │   └── ec2/              bastion + máy private
│   └── tests/                4 file *.tftest.hcl (11 run)
├── cloudformation/
│   ├── main.yaml             stack gốc gọi 5 nested stack
│   ├── modules/              vpc, nat-gateway, route-tables, security-groups, ec2
│   └── tests/kiem_tra_cfn.ps1   kiểm tra TC01–TC13 trên stack thật
└── scripts/
    ├── cfn_trien_khai.ps1    đóng gói + triển khai CloudFormation
    └── cfn_xoa.ps1           xoá stack CloudFormation
```

Thứ tự đọc gợi ý:

1. `terraform/main.tf`: module gốc gọi 5 module và nối chúng với nhau (output của module trước là đầu vào của module sau).
2. Lần lượt `terraform/modules/vpc`, `nat_gateway`, `route_tables`, `security_groups`, `ec2`; mỗi module có `main.tf` (tài nguyên), `variables.tf` (đầu vào), `outputs.tf` (đầu ra).
3. `terraform/tests/`: cách từng dịch vụ được kiểm tra.
4. `cloudformation/main.yaml`, rồi 5 file trong `cloudformation/modules/`: cùng hạ tầng viết bằng CloudFormation, đặt cạnh bản Terraform để so sánh.
5. `cloudformation/tests/kiem_tra_cfn.ps1`: kiểm tra hạ tầng CloudFormation bằng AWS CLI và SSH.

---

## 5. Môi trường

| Thành phần | Phiên bản / giá trị |
| --- | --- |
| Tài khoản AWS | AWS Academy Learner Lab |
| Region | `us-east-1` |
| Key pair | `vockey` (file `labsuser.pem` tải từ **AWS Details → Download PEM**, đặt tại `~/.ssh/labsuser.pem`) |
| Terraform | ≥ 1.10 (đã thử với 1.17.3, AWS provider 6.75.0) |
| AWS CLI | v2 |
| Hệ điều hành | Windows 11, PowerShell 5.1, OpenSSH có sẵn của Windows |

Khoá AWS của Learner Lab đổi sau mỗi lần **Start Lab**. Trước khi chạy, copy khối *AWS CLI* trong **AWS Details** vào `~/.aws/credentials`, rồi kiểm tra:

```powershell
aws sts get-caller-identity
```

Lệnh in ra tài khoản và role `voclabs` là khoá đã đúng.

---

## 6. Chạy bằng Terraform

### 6.1. Tạo hạ tầng

```powershell
cd terraform
$ip = (curl.exe -s https://checkip.amazonaws.com).Trim()
"my_ip_cidr = `"$ip/32`"" | Set-Content terraform.tfvars -Encoding ascii
terraform init
terraform validate
terraform apply
```

- Dòng 2–3 lấy IP hiện tại của máy bạn và ghi vào `terraform.tfvars`; SG bastion chỉ cho đúng IP này SSH vào. File `terraform.tfvars` nằm trong `.gitignore`.
- Biến `my_ip_cidr` có kiểm tra đầu vào: truyền `0.0.0.0/0` (mở cho cả Internet) sẽ bị Terraform từ chối.
- `terraform apply` in ra kế hoạch, gõ `yes` để tạo. Sau khi xong, `terraform output` liệt kê ID các dịch vụ, IP bastion, IP NAT và cấu hình SSH.

### 6.2. Kiểm thử

Test tự động (tự tạo tài nguyên, kiểm tra rồi tự xoá, khoảng 8 phút):

```powershell
terraform test
```

Kết quả mong đợi: `Success! 11 passed, 0 failed.`

Kiểm tra kết nối thật sau khi `apply`:

```powershell
terraform output -raw ssh_config | Set-Content $HOME\.ssh\nt548_config -Encoding ascii
ssh -F $HOME\.ssh\nt548_config nt548-bastion "hostname"
ssh -F $HOME\.ssh\nt548_config nt548-private "curl -s https://checkip.amazonaws.com"
terraform output nat_public_ip
ssh -i $HOME\.ssh\labsuser.pem -o ConnectTimeout=5 ec2-user@<private_ip>
```

| Lệnh | Kết quả đúng | Test case |
| --- | --- | --- |
| `ssh ... nt548-bastion "hostname"` | In ra tên máy bastion | TC10 |
| `ssh ... nt548-private "curl ..."` | Vào được máy private qua bastion, in ra IP trùng `nat_public_ip` | TC11, TC12 |
| `ssh ... ec2-user@<private_ip>` (thay bằng output `private_ip`) | Timeout: không SSH thẳng vào máy private được | TC13 |

File `nt548_config` dùng `ProxyJump`: lệnh SSH vào `nt548-private` tự đi qua bastion.

### 6.3. Dọn tài nguyên

```powershell
terraform destroy
```

NAT Gateway tính tiền theo giờ và vẫn chạy khi phiên Learner Lab kết thúc, nên xoá ngay sau khi kiểm thử xong.

---

## 7. Chạy bằng CloudFormation

### 7.1. Tạo hạ tầng

```powershell
powershell -ExecutionPolicy Bypass -File scripts\cfn_trien_khai.ps1
```

Script làm 3 việc: tạo một S3 bucket chứa template con (nested stack bắt buộc template con nằm trên S3), lấy IP hiện tại của máy bạn, rồi đóng gói (`aws cloudformation package`) và triển khai stack `nt548-lab01-cfn`.

CloudFormation không có tài nguyên nào để quản lý Default Security Group, nên template dùng một custom resource: một hàm Lambda (chạy bằng `LabRole`) gỡ hết rule của SG mặc định. Nếu tài khoản không cho Lambda dùng `LabRole` (bước khoá Default SG bị lỗi), chạy lại với `-KhoaDefaultSg false`; khi đó TC07 sẽ trượt.

### 7.2. Kiểm thử

Kiểm tra lỗi template:

```powershell
pip install cfn-lint
cfn-lint cloudformation/main.yaml cloudformation/modules/*.yaml
```

Kiểm tra 13 test case trên stack thật (script đọc cấu hình bằng AWS CLI rồi SSH vào máy để thử kết nối):

```powershell
powershell -ExecutionPolicy Bypass -File cloudformation\tests\kiem_tra_cfn.ps1
```

Kết quả mong đợi: `Ket qua: 13 dat, 0 truot`.

### 7.3. Dọn tài nguyên

```powershell
powershell -ExecutionPolicy Bypass -File scripts\cfn_xoa.ps1
```

Script xoá stack gốc; CloudFormation tự xoá 5 nested stack theo đúng thứ tự phụ thuộc.

---

## 8. Test case

Cùng một bộ 13 test case áp dụng cho cả hai bản.

| ID | Dịch vụ | Kiểm tra | Terraform | CloudFormation |
| --- | --- | --- | --- | --- |
| TC01 | VPC | CIDR `10.0.0.0/16`, bật DNS hostnames | `vpc.tftest.hcl` | `kiem_tra_cfn.ps1` |
| TC02 | Public subnet | Tự gán IP public | `vpc.tftest.hcl` | `kiem_tra_cfn.ps1` |
| TC03 | Private subnet | Không tự gán IP public | `vpc.tftest.hcl` | `kiem_tra_cfn.ps1` |
| TC04 | Internet Gateway | Gắn vào VPC | `vpc.tftest.hcl` | `kiem_tra_cfn.ps1` |
| TC05 | NAT Gateway | Nằm trong public subnet, có Elastic IP | `nat_va_route.tftest.hcl` | `kiem_tra_cfn.ps1` |
| TC06 | Route Tables | Public → IGW, private → NAT, gắn đúng subnet | `nat_va_route.tftest.hcl` | `kiem_tra_cfn.ps1` |
| TC07 | Default SG | Không còn rule inbound/outbound | `vpc.tftest.hcl` | `kiem_tra_cfn.ps1` |
| TC08 | SG public | Chỉ 1 rule: SSH 22 từ IP/32; chặn `0.0.0.0/0` | `security_groups.tftest.hcl` | `kiem_tra_cfn.ps1` |
| TC09 | SG private | SSH 22 chỉ từ SG public | `security_groups.tftest.hcl` | `kiem_tra_cfn.ps1` |
| TC10 | EC2 bastion | Có IP public, SSH vào được | `ec2.tftest.hcl` + `ssh` | `kiem_tra_cfn.ps1` |
| TC11 | EC2 private | Không có IP public, vào được qua bastion | `ec2.tftest.hcl` + `ssh` | `kiem_tra_cfn.ps1` |
| TC12 | NAT (end-to-end) | Máy private ra Internet bằng IP của NAT | `ssh` + `curl` | `kiem_tra_cfn.ps1` |
| TC13 | Kiểm tra âm | SSH thẳng vào máy private bị timeout | `ssh` | `kiem_tra_cfn.ps1` |

Kết quả nhóm đã đạt: `terraform test` 11 passed, 0 failed; SSH đạt TC10–TC13; `kiem_tra_cfn.ps1` 13 đạt, 0 trượt; `cfn-lint` không báo lỗi.

---

## 9. Khác biệt giữa hai bản

| Điểm | Terraform | CloudFormation |
| --- | --- | --- |
| Ngôn ngữ | HCL | YAML |
| Chia module | Thư mục module, gọi trực tiếp | Nested stack, template con phải nằm trên S3 |
| Default Security Group | Có sẵn `aws_default_security_group`, khai báo không có rule là gỡ hết | Không quản lý được, phải dùng custom resource (Lambda) để gỡ rule |
| SSH từ bastion sang máy private | SG bastion đi ra theo Security Group của máy private | SG bastion đi ra theo dải `10.0.2.0/24`, tránh hai SG tham chiếu vòng nhau |
| Chọn AMI | `data "aws_ami"` tìm Amazon Linux 2023 mới nhất | Đọc từ SSM Parameter Store |
| Chặn mở SSH cho cả Internet | `validation` trên biến `my_ip_cidr` | `Rules` trong template |
| Kiểm thử | `terraform test` có sẵn | `cfn-lint` cho cú pháp; kiểm thử hạ tầng phải tự viết script |
| Lưu trạng thái | File `tfstate` (người dùng tự giữ) | AWS giữ trong stack |
