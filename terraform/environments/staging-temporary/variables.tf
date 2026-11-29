variable "aws_region" {
  description = "AWS region for the temporary STAGING ALB."
  type        = string
  default     = "ap-southeast-2"
}

variable "state_bucket_name" {
  description = "Existing private S3 bucket containing separated Terraform state prefixes."
  type        = string
  default     = "devsync-staging-tfstate-2026-a7f3c9d2"
}

variable "name_prefix" {
  description = "Name prefix for the temporary ALB resources."
  type        = string
  default     = "devsync-staging"
}

variable "health_check_path" {
  description = "HTTP path checked by the ALB."
  type        = string
  default     = "/"
}

variable "health_check_matcher" {
  description = "Accepted HTTP status codes for ALB health checks."
  type        = string
  default     = "200-399"
}
