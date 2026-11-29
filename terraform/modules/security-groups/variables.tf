variable "name_prefix" {
  description = "Prefix used for security group names and tags."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID where the security groups will be created."
  type        = string
}
