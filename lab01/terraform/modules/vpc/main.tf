resource "aws_vpc" "chinh" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.ten_du_an}-vpc"
  }
}

resource "aws_subnet" "cong_khai" {
  vpc_id                  = aws_vpc.chinh.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = var.az
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.ten_du_an}-public-subnet"
  }
}

resource "aws_subnet" "rieng_tu" {
  vpc_id                  = aws_vpc.chinh.id
  cidr_block              = var.private_subnet_cidr
  availability_zone       = var.az
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.ten_du_an}-private-subnet"
  }
}

resource "aws_internet_gateway" "chinh" {
  vpc_id = aws_vpc.chinh.id

  tags = {
    Name = "${var.ten_du_an}-igw"
  }
}

resource "aws_default_security_group" "mac_dinh" {
  vpc_id = aws_vpc.chinh.id

  tags = {
    Name = "${var.ten_du_an}-default-sg-khoa"
  }
}
