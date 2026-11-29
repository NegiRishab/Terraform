output "instance_id" {
  description = "ID of the persistent application EC2 instance."
  value       = aws_instance.app.id
}

output "private_ip" {
  description = "Private IPv4 address of the application EC2 instance."
  value       = aws_instance.app.private_ip
}

output "availability_zone" {
  description = "Availability Zone containing the application EC2 instance."
  value       = aws_instance.app.availability_zone
}
