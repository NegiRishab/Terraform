# STAGING temporary ALB

This root creates only the internet-facing Application Load Balancer, its target group, target attachments and HTTP listener. It reads the VPC, public subnets, ALB security group and the two persistent application EC2 instance IDs from the foundation remote state.

Backend key: `staging/temporary-alb/terraform.tfstate` in the same private S3 bucket.

The target group forwards to port 8080 on both persistent application EC2 instances. The ALB is isolated from the persistent foundation and data-tier Terraform states so it can be recreated without destroying EC2, VPC, EBS or RDS resources.

The current listener is HTTP on port 80. HTTPS requires a domain name and ACM certificate and is not configured in this root.
