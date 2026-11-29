# Terraform implementation

Terraform code will be added in small, verified layers.

## Layout

- `bootstrap/`: creates the private S3 backend bucket before the main backend is initialized.
- `modules/`: reusable networking, security, IAM, storage, database, compute and load-balancing modules.
- `environments/staging/`: composes the modules for the STAGING environment.

Persistent foundation/data resources and temporary daily resources must use separate Terraform state boundaries. Never use a daily full destroy.

See [the architecture](../docs/ARCHITECTURE.md), [decisions](../docs/DECISIONS.md) and [implementation plan](../docs/IMPLEMENTATION-PLAN.md) before implementing resources.

Do not implement application compute until the stop/start versus Auto Scaling Group conflict in the decisions document is resolved.
