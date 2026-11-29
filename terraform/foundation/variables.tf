variable "aws_region" {
  description = "AWS region for the persistent DevSync foundation."
  type        = string
  default     = "ap-southeast-2"
}

variable "name_prefix" {
  description = "Prefix used for persistent foundation resource names."
  type        = string
  default     = "devsync-staging"
}

variable "vpc_cidr" {
  description = "Non-overlapping CIDR block for the new DevSync VPC."
  type        = string
  default     = "10.20.0.0/16"
}

variable "availability_zones" {
  description = "Two Availability Zones used by the foundation network and application instances."
  type        = list(string)
  default     = ["ap-southeast-2a", "ap-southeast-2b"]

  validation {
    condition     = length(var.availability_zones) == 2 && length(distinct(var.availability_zones)) == 2
    error_message = "Exactly two distinct Availability Zones must be supplied."
  }
}

variable "public_subnet_cidrs" {
  description = "Public subnet CIDRs, ordered to match availability_zones."
  type        = list(string)
  default     = ["10.20.0.0/20", "10.20.16.0/20"]
}

variable "private_subnet_cidrs" {
  description = "Private subnet CIDRs, ordered to match availability_zones."
  type        = list(string)
  default     = ["10.20.128.0/20", "10.20.144.0/20"]
}

variable "enable_single_nat_gateway" {
  description = "Create one NAT Gateway for private-subnet outbound internet. Lower cost, but a single-AZ dependency."
  type        = bool
  default     = true
}

variable "app_ami_id" {
  description = "Approved Amazon Linux 2023 AMI ID for both application EC2 instances in ap-southeast-2."
  type        = string
}

variable "app_instance_type" {
  description = "EC2 instance type used by both application instances."
  type        = string
}

variable "app_instance_profile_name" {
  description = "Existing IAM instance profile with SSM and least-privilege application-config S3 permissions."
  type        = string
}

variable "app_data_volume_size" {
  description = "Size in GiB of each AZ-local persistent application EBS data volume."
  type        = number
  default     = 30

  validation {
    condition     = var.app_data_volume_size >= 1 && floor(var.app_data_volume_size) == var.app_data_volume_size
    error_message = "app_data_volume_size must be a positive whole number of GiB."
  }
}
