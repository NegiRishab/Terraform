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


variable "start_schedule_expression" {
  description = "EventBridge schedule for the DevSync start workflow. Use rate(5 minutes) while testing."
  type        = string
  default     = "rate(5 minutes)"
}

variable "stop_schedule_expression" {
  description = "EventBridge schedule for the DevSync stop workflow. Use rate(5 minutes) while testing."
  type        = string
  default     = "rate(5 minutes)"
}

variable "enable_start_schedule" {
  description = "Enable automatic start workflow triggering. Keep false during initial testing."
  type        = bool
  default     = false
}

variable "enable_stop_schedule" {
  description = "Enable automatic stop workflow triggering. Keep false during initial testing."
  type        = bool
  default     = false
}

variable "infrastructure_start_wait_seconds" {
  description = "Initial wait after requesting EC2 and RDS startup before ALB provisioning."
  type        = number
  default     = 300
}

variable "application_start_wait_seconds" {
  description = "Wait after sending the SSM startup command before the start workflow completes."
  type        = number
  default     = 120
}
