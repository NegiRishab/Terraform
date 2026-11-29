variable "name_prefix" {
  description = "Prefix for RDS resources."
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnet IDs spanning at least two Availability Zones."
  type        = list(string)
}

variable "rds_security_group_id" {
  description = "Security group allowing PostgreSQL only from application EC2."
  type        = string
}

variable "engine_version" {
  description = "PostgreSQL engine version supported by RDS in the selected region."
  type        = string
  default     = null
  nullable    = true
}

variable "instance_class" {
  description = "RDS DB instance class."
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Initial allocated storage in GiB."
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Maximum autoscaled storage in GiB."
  type        = number
  default     = 100
}

variable "database_name" {
  description = "Initial PostgreSQL database name."
  type        = string
  default     = "devsync"
}

variable "master_username" {
  description = "RDS master username. Supply through an uncommitted tfvars file."
  type        = string
  sensitive   = true
}

variable "master_password" {
  description = "RDS master password. Supply through an uncommitted tfvars file."
  type        = string
  sensitive   = true
}
