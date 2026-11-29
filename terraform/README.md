# Terraform implementation

Terraform code will be added in small, verified layers.

## Layout

- `bootstrap/`: creates the private S3 backend bucket before the main backend is initialized.
- `modules/`: reusable networking, security, IAM, storage, database, compute and load-balancing modules.
- `foundation/`: provisions the VPC, security groups, two persistent application EC2 instances (one per AZ), and one attached AZ-local EBS data volume per instance.
- `environments/staging/`: composes persistent STAGING database/data-tier resources.
- `environments/staging-temporary/`: planned separate root for the temporary ALB and target registration.

Persistent foundation/application compute and database/data resources, plus temporary daily ALB resources, must use separate Terraform state boundaries. Never use a daily full destroy.

Both application EC2 instances are persistent: start both in the morning and stop both in the evening. There is no ASG or daily termination. Each instance keeps its own EBS data volume attached through stop/start. The temporary ALB target group registers both EC2 instances directly.

See [the architecture](../docs/ARCHITECTURE.md), [decisions](../docs/DECISIONS.md) and [implementation plan](../docs/IMPLEMENTATION-PLAN.md) before implementing resources.

Do not apply Terraform until formatting, initialization, validation and a reviewed plan are complete.
