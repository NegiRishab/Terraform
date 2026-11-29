output "instance_id" {
  description = "ID of the persistent database EC2 instance."
  value       = aws_instance.database.id
}

output "private_ip" {
  description = "Stable private IPv4 address of the database EC2 instance."
  value       = aws_instance.database.private_ip
}

output "availability_zone" {
  description = "Availability Zone containing the database EC2 instance."
  value       = aws_instance.database.availability_zone
}

output "subnet_id" {
  description = "Private subnet containing the database EC2 instance."
  value       = aws_instance.database.subnet_id
}
