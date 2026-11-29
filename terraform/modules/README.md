# Reusable Terraform modules

Implemented modules:

- `networking/`: VPC, public/private subnets, internet gateway, NAT gateway and route tables.
- `security-groups/`: ALB, application, MongoDB/Redis database and RDS security groups.
- `alb/`: temporary internet-facing ALB, HTTP target group and listener.
- `compute/`: one persistent private application EC2 instance; daily lifecycle is stop/start, not termination.
- `storage/`: one encrypted persistent application EBS data volume in the instance's Availability Zone.

Planned modules:

- `iam/`: EC2, Lambda and CodeBuild roles/policies.
- S3 configuration resources and policies.
- `database/`: RDS PostgreSQL and persistent database EC2 resources.
- Lifecycle automation for application, database EC2 and RDS start/stop.

The storage module creates the application data volume only; the environment root owns the EBS attachment to the persistent application EC2 instance. The volume stays attached during normal stop/start operations.

The ALB module is consumed by a separate temporary STAGING Terraform root/state. Its target group will register the existing application EC2 instance using an `aws_lb_target_group_attachment`. The target is expected to become unhealthy while the instance is stopped and healthy after startup and application readiness checks pass.

The compute module creates the EC2 instance only. It does not create the ALB, attach the persistent data volume, or deploy application configuration/images. Each module should define clear inputs and outputs, document lifecycle ownership, and be validated before it is composed into an environment root.
