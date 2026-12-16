provider "aws" {
  region = "us-east-1"
}

variables {
  ten_du_an           = "nt548-test"
  vpc_cidr            = "10.0.0.0/16"
  public_subnet_cidr  = "10.0.1.0/24"
  private_subnet_cidr = "10.0.2.0/24"
  az                  = "us-east-1a"
  my_ip_cidr          = "203.0.113.10/32"
}

run "chuan_bi_vpc" {
  module {
    source = "./modules/vpc"
  }
}

run "tc08_tc09_security_groups" {
  module {
    source = "./modules/security_groups"
  }

  variables {
    vpc_id = run.chuan_bi_vpc.vpc_id
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.cong_khai_ssh_tu_ip_quan_tri.cidr_ipv4 == "203.0.113.10/32"
    error_message = "TC08: SG public chi duoc nhan SSH tu IP quan tri"
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.cong_khai_ssh_tu_ip_quan_tri.from_port == 22 && aws_vpc_security_group_ingress_rule.cong_khai_ssh_tu_ip_quan_tri.to_port == 22 && aws_vpc_security_group_ingress_rule.cong_khai_ssh_tu_ip_quan_tri.ip_protocol == "tcp"
    error_message = "TC08: SG public chi mo dung cong TCP 22"
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.rieng_tu_ssh_tu_bastion.referenced_security_group_id == aws_security_group.cong_khai.id
    error_message = "TC09: SG private chi nhan SSH tu SG public"
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.rieng_tu_ssh_tu_bastion.cidr_ipv4 == null
    error_message = "TC09: SG private khong duoc mo theo dai CIDR"
  }
}

run "kiem_tra_chan_ip_0_0_0_0" {
  command = plan

  module {
    source = "./modules/security_groups"
  }

  variables {
    vpc_id     = run.chuan_bi_vpc.vpc_id
    my_ip_cidr = "0.0.0.0/0"
  }

  expect_failures = [
    var.my_ip_cidr,
  ]
}
