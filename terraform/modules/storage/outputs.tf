output "volume_id" {
  description = "ID of the persistent application EBS data volume."
  value       = aws_ebs_volume.app_data.id
}

output "volume_arn" {
  description = "ARN of the persistent application EBS data volume."
  value       = aws_ebs_volume.app_data.arn
}

output "availability_zone" {
  description = "Availability Zone containing the persistent application EBS data volume."
  value       = aws_ebs_volume.app_data.availability_zone
}
