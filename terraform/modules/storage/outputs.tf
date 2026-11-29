output "volume_ids_by_az" {
  description = "Persistent application EBS volume IDs keyed by Availability Zone."
  value       = { for az, volume in aws_ebs_volume.app_data : az => volume.id }
}

output "volume_arns_by_az" {
  description = "Persistent application EBS volume ARNs keyed by Availability Zone."
  value       = { for az, volume in aws_ebs_volume.app_data : az => volume.arn }
}

output "availability_zones" {
  description = "Availability Zones with a persistent application data volume."
  value       = sort(keys(aws_ebs_volume.app_data))
}
