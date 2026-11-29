# Reusable Terraform modules

Planned modules:

- `networking/`: VPC, subnets, gateways and route tables.
- `security/`: security groups and network rules.
- `iam/`: EC2, Lambda and CodeBuild roles/policies.
- `storage/`: EBS data volume and S3 configuration resources.
- `database/`: RDS PostgreSQL and database EC2 resources.
- `compute/`: application compute (blocked on lifecycle decision).
- `load-balancing/`: ALB, target group and listeners.

Each module will be implemented only when its inputs, outputs, lifecycle and verification steps are understood.
