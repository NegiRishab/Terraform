variable "aws_region" {
  description = "AWS region for the STAGING data tier."
  type        = string
  default     = "ap-southeast-2"
}

variable "state_bucket_name" {
  description = "Existing private S3 bucket shared by Terraform state and separated application-config/runtime prefixes."
  type        = string
  default     = "devsync-staging-tfstate-2026-a7f3c9d2"
}

variable "name_prefix" {
  description = "Name prefix for STAGING data resources."
  type        = string
  default     = "devsync-staging"
}

variable "database_ami_id" {
  description = "Approved Amazon Linux 2023 AMI ID for the persistent database EC2."
  type        = string

  validation {
    condition     = can(regex("^ami-[0-9a-f]{8,17}$", var.database_ami_id))
    error_message = "database_ami_id must be a real EC2 AMI ID such as ami-0123456789abcdef0; do not use a placeholder."
  }
}

variable "database_instance_type" {
  description = "EC2 instance type for MongoDB and Redis."
  type        = string
  default     = "t3.small"
}

variable "mongodb_data_volume_size" {
  description = "Size in GiB of the one persistent MongoDB data EBS volume."
  type        = number
  default     = 30

  validation {
    condition     = var.mongodb_data_volume_size >= 1 && floor(var.mongodb_data_volume_size) == var.mongodb_data_volume_size
    error_message = "mongodb_data_volume_size must be a positive whole number of GiB."
  }
}

variable "database_root_volume_size" {
  description = "Database EC2 encrypted root volume size in GiB."
  type        = number
  default     = 20

  validation {
    condition     = var.database_root_volume_size >= 8 && floor(var.database_root_volume_size) == var.database_root_volume_size
    error_message = "database_root_volume_size must be a whole number of at least 8 GiB."
  }
}

variable "postgres_engine_version" {
  description = "Optional exact PostgreSQL engine version; null selects the current RDS default."
  type        = string
  default     = null
  nullable    = true
}

variable "postgres_instance_class" {
  description = "RDS PostgreSQL instance class."
  type        = string
  default     = "db.t3.micro"
}

variable "postgres_allocated_storage" {
  description = "Initial RDS storage in GiB."
  type        = number
  default     = 20
}

variable "postgres_max_allocated_storage" {
  description = "RDS storage autoscaling maximum in GiB."
  type        = number
  default     = 100
}

variable "postgres_database_name" {
  description = "Initial PostgreSQL database name."
  type        = string
  default     = "devsync"
}

variable "postgres_master_username" {
  description = "RDS master username. Supply through an uncommitted tfvars file."
  type        = string
  sensitive   = true
}

variable "postgres_master_password" {
  description = "RDS master password. Supply through an uncommitted tfvars file."
  type        = string
  sensitive   = true
}
