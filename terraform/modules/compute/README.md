# Application compute module

Creates the reusable EC2 Launch Template and application Auto Scaling Group for STAGING.

## Resources

- Launch Template using an explicitly supplied Amazon Linux 2023 AMI.
- Encrypted, disposable root EBS volume (delete_on_termination = true).
- IMDSv2 required; metadata hop limit set to 1.
- Detailed EC2 monitoring enabled.
- Private-only Auto Scaling Group across the supplied private subnets.
- ASG capacity is supplied by the environment root and later controlled by lifecycle automation.

## Inputs

The module requires the approved AMI ID, instance type, IAM instance profile, application security group, private subnets, and min/max/desired capacity. Root volume settings and extra instance tags are configurable.

The instance profile must be created separately and grant Systems Manager access plus least-privilege read access to the private S3 application configuration object. Do not put credentials in user data.

## Bootstrap behavior

The launch template user data installs and starts Docker, enables the preinstalled SSM Agent, and creates /opt/devsync. It does not fetch secrets, application configuration, or Docker images. SSM deployment automation will deliver the protected environment file and deployment files after the correct persistent data volume has been attached and mounted.

## Important lifecycle boundary

This module deliberately does not create persistent application EBS data volumes or lifecycle hooks yet. The architecture requires one preserved data volume per Availability Zone and safe Lambda-driven attach/detach before the instance is allowed to enter service or terminate. That integration must be implemented and tested before the ASG is scaled above zero in a real deployment.

The ASG is intentionally not coupled to the ALB target group. The ALB is temporary and managed by a separate Terraform state. A temporary aws_autoscaling_attachment will connect the target group to this ASG during the daily session and must be removed before the ALB is destroyed.

## Safety

- No public IP is assigned.
- No SSH key or inbound SSH rule is configured.
- Root EBS is encrypted and disposable.
- Do not scale the ASG above zero until persistent EBS lifecycle automation, IAM, SSM deployment and ALB attachment workflows are ready.
