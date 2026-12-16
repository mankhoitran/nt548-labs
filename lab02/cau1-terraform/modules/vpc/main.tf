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
  map_public_ip_on_launch = false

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

resource "aws_flow_log" "vpc" {
  count = var.bat_flow_log ? 1 : 0

  vpc_id                   = aws_vpc.chinh.id
  traffic_type             = "ALL"
  log_destination_type     = "s3"
  log_destination          = var.flow_log_bucket_arn
  max_aggregation_interval = 600

  tags = {
    Name = "${var.ten_du_an}-flow-log"
  }

  lifecycle {
    precondition {
      condition     = var.flow_log_bucket_arn != null
      error_message = "Can truyen flow_log_bucket_arn khi bat_flow_log = true."
    }
  }
}
