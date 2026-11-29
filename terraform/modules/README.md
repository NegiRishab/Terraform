# Reusable Terraform modules

Implemented modules:

- `networking/`: VPC, public/private subnets, internet gateway, NAT gateway and route tables.
- `security-groups/`: ALB, application, MongoDB/Redis database and RDS security groups.
- `alb/`: temporary internet-facing ALB, HTTP target group and listener.
- `compute/`: application EC2 Launch Template and private Auto Scaling Group base.
- `storage/`: encrypted persistent application EBS data volumes, one per configured Availability Zone.

Planned modules:

- `iam/`: EC2, Lambda and CodeBuild roles/policies.
- S3 configuration resources and policies.
- `database/`: RDS PostgreSQL and persistent database EC2 resources.
- `compute/` lifecycle extension: per-AZ persistent EBS attachment and lifecycle-hook automation.

The storage module creates volumes only; it does not attach them. Its outputs map each Availability Zone to its volume ID. Lambda lifecycle automation will later use that mapping to attach only the volume in the instance's own AZ, and detach it safely before termination.

The ALB module is consumed by a separate temporary STAGING Terraform root/state. The application ASG remains independent of the temporary ALB state; a temporary Auto Scaling attachment will connect them during the daily application session.

The compute module is a base only. Do not scale the ASG above zero until persistent EBS attach/detach, IAM, SSM deployment and lifecycle failure handling are implemented and tested.

Each module should define clear inputs and outputs, document lifecycle ownership, and be validated before it is composed into an environment root.
