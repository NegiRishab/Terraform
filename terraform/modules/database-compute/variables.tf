variable "name_prefix" {
  description = "Prefix used to name the persistent database EC2 instance."
  type        = string
}

variable "ami_id" {
  description = "Amazon Linux 2023 AMI ID for the database EC2 instance."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for MongoDB and Redis."
  type        = string
}

variable "private_subnet_id" {
  description = "Private subnet for the database EC2 instance."
  type        = string
}

variable "database_security_group_id" {
  description = "Security group allowing MongoDB and Redis only from application EC2."
  type        = string
}

variable "instance_profile_name" {
  description = "Database EC2 instance profile with SSM permissions."
  type        = string
}

variable "root_volume_size" {
  description = "Encrypted root EBS volume size in GiB."
  type        = number
  default     = 20
}

variable "tags" {
  description = "Additional tags for database EC2 and its root volume."
  type        = map(string)
  default     = {}
}
