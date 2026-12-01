output "vpc_id" {
  description = "ID of the persistent DevSync VPC."
  value       = module.networking.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs, ordered by Availability Zone."
  value       = module.networking.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs, ordered by Availability Zone."
  value       = module.networking.private_subnet_ids
}

output "availability_zones" {
  description = "Availability Zones used by the network."
  value       = module.networking.availability_zones
}

output "nat_gateway_id" {
  description = "Single NAT Gateway ID, when enabled."
  value       = module.networking.nat_gateway_id
}

output "alb_security_group_id" {
  description = "Security group ID for the public STAGING ALB."
  value       = module.security_groups.alb_security_group_id
}

output "app_security_group_id" {
  description = "Security group ID shared by both private application EC2 instances."
  value       = module.security_groups.app_security_group_id
}

output "database_security_group_id" {
  description = "Security group ID for private MongoDB and Redis EC2."
  value       = module.security_groups.database_security_group_id
}

output "rds_security_group_id" {
  description = "Security group ID for private PostgreSQL RDS."
  value       = module.security_groups.rds_security_group_id
}

output "app_instance_ids" {
  description = "IDs of the two persistent application EC2 instances, ordered by AZ."
  value       = [for instance in module.app : instance.instance_id]
}

output "app_private_ips" {
  description = "Private IPv4 addresses of the two application EC2 instances, ordered by AZ."
  value       = [for instance in module.app : instance.private_ip]
}

output "app_instance_availability_zones" {
  description = "Availability Zones containing the application EC2 instances."
  value       = [for instance in module.app : instance.availability_zone]
}

output "app_iam_role_arn" {
  description = "ARN of the least-privilege application EC2 IAM role."
  value       = module.iam.app_role_arn
}

output "app_instance_profile_name" {
  description = "Instance profile shared by both application EC2 instances."
  value       = module.iam.app_instance_profile_name
}

output "database_iam_role_arn" {
  description = "ARN of the database EC2 IAM role."
  value       = module.iam.database_role_arn
}

output "database_instance_profile_name" {
  description = "Instance profile for the future persistent database EC2 instance."
  value       = module.iam.database_instance_profile_name
}

output "config_updater_lambda_role_arn" {
  description = "ARN of the Lambda execution role for updating the single application configuration object."
  value       = module.iam.config_updater_lambda_role_arn
}

output "app_refresh_and_start_ssm_document_name" {
  description = "Name of the reusable SSM document that safely refreshes the application .env from S3 and starts the existing Compose services."
  value       = aws_ssm_document.app_refresh_and_start.name
}

output "app_refresh_and_start_ssm_document_arn" {
  description = "ARN of the reusable application refresh and startup SSM document."
  value       = aws_ssm_document.app_refresh_and_start.arn
}

output "app_stop_ssm_document_name" {
  description = "Name of the reusable SSM document that gracefully stops the existing application Compose services."
  value       = aws_ssm_document.app_stop.name
}

output "app_stop_ssm_document_arn" {
  description = "ARN of the reusable application shutdown SSM document."
  value       = aws_ssm_document.app_stop.arn
}
