variable "aws_region" {
  description = "AWS region containing the DevSync STAGING resources."
  type        = string
  default     = "ap-southeast-2"
}

variable "state_bucket_name" {
  description = "Existing private S3 bucket holding the independent Terraform state roots and app configuration object."
  type        = string
  default     = "devsync-staging-tfstate-2026-a7f3c9d2"
}

variable "app_config_bucket_name" {
  description = "Bucket containing the single runtime .env object."
  type        = string
  default     = "devsync-staging-tfstate-2026-a7f3c9d2"
}

variable "app_config_object_key" {
  description = "Exact S3 key of the application .env object."
  type        = string
  default     = "app-config/.env"
}

variable "name_prefix" {
  description = "Prefix for automation resources."
  type        = string
  default     = "devsync-staging"
}

variable "log_retention_days" {
  description = "CloudWatch Logs retention for the lifecycle Lambda."
  type        = number
  default     = 30
}
