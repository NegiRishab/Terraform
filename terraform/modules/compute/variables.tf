variable "name_prefix" {
  description = "Prefix used for application compute resources."
  type        = string
}

variable "ami_id" {
  description = "Approved Amazon Linux 2023 AMI ID for the target region."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for the application instance."
  type        = string
}

variable "instance_profile_name" {
  description = "IAM instance profile with SSM and least-privilege app-config S3 permissions."
  type        = string
}

variable "app_security_group_id" {
  description = "Existing application security group ID."
  type        = string
}

variable "private_subnet_id" {
  description = "The single private subnet in which the persistent application EC2 instance runs."
  type        = string
}

variable "root_volume_size" {
  description = "Disposable encrypted root volume size in GiB."
  type        = number
  default     = 20

  validation {
    condition     = var.root_volume_size >= 8 && floor(var.root_volume_size) == var.root_volume_size
    error_message = "root_volume_size must be a whole number of at least 8 GiB."
  }
}

variable "root_volume_type" {
  description = "EBS volume type for the disposable root volume."
  type        = string
  default     = "gp3"
}

variable "tags" {
  description = "Additional tags applied to the application EC2 instance and root volume."
  type        = map(string)
  default     = {}
}
