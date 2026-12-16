provider "aws" {
  region = "us-east-1"
}

variables {
  ten_du_an            = "nt548-test"
  vpc_cidr             = "10.0.0.0/16"
  public_subnet_cidr   = "10.0.1.0/24"
  private_subnet_cidr  = "10.0.2.0/24"
  az                   = "us-east-1a"
  my_ip_cidr           = "203.0.113.10/32"
  instance_type        = "t3.micro"
  key_name             = "vockey"
  iam_instance_profile = "LabInstanceProfile"
}

run "chuan_bi_vpc" {
  module {
    source = "./modules/vpc"
  }
}

run "chuan_bi_sg" {
  module {
    source = "./modules/security_groups"
  }

  variables {
    vpc_id = run.chuan_bi_vpc.vpc_id
  }
}

run "tc10_tc11_ec2" {
  module {
    source = "./modules/ec2"
  }

  variables {
    public_subnet_id  = run.chuan_bi_vpc.public_subnet_id
    private_subnet_id = run.chuan_bi_vpc.private_subnet_id
    public_sg_id      = run.chuan_bi_sg.public_sg_id
    private_sg_id     = run.chuan_bi_sg.private_sg_id
  }

  assert {
    condition     = aws_instance.cong_khai.public_ip != "" && aws_instance.cong_khai.subnet_id == run.chuan_bi_vpc.public_subnet_id
    error_message = "TC10: bastion phai nam o public subnet va co IP public"
  }

  assert {
    condition     = aws_instance.rieng_tu.public_ip == "" && aws_instance.rieng_tu.subnet_id == run.chuan_bi_vpc.private_subnet_id
    error_message = "TC11: may private phai nam o private subnet va khong co IP public"
  }

  assert {
    condition     = contains(aws_instance.cong_khai.vpc_security_group_ids, run.chuan_bi_sg.public_sg_id) && contains(aws_instance.rieng_tu.vpc_security_group_ids, run.chuan_bi_sg.private_sg_id)
    error_message = "Moi may phai gan dung Security Group cua no"
  }

  assert {
    condition     = aws_instance.cong_khai.metadata_options[0].http_tokens == "required" && aws_instance.rieng_tu.metadata_options[0].http_tokens == "required"
    error_message = "Hai may phai bat buoc IMDSv2"
  }

  assert {
    condition     = aws_instance.cong_khai.root_block_device[0].encrypted && aws_instance.rieng_tu.root_block_device[0].encrypted
    error_message = "O dia cua hai may phai duoc ma hoa"
  }

  assert {
    condition     = aws_instance.cong_khai.monitoring && aws_instance.rieng_tu.monitoring
    error_message = "Hai may phai bat detailed monitoring (CKV_AWS_126)"
  }

  assert {
    condition     = aws_instance.cong_khai.ebs_optimized && aws_instance.rieng_tu.ebs_optimized
    error_message = "Hai may phai bat EBS optimized (CKV_AWS_135)"
  }
}
