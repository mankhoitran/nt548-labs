output "vpc_id" {
  description = "ID cua VPC"
  value       = aws_vpc.chinh.id
}

output "vpc_cidr" {
  description = "Dai dia chi cua VPC"
  value       = aws_vpc.chinh.cidr_block
}

output "public_subnet_id" {
  description = "ID cua public subnet"
  value       = aws_subnet.cong_khai.id
}

output "private_subnet_id" {
  description = "ID cua private subnet"
  value       = aws_subnet.rieng_tu.id
}

output "igw_id" {
  description = "ID cua Internet Gateway"
  value       = aws_internet_gateway.chinh.id
}

output "default_sg_id" {
  description = "ID cua Default Security Group"
  value       = aws_default_security_group.mac_dinh.id
}

output "flow_log_id" {
  description = "ID cua VPC Flow Log, null neu khong bat"
  value       = try(aws_flow_log.vpc[0].id, null)
}
