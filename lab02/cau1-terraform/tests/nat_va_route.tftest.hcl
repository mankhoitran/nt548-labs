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

run "chuan_bi_vpc" {
  module {
    source = "./modules/vpc"
  }
}

run "tc05_nat_gateway" {
  module {
    source = "./modules/nat_gateway"
  }

  variables {
    public_subnet_id = run.chuan_bi_vpc.public_subnet_id
  }

  assert {
    condition     = aws_nat_gateway.chinh.subnet_id == run.chuan_bi_vpc.public_subnet_id
    error_message = "TC05: NAT Gateway phai nam trong public subnet"
  }

  assert {
    condition     = aws_nat_gateway.chinh.allocation_id == aws_eip.nat.id && aws_eip.nat.public_ip != ""
    error_message = "TC05: NAT Gateway phai co Elastic IP"
  }

  assert {
    condition     = aws_nat_gateway.chinh.connectivity_type == "public"
    error_message = "TC05: NAT Gateway phai la loai public"
  }
}

run "tc06_route_tables" {
  module {
    source = "./modules/route_tables"
  }

  variables {
    vpc_id            = run.chuan_bi_vpc.vpc_id
    igw_id            = run.chuan_bi_vpc.igw_id
    nat_gateway_id    = run.tc05_nat_gateway.nat_gateway_id
    public_subnet_id  = run.chuan_bi_vpc.public_subnet_id
    private_subnet_id = run.chuan_bi_vpc.private_subnet_id
  }

  assert {
    condition     = aws_route.cong_khai_ra_internet.destination_cidr_block == "0.0.0.0/0" && aws_route.cong_khai_ra_internet.gateway_id == run.chuan_bi_vpc.igw_id
    error_message = "TC06: public route table phai co route 0.0.0.0/0 tro toi Internet Gateway"
  }

  assert {
    condition     = aws_route.rieng_tu_qua_nat.destination_cidr_block == "0.0.0.0/0" && aws_route.rieng_tu_qua_nat.nat_gateway_id == run.tc05_nat_gateway.nat_gateway_id
    error_message = "TC06: private route table phai co route 0.0.0.0/0 tro toi NAT Gateway"
  }

  assert {
    condition     = aws_route_table_association.cong_khai.subnet_id == run.chuan_bi_vpc.public_subnet_id
    error_message = "TC06: public route table phai gan vao public subnet"
  }

  assert {
    condition     = aws_route_table_association.rieng_tu.subnet_id == run.chuan_bi_vpc.private_subnet_id
    error_message = "TC06: private route table phai gan vao private subnet"
  }
}
