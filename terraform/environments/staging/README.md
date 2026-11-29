# STAGING persistent data tier

This Terraform root owns the persistent database resources in `ap-southeast-2`:

- One private database EC2 instance for MongoDB 7 and Redis 7.
- The database EC2 encrypted root EBS volume.
- Exactly one additional encrypted EBS data volume for MongoDB, attached in the same AZ and intended to be mounted at `/data/mongodb`.
- One private Single-AZ RDS PostgreSQL instance with encrypted, autoscaling storage and backups.

The VPC, subnets, security groups, IAM roles/profiles and two persistent application EC2 instances are read from the foundation remote state. The temporary ALB is managed in a separate root and state.

Backend key: `staging/data/terraform.tfstate` in the existing private state bucket.

## Before planning

1. Confirm the foundation root has been applied and its remote state is accessible.
2. Copy `data.auto.tfvars.example` to an uncommitted local `terraform.tfvars`.
3. Replace the AMI placeholder with a real Amazon Linux 2023 AMI ID for `ap-southeast-2`.
4. Set a strong RDS master username and password locally. Never commit real credentials.
5. Keep the Terraform state bucket private, encrypted and versioned. Terraform state contains the RDS password even though the variable/output handling is marked sensitive.

Example AMI lookup:

```bash
aws ssm get-parameter \
  --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
  --query 'Parameter.Value' \
  --output text \
  --region ap-southeast-2
```

## Plan and review

Run these commands from this directory. Do not apply until the complete plan has been reviewed.

```bash
terraform fmt -check -recursive
terraform init
terraform validate
terraform plan
```

Review the plan for exactly:
- One `aws_instance` database EC2 in a private subnet.
- One encrypted root EBS volume managed as the EC2 root device.
- One additional encrypted EBS volume and one attachment for MongoDB only.
- One RDS subnet group and one private Single-AZ PostgreSQL instance.
- No public IP, no public database ingress, and no unexpected changes to foundation resources.
- No replacement or destruction of persistent resources.

## After an approved apply

Capture the outputs:

```bash
terraform output -raw database_ec2_instance_id
terraform output -raw database_ec2_private_ip
terraform output -raw mongodb_data_volume_id
terraform output -raw rds_endpoint
```

Then use Systems Manager Session Manager / Run Command to perform the database host setup:

1. Wait for the database EC2 instance to become SSM-managed and online.
2. Run `deployment/database/mount-mongodb-data.sh <mongodb-volume-id>` on the database EC2. It formats only a blank volume, records the filesystem UUID in `/etc/fstab`, mounts it at `/data/mongodb`, and sets the directory ownership required by the MongoDB container.
3. Create `/opt/devsync/database/.env` on the instance using the real database private IP and strong MongoDB/Redis passwords. Set owner to `root:root` and mode to `0600`. Do not commit or print this file's contents.
4. Run `deployment/database/deploy.sh` on the instance. It refuses to start unless the environment file exists and the MongoDB EBS filesystem is mounted.
5. Verify MongoDB and Redis health, then test application-to-MongoDB/Redis and application-to-RDS connectivity from the private application tier.

The database EC2 IAM instance profile grants SSM management. No public SSH or public IP is required.

## Persistence and lifecycle

- MongoDB data lives only on the dedicated encrypted EBS data volume mounted at `/data/mongodb`.
- Redis is disposable and has no persistence volume.
- Stop/start the same database EC2 instance; do not terminate it.
- RDS is private and Single-AZ. AWS automatically restarts an RDS instance after seven consecutive days stopped; lifecycle automation must account for that.
- Do not run daily Terraform destroy against this root.
