# RDS PostgreSQL module

Creates a private, encrypted, Single-AZ PostgreSQL RDS instance in a subnet group spanning the private subnets.

- PostgreSQL ingress is controlled by the supplied RDS security group.
- Storage autoscaling and seven-day backups are enabled.
- Deletion protection and Terraform prevent_destroy protect the database.
- The master username/password are sensitive input variables. Keep their values in an uncommitted tfvars file; never commit credentials.
- RDS stop/start is handled later by lifecycle automation, not by Terraform daily destroy.
