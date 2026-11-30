# STAGING temporary ALB

This Terraform root owns only the temporary internet-facing Application Load Balancer, its target group, target attachments and HTTP listener. It reads the VPC, public subnets, ALB security group and the two persistent application EC2 instance IDs from the foundation remote state.

## Deployment status

The user has confirmed that this root has been applied and its ALB resources are present in AWS.

- ALB spans the two public subnets.
- Target group forwards to port 8080 on the two existing persistent application EC2 instances.
- Both existing instance IDs are registered as targets.
- HTTP listener is configured on port 80.
- Application target health and end-to-end application behavior still need to be verified after the application services are deployed.

## State isolation

Backend key: `staging/temporary-alb/terraform.tfstate` in the same private S3 bucket.

This root is isolated from the persistent foundation and data-tier Terraform states. It can be recreated later without destroying EC2, VPC, EBS or RDS resources. Only use this root/state for temporary ALB lifecycle operations.

## Current next step

Proceed with manual application deployment. Once the application is running on both app EC2 instances, verify both target health states and test the ALB DNS endpoint. Do not begin ALB lifecycle automation until the manual deployment and end-to-end tests pass.

The current listener is HTTP on port 80. HTTPS requires a domain name and ACM certificate and is not configured in this root.
