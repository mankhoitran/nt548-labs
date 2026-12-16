output "vpc_id" {
  description = "ID cua VPC"
  value       = module.vpc.vpc_id
}

output "public_subnet_id" {
  description = "ID cua public subnet"
  value       = module.vpc.public_subnet_id
}

output "private_subnet_id" {
  description = "ID cua private subnet"
  value       = module.vpc.private_subnet_id
}

output "igw_id" {
  description = "ID cua Internet Gateway"
  value       = module.vpc.igw_id
}

output "default_sg_id" {
  description = "ID cua Default Security Group da bi go het rule"
  value       = module.vpc.default_sg_id
}

output "nat_gateway_id" {
  description = "ID cua NAT Gateway"
  value       = module.nat_gateway.nat_gateway_id
}

output "nat_public_ip" {
  description = "IP public cua NAT Gateway"
  value       = module.nat_gateway.nat_public_ip
}

output "public_rt_id" {
  description = "ID cua public route table"
  value       = module.route_tables.public_rt_id
}

output "private_rt_id" {
  description = "ID cua private route table"
  value       = module.route_tables.private_rt_id
}

output "public_sg_id" {
  description = "ID cua Security Group cho bastion"
  value       = module.security_groups.public_sg_id
}

output "private_sg_id" {
  description = "ID cua Security Group cho may private"
  value       = module.security_groups.private_sg_id
}

output "bastion_public_ip" {
  description = "IP public cua bastion"
  value       = module.ec2.bastion_public_ip
}

output "private_ip" {
  description = "IP noi bo cua may private"
  value       = module.ec2.private_ip
}

output "ssh_config" {
  description = "Cau hinh SSH: ssh -F <file> nt548-bastion hoac nt548-private"
  value       = <<-EOT
    Host nt548-bastion
      HostName ${module.ec2.bastion_public_ip}
      User ec2-user
      IdentityFile ~/.ssh/labsuser.pem
      StrictHostKeyChecking accept-new

    Host nt548-private
      HostName ${module.ec2.private_ip}
      User ec2-user
      IdentityFile ~/.ssh/labsuser.pem
      ProxyJump nt548-bastion
      StrictHostKeyChecking accept-new
  EOT
}

output "flow_log_id" {
  description = "ID cua VPC Flow Log"
  value       = module.vpc.flow_log_id
}

output "flow_log_bucket" {
  description = "S3 bucket chua VPC Flow Logs"
  value       = module.flow_logs.bucket_name
}
