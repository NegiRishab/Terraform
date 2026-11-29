# Terraform implementation

Terraform code will be added in small, verified layers.

## Layout

- `bootstrap/`: creates the private S3 backend bucket before the main backend is initialized.
- `modules/`: reusable networking, security, IAM, storage, database, compute and load-balancing modules.
- `foundation/`: provisions the VPC, security groups and two persistent application EC2 instances (one per AZ). Each app instance uses only its encrypted root EBS volume; no additional app data volume is attached.
- `environments/staging/`: composes persistent STAGING database/data-tier resources. The database EC2 will use an encrypted root EBS volume plus exactly one additional encrypted MongoDB data volume; Redis is disposable and has no separate data volume.
- `environments/staging-temporary/`: planned separate root for the temporary ALB and target registration.

Persistent foundation/application compute and database/data resources, plus temporary daily ALB resources, must use separate Terraform state boundaries. Never use a daily full destroy.

Both application EC2 instances are persistent: start both in the morning and stop both in the evening. There is no ASG or daily termination. Their encrypted root EBS volumes remain attached through stop/start. The temporary ALB target group registers both EC2 instances directly.

The application EC2 user data installs Docker Engine, the Docker Compose v2 CLI plugin, adds `ec2-user` to the `docker` group, and enables Docker and SSM Agent at boot.

See [the architecture](../docs/ARCHITECTURE.md), [decisions](../docs/DECISIONS.md) and [implementation plan](../docs/IMPLEMENTATION-PLAN.md) before implementing resources.

Do not apply Terraform until formatting, initialization, validation and a reviewed plan are complete.
