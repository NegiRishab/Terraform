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
