provider "aws" {
  region = "us-east-1"
}

variables {
  ten_du_an           = "nt548-test"
  vpc_cidr            = "10.0.0.0/16"
  public_subnet_cidr  = "10.0.1.0/24"
  private_subnet_cidr = "10.0.2.0/24"
  az                  = "us-east-1a"
}

run "tc01_tc03_cau_hinh_vpc_va_subnet" {
  command = plan

  module {
    source = "./modules/vpc"
  }

  assert {
    condition     = aws_vpc.chinh.cidr_block == "10.0.0.0/16"
    error_message = "TC01: VPC phai co CIDR 10.0.0.0/16"
  }

  assert {
    condition     = aws_vpc.chinh.enable_dns_hostnames
    error_message = "TC01: VPC phai bat DNS hostnames"
  }

  assert {
    condition     = aws_subnet.cong_khai.cidr_block == "10.0.1.0/24" && !aws_subnet.cong_khai.map_public_ip_on_launch
    error_message = "TC02: public subnet phai co CIDR 10.0.1.0/24 va khong tu gan IP public cho moi may (CKV_AWS_130)"
  }

  assert {
    condition     = !aws_subnet.rieng_tu.map_public_ip_on_launch
    error_message = "TC03: private subnet khong duoc tu gan IP public"
  }
}

run "tc04_tc07_trien_khai_that" {
  command = apply

  module {
    source = "./modules/vpc"
  }

  assert {
    condition     = aws_internet_gateway.chinh.vpc_id == aws_vpc.chinh.id
    error_message = "TC04: Internet Gateway phai gan vao VPC"
  }

  assert {
    condition     = aws_subnet.cong_khai.vpc_id == aws_vpc.chinh.id && aws_subnet.rieng_tu.vpc_id == aws_vpc.chinh.id
    error_message = "Hai subnet phai nam trong VPC"
  }

  assert {
    condition     = length(aws_default_security_group.mac_dinh.ingress) == 0 && length(aws_default_security_group.mac_dinh.egress) == 0
    error_message = "TC07: Default SG phai khong con rule nao"
  }
}
