output "bucket_name" {
  description = "Ten S3 bucket chua flow log"
  value       = local.ten_bucket
}

output "bucket_arn" {
  description = "ARN cua S3 bucket chua flow log, chi tra ve sau khi bucket policy da san sang"
  value       = local.arn_bucket

  depends_on = [aws_s3_bucket_policy.flow_logs]
}
