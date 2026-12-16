output "public_sg_id" {
  description = "ID cua Security Group cho bastion"
  value       = aws_security_group.cong_khai.id
}

output "private_sg_id" {
  description = "ID cua Security Group cho may private"
  value       = aws_security_group.rieng_tu.id
}
