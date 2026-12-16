variable "ten_du_an" {
  description = "Tien to dat ten cho tai nguyen"
  type        = string
}

variable "vpc_id" {
  description = "ID cua VPC chua hai Security Group"
  type        = string
}

variable "my_ip_cidr" {
  description = "IP duoc phep SSH vao bastion, dang x.x.x.x/32"
  type        = string
  sensitive   = true

  validation {
    condition     = can(cidrhost(var.my_ip_cidr, 0)) && var.my_ip_cidr != "0.0.0.0/0"
    error_message = "my_ip_cidr phai la CIDR hop le (vi du 113.161.45.20/32) va khong duoc la 0.0.0.0/0."
  }
}
