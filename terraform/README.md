# Terraform implementation

Terraform is organized into reusable modules and three independent STAGING state roots.

## Layout

- `bootstrap/`: creates the private S3 backend bucket before remote state is initialized.
- `modules/`: reusable networking, security-group, IAM, compute, database-compute, storage, RDS and ALB modules.
- `foundation/`: owns the VPC, public/private subnets, IGW/NAT/routes, security groups, IAM roles/profiles and two persistent application EC2 instances.
- `environments/staging/`: owns the persistent database EC2, exactly one additional MongoDB EBS data volume, and private RDS PostgreSQL.
- `environments/staging-temporary/`: owns the temporary ALB, target group, attachments and HTTP listener.

## S3 backend and state boundaries

All three roots use the same private S3 bucket, with distinct state keys and native S3 lock files:

- Foundation: `foundation/terraform.tfstate`
- Persistent data tier: `staging/data/terraform.tfstate`
- Temporary ALB: `staging/temporary-alb/terraform.tfstate`

The application environment file is stored separately under `app-config/`; runtime metadata belongs under `runtime/`. The app EC2 role can read only the application-config prefix, not Terraform state.

## Lifecycle rules

Both application EC2 instances are persistent: start both in the morning and stop both in the evening. There is no ASG or daily termination. Their encrypted root EBS volumes remain attached through stop/start.

The database EC2 and MongoDB data volume are persistent. Redis is disposable and has no separate data volume. RDS PostgreSQL is persistent and is stopped/started by future automation.

The ALB is isolated in its own Terraform state so it can be recreated without destroying the VPC, EC2 instances, EBS data or RDS. Never use a daily full destroy.

## Application deployment

The app EC2 user data installs Docker Engine, the Docker Compose CLI plugin and AWS CLI, and enables SSM Agent. The application deployment script fetches the protected env object from S3, obtains the RDS CA bundle, runs the migration container and starts the exact existing Compose images.

The database EC2 user data installs Docker and Compose. The database deployment scripts initialize/mount the MongoDB EBS filesystem at `/data/mongodb` and start MongoDB 7 and Redis 7. Initialize a new blank EBS volume only once.

See [the architecture](../docs/ARCHITECTURE.md), [decisions](../docs/DECISIONS.md), [implementation plan](../docs/IMPLEMENTATION-PLAN.md) and [project status](../docs/PROJECT-STATUS.md).

The Terraform code has not yet been validated or applied. Do not apply until formatting, initialization, validation and all three reviewed plans are complete.
