# Application Load Balancer module

Creates the temporary STAGING internet-facing Application Load Balancer.

## Resources

- Internet-facing ALB in the supplied public subnets.
- HTTP target group for application EC2 instances (default port 8080).
- HTTP listener on port 80 forwarding to the application target group.

## Inputs

| Name | Description |
|---|---|
| `name_prefix` | Prefix for ALB and target group names |
| `vpc_id` | VPC containing the target group |
| `public_subnet_ids` | Public subnet IDs in at least two AZs |
| `alb_security_group_id` | Existing ALB security group |
| `target_port` | Application instance port; defaults to 8080 |
| `health_check_path` | HTTP health-check path; defaults to `/` |
| `health_check_matcher` | Accepted health-check status codes; defaults to `200-399` |

## Outputs

The module exports the ALB ARN, DNS name, hosted-zone ID, target group ARN/name, and HTTP listener ARN. The application ASG consumes `target_group_arn` when its attachment is implemented.

## State boundary

This module must be called from the temporary STAGING ALB root/state, not from the persistent foundation root. The ALB is created for the daily application session and removed during evening shutdown.

## Notes

- HTTPS is not configured yet. Add an ACM certificate and HTTPS listener when the domain/certificate decision is made.
- The default health-check path is `/`; verify the actual frontend response after deployment before treating target health as application-level readiness.
- Deletion protection is disabled because this ALB is intentionally temporary.
