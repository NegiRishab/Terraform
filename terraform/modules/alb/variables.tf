variable "name_prefix" {
  description = "Prefix used for ALB and target group names."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID where the ALB target group is created."
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs across the configured Availability Zones."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_ids) >= 2
    error_message = "The internet-facing ALB requires public subnets in at least two Availability Zones."
  }
}

variable "alb_security_group_id" {
  description = "Security group ID attached to the internet-facing ALB."
  type        = string
}

variable "target_port" {
  description = "Application instance port registered in the target group."
  type        = number
  default     = 8080
}

variable "health_check_path" {
  description = "HTTP path used by the ALB target group health check."
  type        = string
  default     = "/"
}

variable "health_check_matcher" {
  description = "Accepted HTTP response codes for target health checks."
  type        = string
  default     = "200-399"
}


variable "target_instance_ids" {
  description = "The two persistent application EC2 instance IDs, one per Availability Zone."
  type        = list(string)

  validation {
    condition     = length(var.target_instance_ids) == 2 && length(distinct(var.target_instance_ids)) == 2
    error_message = "Exactly two distinct application EC2 instance IDs must be supplied."
  }
}
