data "aws_vpc" "mac_dinh" {
  default = true
}

data "aws_subnet" "mac_dinh" {
  vpc_id            = data.aws_vpc.mac_dinh.id
  availability_zone = var.availability_zone
  default_for_az    = true
}

data "aws_ssm_parameter" "ubuntu" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

locals {
  cong_mo = {
    ssh       = 22
    jenkins   = 8080
    sonarqube = 9000
    ung_dung  = 30080
  }
}

resource "aws_security_group" "may_cicd" {
  name        = "${var.ten_du_an}-sg"
  description = "May chu CI/CD: chi IP quan tri duoc vao SSH, Jenkins, SonarQube va ung dung"
  vpc_id      = data.aws_vpc.mac_dinh.id

  tags = {
    Name = "${var.ten_du_an}-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "tu_ip_quan_tri" {
  for_each = local.cong_mo

  security_group_id = aws_security_group.may_cicd.id
  description       = "${each.key} tu IP quan tri"
  cidr_ipv4         = var.my_ip_cidr
  ip_protocol       = "tcp"
  from_port         = each.value
  to_port           = each.value
}

resource "aws_vpc_security_group_egress_rule" "ra_internet" {
  security_group_id = aws_security_group.may_cicd.id
  description       = "Tai goi apt, image Docker, plugin Jenkins va ma nguon GitHub"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_instance" "may_cicd" {
  #checkov:skip=CKV_AWS_88:May chu CI/CD can IP public de quan tri vien mo Jenkins, SonarQube va ung dung; SG chi mo cho IP quan tri
  ami                         = data.aws_ssm_parameter.ubuntu.value
  instance_type               = var.instance_type
  subnet_id                   = data.aws_subnet.mac_dinh.id
  vpc_security_group_ids      = [aws_security_group.may_cicd.id]
  key_name                    = var.key_name
  iam_instance_profile        = var.iam_instance_profile
  associate_public_ip_address = true
  monitoring                  = true
  ebs_optimized               = true

  user_data = templatefile("${path.module}/user_data.sh.tftpl", {
    repo_url = var.repo_url
    nhanh    = var.nhanh
  })
  user_data_replace_on_change = true

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = var.kich_thuoc_o_dia
    encrypted   = true
  }

  tags = {
    Name = "${var.ten_du_an}-may-chu"
  }
}
