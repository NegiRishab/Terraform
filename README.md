# DevSync AWS Infrastructure Automation

A hands-on, cost-aware AWS infrastructure project for deploying the **existing DevSync application** with Terraform and automating its daily lifecycle.

## Core principles

- Preserve the existing application code and exact, already-working Docker images.
- Change infrastructure and deployment configuration only; no application rebuilds or code changes.
- Keep persistent data separate from short-lived compute and load-balancing resources.
- Use Terraform for infrastructure provisioning and AWS services for scheduled orchestration.
- Store Terraform state and the application environment file in separate private S3 prefixes.
- Build and validate one component at a time.

## Current project scope

- AWS Region: `ap-southeast-2` (Sydney).
- Environment: STAGING.
- Application: existing Docker Compose services (backend, frontend, chat).
- Data: RDS PostgreSQL plus MongoDB and Redis on a dedicated database EC2.
- MongoDB data: dedicated EBS volume mounted at `/data/mongodb`.
- Application configuration: private S3 object downloaded onto application EC2 at deployment.
- Database configuration: local protected environment file on the persistent database EC2.
- Infrastructure: Terraform.
- Orchestration: EventBridge, Step Functions, CodeBuild and Lambda.
- Remote administration: Systems Manager (SSM).
- Monitoring: CloudWatch.
- Notifications: SES for the current ALB endpoint.

## Repository layout

```text
.
├── docs/                 # Architecture, decisions, implementation plan, runbooks
├── deployment/
│   ├── application/      # Existing application images and Compose configuration
│   └── database/         # MongoDB + Redis Compose configuration
└── terraform/
    ├── bootstrap/        # Creates the S3 backend bucket before main init
    ├── modules/          # Reusable AWS infrastructure modules
    └── environments/
        └── staging/      # STAGING root Terraform configuration
```

## Getting started

Read these documents in order:

1. [Architecture](docs/ARCHITECTURE.md)
2. [Architecture decisions](docs/DECISIONS.md)
3. [Implementation plan](docs/IMPLEMENTATION-PLAN.md)

**Important:** The application EC2 lifecycle and Auto Scaling design must be reconciled before compute resources are implemented. See the architecture decisions document. No production infrastructure should be applied until the relevant Terraform plan has been reviewed.

## Security

Never commit real `.env` files, credentials, private keys, Terraform state, or plan files. Use the provided `.env.example` files only as templates.
