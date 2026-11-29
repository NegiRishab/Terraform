variable "name_prefix" {
  description = "Prefix for network resource names."
  type        = string
}

variable "vpc_cidr" {
  description = "VPC IPv4 CIDR block."
  type        = string
}

variable "availability_zones" {
  description = "Two Availability Zones for public and private subnets."
  type        = list(string)
}

variable "public_subnet_cidrs" {
  description = "Public subnet CIDRs matching availability_zones order."
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "Private subnet CIDRs matching availability_zones order."
  type        = list(string)
}

variable "enable_single_nat_gateway" {
  description = "Whether to create one NAT Gateway in the first public subnet."
  type        = bool
  default     = true
}
