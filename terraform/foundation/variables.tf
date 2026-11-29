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
  description = "Two Availability Zones used by the foundation network."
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
