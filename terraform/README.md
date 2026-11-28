# Terraform project structure

This directory will contain the Terraform configurations for the DevSync AWS project.

Planned layout (we will add each part when we learn and implement it):

```text
terraform/
  bootstrap/              # Creates the S3 backend bucket first
  modules/
    networking/           # VPC, subnets, gateways, routes, security groups
    compute/               # EC2 and related resources (after lifecycle decision)
    database/              # RDS PostgreSQL
    load-balancing/        # ALB, target group, listeners
  environments/
    staging/               # Staging composition and environment values
```

Important:
- The S3 backend bucket must be created before the main Terraform backend can use it.
- Terraform state and application configuration will use separate S3 prefixes and separate IAM permissions.
- Never commit state files, credentials, private keys, or real `.tfvars` files.
- We will not add placeholder infrastructure resources before their design is understood.
