output "db_instance_id" {
  description = "RDS DB instance identifier."
  value       = aws_db_instance.postgres.identifier
}

output "endpoint" {
  description = "RDS PostgreSQL endpoint hostname and port."
  value       = aws_db_instance.postgres.endpoint
}

output "address" {
  description = "RDS PostgreSQL endpoint hostname."
  value       = aws_db_instance.postgres.address
}

output "port" {
  description = "RDS PostgreSQL port."
  value       = aws_db_instance.postgres.port
}

output "database_name" {
  description = "Initial PostgreSQL database name."
  value       = aws_db_instance.postgres.db_name
}
