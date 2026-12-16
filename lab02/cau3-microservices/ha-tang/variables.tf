variable "region" {
  description = "Region AWS cua Learner Lab"
  type        = string
  default     = "us-east-1"
}

variable "ten_du_an" {
  description = "Tien to dat ten cho tai nguyen"
  type        = string
  default     = "nt548-lab02-cicd"
}

variable "availability_zone" {
  description = "AZ dat may chu CI/CD (dung subnet mac dinh cua AZ nay)"
  type        = string
  default     = "us-east-1a"
}

variable "my_ip_cidr" {
  description = "IP duoc phep truy cap SSH, Jenkins, SonarQube va ung dung, dang x.x.x.x/32"
  type        = string
  sensitive   = true

  validation {
    condition     = can(cidrhost(var.my_ip_cidr, 0)) && var.my_ip_cidr != "0.0.0.0/0"
    error_message = "my_ip_cidr phai la CIDR hop le (vi du 113.161.45.20/32) va khong duoc la 0.0.0.0/0."
  }
}

variable "instance_type" {
  description = "Loai may chu; Jenkins + SonarQube + k3s can toi thieu 8 GB RAM"
  type        = string
  default     = "t3.large"
}

variable "kich_thuoc_o_dia" {
  description = "Dung luong o dia goc (GB)"
  type        = number
  default     = 40
}

variable "key_name" {
  description = "Key pair co san cua Learner Lab"
  type        = string
  default     = "vockey"
}

variable "iam_instance_profile" {
  description = "Instance profile co san cua Learner Lab"
  type        = string
  default     = "LabInstanceProfile"
}

variable "repo_url" {
  description = "Repo GitHub cong khai chua ma nguon Lab 2"
  type        = string
  default     = "https://github.com/MINHMHNIM/nt548-lab02.git"
}

variable "nhanh" {
  description = "Nhanh Git ma Jenkins theo doi"
  type        = string
  default     = "main"
}
