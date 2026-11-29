variable "name_prefix" {
  description = "Prefix used for IAM role and instance profile names."
  type        = string
}

variable "app_config_bucket_name" {
  description = "Private S3 bucket containing Terraform state and the separately prefixed application configuration."
  type        = string
}

variable "app_config_prefix" {
  description = "S3 key prefix the application EC2 role may read. This must not include Terraform state objects."
  type        = string
  default     = "app-config"

  validation {
    condition     = length(trim(var.app_config_prefix, "/")) > 0
    error_message = "app_config_prefix must identify a non-empty S3 key prefix."
  }
}

variable "tags" {
  description = "Additional tags applied to IAM roles and instance profiles."
  type        = map(string)
  default     = {}
}
