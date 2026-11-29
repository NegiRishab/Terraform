# Reusable Terraform modules

Implemented module code:

- `networking/`: VPC, two-AZ public/private subnets, internet gateway, NAT gateway and route tables.
- `security-groups/`: ALB, application, MongoDB/Redis database and RDS security groups.
- `iam/`: separate app and database EC2 roles/profiles; app role has SSM and scoped `s3:GetObject` on the application-config prefix.
- `compute/`: persistent private application EC2 instance with encrypted root EBS, IMDSv2 and Docker/Compose bootstrap.
- `database-compute/`: persistent private database EC2 instance with encrypted root EBS, IMDSv2 and Docker/Compose bootstrap.
- `storage/`: encrypted persistent EBS data volume and attachment, used only for MongoDB data.
- `rds-postgres/`: private encrypted Single-AZ PostgreSQL RDS instance and subnet group.
- `alb/`: temporary internet-facing ALB, target group, target attachments and HTTP listener.

The foundation root owns networking, security groups, IAM and two persistent app EC2 instances. The `environments/staging/` root owns the database EC2, one MongoDB data EBS volume and RDS. The `environments/staging-temporary/` root owns only the ALB resources.

These modules and roots are code, not proof of deployed AWS resources. Run formatting, initialization, validation and reviewed plans before any apply. Keep persistent and temporary resources in separate state keys; never run a daily full destroy.
