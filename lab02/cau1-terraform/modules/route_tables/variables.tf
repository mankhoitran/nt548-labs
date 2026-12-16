variable "ten_du_an" {
  description = "Tien to dat ten cho tai nguyen"
  type        = string
}

variable "vpc_id" {
  description = "ID cua VPC"
  type        = string
}

variable "igw_id" {
  description = "ID cua Internet Gateway cho public route table"
  type        = string
}

variable "nat_gateway_id" {
  description = "ID cua NAT Gateway cho private route table"
  type        = string
}

variable "public_subnet_id" {
  description = "ID cua public subnet"
  type        = string
}

variable "private_subnet_id" {
  description = "ID cua private subnet"
  type        = string
}
