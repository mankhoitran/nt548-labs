module "flow_logs" {
  source = "./modules/flow_logs"

  ten_du_an       = var.ten_du_an
  so_ngay_giu_log = var.so_ngay_giu_flow_log
}

module "vpc" {
  source = "./modules/vpc"

  ten_du_an           = var.ten_du_an
  vpc_cidr            = var.vpc_cidr
  public_subnet_cidr  = var.public_subnet_cidr
  private_subnet_cidr = var.private_subnet_cidr
  az                  = var.availability_zone
  bat_flow_log        = true
  flow_log_bucket_arn = module.flow_logs.bucket_arn
}

module "nat_gateway" {
  source = "./modules/nat_gateway"

  ten_du_an        = var.ten_du_an
  public_subnet_id = module.vpc.public_subnet_id

  depends_on = [module.vpc]
}

module "route_tables" {
  source = "./modules/route_tables"

  ten_du_an         = var.ten_du_an
  vpc_id            = module.vpc.vpc_id
  igw_id            = module.vpc.igw_id
  nat_gateway_id    = module.nat_gateway.nat_gateway_id
  public_subnet_id  = module.vpc.public_subnet_id
  private_subnet_id = module.vpc.private_subnet_id
}

module "security_groups" {
  source = "./modules/security_groups"

  ten_du_an  = var.ten_du_an
  vpc_id     = module.vpc.vpc_id
  my_ip_cidr = var.my_ip_cidr
}

module "ec2" {
  source = "./modules/ec2"

  ten_du_an            = var.ten_du_an
  instance_type        = var.instance_type
  key_name             = var.key_name
  iam_instance_profile = var.iam_instance_profile
  public_subnet_id     = module.vpc.public_subnet_id
  private_subnet_id    = module.vpc.private_subnet_id
  public_sg_id         = module.security_groups.public_sg_id
  private_sg_id        = module.security_groups.private_sg_id

  depends_on = [module.route_tables]
}
