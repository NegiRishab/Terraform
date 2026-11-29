output "alb_security_group_id" {
  description = "Security group ID for the public STAGING ALB."
  value       = aws_security_group.alb.id
}

output "app_security_group_id" {
  description = "Security group ID for private application EC2 instances."
  value       = aws_security_group.app.id
}

output "database_security_group_id" {
  description = "Security group ID for private MongoDB and Redis EC2."
  value       = aws_security_group.database.id
}

output "rds_security_group_id" {
  description = "Security group ID for private PostgreSQL RDS."
  value       = aws_security_group.rds.id
}
