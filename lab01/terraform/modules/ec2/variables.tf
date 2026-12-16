variable "ten_du_an" {
  description = "Tien to dat ten cho tai nguyen"
  type        = string
}

variable "instance_type" {
  description = "Loai may EC2"
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "Ten key pair dung de SSH (Learner Lab: vockey)"
  type        = string
}

variable "iam_instance_profile" {
  description = "Instance profile gan cho EC2 (Learner Lab: LabInstanceProfile), null neu khong dung"
  type        = string
  default     = null
}

variable "public_subnet_id" {
  description = "ID cua public subnet dat bastion"
  type        = string
}

variable "private_subnet_id" {
  description = "ID cua private subnet dat may private"
  type        = string
}

variable "public_sg_id" {
  description = "ID cua Security Group cho bastion"
  type        = string
}

variable "private_sg_id" {
  description = "ID cua Security Group cho may private"
  type        = string
}
