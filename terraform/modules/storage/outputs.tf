output "volume_id" {
  description = "ID of the persistent EBS data volume."
  value       = aws_ebs_volume.data.id
}

output "volume_arn" {
  description = "ARN of the persistent EBS data volume."
  value       = aws_ebs_volume.data.arn
}

output "availability_zone" {
  description = "Availability Zone containing the persistent EBS data volume."
  value       = aws_ebs_volume.data.availability_zone
}
