resource "aws_route_table" "cong_khai" {
  vpc_id = var.vpc_id

  tags = {
    Name = "${var.ten_du_an}-public-rt"
  }
}

resource "aws_route" "cong_khai_ra_internet" {
  route_table_id         = aws_route_table.cong_khai.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = var.igw_id
}

resource "aws_route_table_association" "cong_khai" {
  subnet_id      = var.public_subnet_id
  route_table_id = aws_route_table.cong_khai.id
}

resource "aws_route_table" "rieng_tu" {
  vpc_id = var.vpc_id

  tags = {
    Name = "${var.ten_du_an}-private-rt"
  }
}

resource "aws_route" "rieng_tu_qua_nat" {
  route_table_id         = aws_route_table.rieng_tu.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = var.nat_gateway_id
}

resource "aws_route_table_association" "rieng_tu" {
  subnet_id      = var.private_subnet_id
  route_table_id = aws_route_table.rieng_tu.id
}
