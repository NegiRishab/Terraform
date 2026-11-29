output "alb_arn" {
  description = "ARN of the internet-facing Application Load Balancer."
  value       = aws_lb.this.arn
}

output "alb_dns_name" {
  description = "AWS-generated DNS name of the Application Load Balancer."
  value       = aws_lb.this.dns_name
}

output "alb_zone_id" {
  description = "Route 53 hosted zone ID associated with the ALB."
  value       = aws_lb.this.zone_id
}

output "target_group_arn" {
  description = "Target group ARN for registering both persistent application EC2 instances."
  value       = aws_lb_target_group.app.arn
}

output "target_group_name" {
  description = "Name of the application target group."
  value       = aws_lb_target_group.app.name
}

output "http_listener_arn" {
  description = "ARN of the HTTP listener."
  value       = aws_lb_listener.http.arn
}
