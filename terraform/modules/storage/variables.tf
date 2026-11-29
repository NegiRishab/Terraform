variable "name_prefix" {
  description = "Prefix used to name the persistent application data volume."
  type        = string
}

variable "availability_zone" {
  description = "Availability Zone of the application EC2 instance and its EBS data volume."
  type        = string
}

variable "instance_id" {
  description = "ID of the application EC2 instance that receives this AZ-local EBS volume."
  type        = string
}

variable "device_name" {
  description = "EC2 block-device mapping name for the persistent EBS data volume."
  type        = string
  default     = "/dev/sdf"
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
  description = "Additional tags applied to the persistent volume."
  type        = map(string)
  default     = {}
}
