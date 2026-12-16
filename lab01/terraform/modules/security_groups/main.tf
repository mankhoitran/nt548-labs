resource "aws_security_group" "cong_khai" {
  name        = "${var.ten_du_an}-public-sg"
  description = "Bastion: chi nhan SSH tu IP cua nguoi quan tri"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.ten_du_an}-public-sg"
  }
}

resource "aws_security_group" "rieng_tu" {
  name        = "${var.ten_du_an}-private-sg"
  description = "May private: chi nhan SSH tu Security Group cua bastion"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.ten_du_an}-private-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "cong_khai_ssh_tu_ip_quan_tri" {
  security_group_id = aws_security_group.cong_khai.id
  description       = "SSH tu IP cua nguoi quan tri"
  cidr_ipv4         = var.my_ip_cidr
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
}

resource "aws_vpc_security_group_egress_rule" "cong_khai_ssh_toi_private" {
  security_group_id            = aws_security_group.cong_khai.id
  description                  = "SSH tu bastion toi may private"
  referenced_security_group_id = aws_security_group.rieng_tu.id
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
}

resource "aws_vpc_security_group_egress_rule" "cong_khai_https" {
  security_group_id = aws_security_group.cong_khai.id
  description       = "HTTPS ra Internet de cap nhat goi"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_vpc_security_group_egress_rule" "cong_khai_http" {
  security_group_id = aws_security_group.cong_khai.id
  description       = "HTTP ra Internet de cap nhat goi"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

resource "aws_vpc_security_group_ingress_rule" "rieng_tu_ssh_tu_bastion" {
  security_group_id            = aws_security_group.rieng_tu.id
  description                  = "SSH chi tu Security Group cua bastion"
  referenced_security_group_id = aws_security_group.cong_khai.id
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
}

resource "aws_vpc_security_group_egress_rule" "rieng_tu_https" {
  security_group_id = aws_security_group.rieng_tu.id
  description       = "HTTPS ra Internet qua NAT Gateway"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_vpc_security_group_egress_rule" "rieng_tu_http" {
  security_group_id = aws_security_group.rieng_tu.id
  description       = "HTTP ra Internet qua NAT Gateway"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}
