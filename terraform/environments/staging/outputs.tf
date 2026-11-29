output "database_ec2_instance_id" {
  description = "Persistent database EC2 instance ID."
  value       = module.database_compute.instance_id
}

output "database_ec2_private_ip" {
  description = "Private IPv4 address used by application containers for MongoDB and Redis."
  value       = module.database_compute.private_ip
}

output "database_ec2_availability_zone" {
  description = "Availability Zone of the database EC2 instance and MongoDB EBS volume."
  value       = module.database_compute.availability_zone
}

output "mongodb_data_volume_id" {
  description = "Persistent encrypted EBS volume ID dedicated to MongoDB."
  value       = module.mongodb_storage.volume_id
}

output "rds_instance_id" {
  description = "Persistent PostgreSQL RDS instance identifier."
  value       = module.postgres.db_instance_id
}

output "rds_endpoint" {
  description = "Private PostgreSQL endpoint hostname and port."
  value       = module.postgres.endpoint
}

output "rds_database_name" {
  description = "Initial PostgreSQL database name."
  value       = module.postgres.database_name
}
