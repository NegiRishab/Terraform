# STAGING persistent data tier

This Terraform root owns the persistent database resources in `ap-southeast-2`:

- One private database EC2 instance for MongoDB 7 and Redis 7.
- The database EC2 encrypted root EBS volume.
- Exactly one additional encrypted EBS data volume for MongoDB, attached in the same AZ and intended to be mounted at `/data/mongodb`.
- One private Single-AZ RDS PostgreSQL instance with encrypted, autoscaling storage and backups.

The VPC, subnets, security groups, IAM roles/profiles and two persistent application EC2 instances are owned by the foundation root and read here through remote state. The temporary ALB is managed in a separate root and state.

## Deployment status

The user has confirmed that this persistent data-tier root has been applied and its AWS resources are present.

Provisioning does not by itself confirm that the MongoDB filesystem is mounted, database containers are running, or application-to-database connectivity works. Those are runtime checks in the current manual application deployment phase.

## State and safety

Backend key: `staging/data/terraform.tfstate` in the existing private state bucket.

Do not run daily Terraform destroy against this root. Keep the database EC2 instance and MongoDB EBS data volume persistent; use stop/start for lifecycle operations. RDS is private and Single-AZ. AWS automatically restarts an RDS instance after seven consecutive days stopped.

## Runtime setup and verification

Use Systems Manager Session Manager / Run Command; no public SSH or public IP is required.

1. Wait for the database EC2 instance to be SSM-managed and online.
2. Run `deployment/database/mount-mongodb-data.sh <mongodb-volume-id>` on the database EC2. It formats only a blank volume, records the filesystem UUID in `/etc/fstab`, mounts it at `/data/mongodb`, and sets the directory ownership required by the MongoDB container. Confirm the expected EBS volume is mounted before starting MongoDB.
3. Create `/opt/devsync/database/.env` on the instance using the real database private IP and strong MongoDB/Redis passwords. Set owner to `root:root` and mode to `0600`. Do not commit or print this file's contents.
4. Run `deployment/database/deploy.sh` on the instance. It refuses to start unless the environment file exists and the MongoDB EBS filesystem is mounted.
5. Verify MongoDB and Redis container health and authentication.
6. Test app-to-MongoDB/Redis and app-to-RDS connectivity from the private application tier.

The database EC2 IAM instance profile grants SSM management. Keep database ports private and limited to the application security group.
