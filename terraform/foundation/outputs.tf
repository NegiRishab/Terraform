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
  description = "Security group ID for private application EC2 instances."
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
