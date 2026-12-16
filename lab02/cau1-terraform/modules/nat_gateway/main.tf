resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "${var.ten_du_an}-nat-eip"
  }
}

resource "aws_nat_gateway" "chinh" {
  allocation_id = aws_eip.nat.id
  subnet_id     = var.public_subnet_id

  tags = {
    Name = "${var.ten_du_an}-nat"
  }
}
