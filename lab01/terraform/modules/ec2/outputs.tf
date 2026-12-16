output "bastion_id" {
  description = "ID cua may bastion"
  value       = aws_instance.cong_khai.id
}

output "bastion_public_ip" {
  description = "IP public cua bastion"
  value       = aws_instance.cong_khai.public_ip
}

output "private_instance_id" {
  description = "ID cua may private"
  value       = aws_instance.rieng_tu.id
}

output "private_ip" {
  description = "IP noi bo cua may private"
  value       = aws_instance.rieng_tu.private_ip
}
