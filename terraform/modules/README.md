# Reusable Terraform modules

Implemented modules:

- `networking/`: VPC, public/private subnets, internet gateway, NAT gateway and route tables.
- `security-groups/`: ALB, application, MongoDB/Redis database and RDS security groups.
- `alb/`: temporary internet-facing ALB, HTTP target group and listener.

Planned modules:

- `iam/`: EC2, Lambda and CodeBuild roles/policies.
- `storage/`: persistent EBS data volumes and S3 configuration resources.
- `database/`: RDS PostgreSQL and persistent database EC2 resources.
- `compute/`: application launch template, Auto Scaling Group and lifecycle integration.

The ALB module is consumed by a separate temporary STAGING Terraform root/state. Do not add it to the persistent foundation root.

Each module should define clear inputs and outputs, document lifecycle ownership, and be validated before it is composed into an environment root.
