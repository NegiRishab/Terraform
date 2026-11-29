output "vpc_id" {
  description = "VPC ID."
  value       = aws_vpc.this.id
}

output "public_subnet_ids" {
  description = "Public subnet IDs ordered by Availability Zone."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "Private subnet IDs ordered by Availability Zone."
  value       = aws_subnet.private[*].id
}

output "availability_zones" {
  description = "Availability Zones used by this network."
  value       = var.availability_zones
}

output "nat_gateway_id" {
  description = "NAT Gateway ID, or null when disabled."
  value       = try(aws_nat_gateway.this[0].id, null)
}
