variable "name_prefix" {
  description = "Prefix used for application compute resources."
  type        = string
}

variable "ami_id" {
  description = "Approved Amazon Linux 2023 AMI ID for the target region."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for application instances."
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

variable "private_subnet_ids" {
  description = "Private subnet IDs across the application Availability Zones."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "The application ASG must span at least two private subnets."
  }
}

variable "min_size" {
  description = "Minimum number of application instances. Use zero for the overnight stopped state."
  type        = number

  validation {
    condition     = var.min_size >= 0 && floor(var.min_size) == var.min_size
    error_message = "min_size must be a non-negative whole number."
  }
}

variable "max_size" {
  description = "Maximum number of application instances."
  type        = number

  validation {
    condition     = var.max_size >= 1 && floor(var.max_size) == var.max_size && var.max_size >= var.min_size
    error_message = "max_size must be a positive whole number and greater than or equal to min_size."
  }
}

variable "desired_capacity" {
  description = "Initial desired number of application instances. Lifecycle automation will manage daily capacity."
  type        = number

  validation {
    condition     = var.desired_capacity >= 0 && floor(var.desired_capacity) == var.desired_capacity && var.desired_capacity >= var.min_size && var.desired_capacity <= var.max_size
    error_message = "desired_capacity must be a whole number between min_size and max_size."
  }
}

variable "root_device_name" {
  description = "Root block device name for the selected AMI."
  type        = string
  default     = "/dev/xvda"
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
  description = "Additional tags propagated to launched application instances."
  type        = map(string)
  default     = {}
}
