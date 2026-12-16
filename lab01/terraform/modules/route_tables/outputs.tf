output "public_rt_id" {
  description = "ID cua public route table"
  value       = aws_route_table.cong_khai.id
}

output "private_rt_id" {
  description = "ID cua private route table"
  value       = aws_route_table.rieng_tu.id
}
