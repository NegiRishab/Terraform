output "alb_dns_name" {
  description = "Public DNS name of the temporary Application Load Balancer."
  value       = module.alb.alb_dns_name
}

output "alb_arn" {
  description = "ARN of the temporary Application Load Balancer."
  value       = module.alb.alb_arn
}

output "target_group_arn" {
  description = "Target group ARN registering both persistent app EC2 instances on port 8080."
  value       = module.alb.target_group_arn
}

output "http_listener_arn" {
  description = "HTTP listener ARN."
  value       = module.alb.http_listener_arn
}
