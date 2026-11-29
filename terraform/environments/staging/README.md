# STAGING persistent data tier

This Terraform root owns the persistent database resources in `ap-southeast-2`:

- One private database EC2 instance for MongoDB 7 and Redis 7.
- The database EC2 encrypted root EBS volume.
- Exactly one additional encrypted EBS data volume for MongoDB, attached in the same AZ and intended to be mounted at `/data/mongodb`.
- One private Single-AZ RDS PostgreSQL instance with encrypted, autoscaling storage and backups.

The VPC, subnets, security groups, IAM roles/profiles and two persistent application EC2 instances are read from the foundation remote state. The temporary ALB is managed in a separate root and state.

Backend key: `staging/data/terraform.tfstate` in the existing private state bucket.

Before planning, create an uncommitted `terraform.tfvars` with `database_ami_id`, `postgres_master_username` and `postgres_master_password`. Never commit credentials. Terraform state contains the RDS password, so the backend bucket must remain private, encrypted and versioned.

After provisioning, initialize the new MongoDB EBS filesystem and mount it at `/data/mongodb` through SSM before starting the database Compose stack. Do not run daily Terraform destroy against this root.
