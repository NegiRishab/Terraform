# DevSync AWS Infrastructure Automation

A hands-on, cost-aware AWS infrastructure project for deploying the **existing DevSync application** with Terraform and automating its daily lifecycle.

## Core principles

- Preserve the existing application code and exact, already-working Docker images.
- Change infrastructure and deployment configuration only; no application rebuilds or code changes.
- Keep persistent data separate from temporary load-balancing resources.
- Use two persistent application EC2 instances, one per AZ; daily lifecycle is stop/start, not Auto Scaling or termination.
- Use Terraform for infrastructure provisioning and AWS services for scheduled orchestration.
- Store Terraform state and the application environment file in separate private S3 prefixes.
- Build and validate one component at a time.

## Current project scope

- AWS Region: `ap-southeast-2` (Sydney).
- Environment: STAGING.
- Application: existing Docker Compose services (backend, frontend, chat) on two private EC2 instances, one in each AZ.
- Application lifecycle: start the same two EC2 instances each morning and stop them each evening.
- Application data: one encrypted persistent EBS data volume per EC2 instance, each in the same AZ and retained attached through stop/start.
- Load balancing: temporary ALB distributes traffic to both application EC2 instances on port 8080.
- Data: RDS PostgreSQL plus MongoDB and Redis on a dedicated database EC2.
- MongoDB data: dedicated EBS volume mounted at `/data/mongodb`.
- Application configuration: private S3 object delivered to both application EC2 instances through SSM.
- Database configuration: local protected environment file on the persistent database EC2.
- Infrastructure: Terraform.
- Orchestration: EventBridge, Step Functions, CodeBuild and Lambda.
- Remote administration: Systems Manager (SSM).
- Monitoring: CloudWatch.
- Notifications: SES for the current ALB endpoint.

## Repository layout

```text
.
├── docs/                       # Architecture, decisions, implementation plan, runbooks
├── deployment/
│   ├── application/            # Existing application images and Compose configuration
│   └── database/               # MongoDB + Redis Compose configuration
└── terraform/
    ├── bootstrap/              # S3 backend bootstrap (separate state)
    ├── foundation/             # Persistent network, security groups, two app EC2 instances and attached EBS volumes
    ├── modules/                # Reusable networking, security, compute, storage and ALB modules
    └── environments/
        ├── staging/            # Persistent STAGING database/data-tier resources
        └── staging-temporary/  # Daily ALB resources (planned, separate state)
```

## Terraform stacks

| Stack | State key | Lifecycle |
|---|---|---|
| Bootstrap | `bootstrap/terraform.tfstate` | Persistent |
| Foundation | `foundation/terraform.tfstate` | Persistent network, security groups, two app EC2 instances and their EBS volumes |
| STAGING | `staging/terraform.tfstate` | Persistent database EC2 and RDS data resources |
| STAGING temporary | `staging-temporary/terraform.tfstate` | Created and removed by the daily workflow |

All non-bootstrap stacks use the already bootstrapped private S3 backend and native S3 lock files.

## Getting started

Read these documents in order:

1. [Architecture](docs/ARCHITECTURE.md)
2. [Architecture decisions](docs/DECISIONS.md)
3. [Implementation plan](docs/IMPLEMENTATION-PLAN.md)

**Important:** Terraform code is not deployed merely because it exists in GitHub. Run `terraform fmt -check`, `terraform init`, `terraform validate` and review `terraform plan` locally before any apply. Do not apply infrastructure until the plan and cost impact have been reviewed.

## Security

Never commit real `.env` files, credentials, private keys, Terraform state, or plan files. Use the provided `.env.example` files only as templates.
