variable "name_prefix" {
  description = "Prefix used to name persistent application data volumes."
  type        = string
}

variable "availability_zones" {
  description = "Availability Zones that each receive one persistent application data volume."
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) >= 2 && length(distinct(var.availability_zones)) == length(var.availability_zones)
    error_message = "Provide at least two distinct Availability Zones."
  }
}

variable "volume_size" {
  description = "Persistent application data volume size in GiB."
  type        = number
  default     = 30

  validation {
    condition     = var.volume_size >= 1 && floor(var.volume_size) == var.volume_size
    error_message = "volume_size must be a positive whole number of GiB."
  }
}

variable "volume_type" {
  description = "EBS volume type for persistent application data."
  type        = string
  default     = "gp3"

  validation {
    condition     = contains(["gp3", "gp2", "io1", "io2", "st1", "sc1"], var.volume_type)
    error_message = "volume_type must be a supported EBS volume type."
  }
}

variable "kms_key_id" {
  description = "Optional customer-managed KMS key ARN or ID. When null, EBS uses the account's default EBS KMS key."
  type        = string
  default     = null
  nullable    = true
}

variable "tags" {
  description = "Additional tags applied to each persistent volume."
  type        = map(string)
  default     = {}
}
