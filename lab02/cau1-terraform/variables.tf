variable "region" {
  description = "Region AWS (Learner Lab chi cho phep us-east-1 va us-west-2)"
  type        = string
  default     = "us-east-1"
}

variable "ten_du_an" {
  description = "Tien to dat ten cho moi tai nguyen"
  type        = string
  default     = "nt548-lab02-tf"
}

variable "availability_zone" {
  description = "Availability Zone dat ca hai subnet"
  type        = string
  default     = "us-east-1a"
}

variable "vpc_cidr" {
  description = "Dai dia chi cua VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "Dai dia chi cua public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "private_subnet_cidr" {
  description = "Dai dia chi cua private subnet"
  type        = string
  default     = "10.0.2.0/24"
}

variable "my_ip_cidr" {
  description = "IP duoc phep SSH vao bastion, dang x.x.x.x/32 (terraform.tfvars hoac bien TF_VAR_my_ip_cidr)"
  type        = string
  sensitive   = true
}

variable "instance_type" {
  description = "Loai may EC2"
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "Ten key pair dung de SSH"
  type        = string
  default     = "vockey"
}

variable "iam_instance_profile" {
  description = "Instance profile gan cho EC2 (Learner Lab co san LabInstanceProfile)"
  type        = string
  default     = "LabInstanceProfile"
}

variable "so_ngay_giu_flow_log" {
  description = "So ngay giu VPC Flow Logs trong S3 truoc khi tu xoa"
  type        = number
  default     = 30
}
