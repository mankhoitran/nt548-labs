output "nat_gateway_id" {
  description = "ID cua NAT Gateway"
  value       = aws_nat_gateway.chinh.id
}

output "nat_public_ip" {
  description = "IP public (EIP) ma private subnet dung de ra Internet"
  value       = aws_eip.nat.public_ip
}
