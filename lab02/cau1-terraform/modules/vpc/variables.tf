variable "ten_du_an" {
  description = "Tien to dat ten cho tai nguyen"
  type        = string
}

variable "vpc_cidr" {
  description = "Dai dia chi cua VPC"
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr phai la mot dai CIDR hop le, vi du 10.0.0.0/16."
  }
}

variable "public_subnet_cidr" {
  description = "Dai dia chi cua public subnet, nam trong vpc_cidr"
  type        = string
}

variable "private_subnet_cidr" {
  description = "Dai dia chi cua private subnet, nam trong vpc_cidr"
  type        = string
}

variable "az" {
  description = "Availability Zone dat ca hai subnet"
  type        = string
}

variable "bat_flow_log" {
  description = "Bat VPC Flow Logs ghi vao S3 hay khong"
  type        = bool
  default     = false
}

variable "flow_log_bucket_arn" {
  description = "ARN cua S3 bucket nhan VPC Flow Logs, bat buoc khi bat_flow_log = true"
  type        = string
  default     = null
}
