# Architecture decisions

This document is the source of truth for project constraints. Update it when a decision is explicitly changed.

## Locked decisions

| Topic | Decision |
|---|---|
| Region | `ap-southeast-2` (Sydney) |
| Environment | STAGING is the current build scope |
| Application source | Existing application code is frozen; no code changes |
| Docker images | Keep the exact existing image tags listed in `ARCHITECTURE.md` |
| App deployment | Docker Compose on EC2 |
| App services | Backend, frontend/Nginx, chat and one-shot migration service |
| Data services | MongoDB 7 and Redis 7 on a separate database EC2 |
| PostgreSQL | Amazon RDS |
| MongoDB persistence | Dedicated EBS filesystem mounted at `/data/mongodb` |
| Database EC2 lifecycle | Stop/start; retain instance and attached EBS volumes |
| Redis persistence | Disabled; cache/Pub/Sub is disposable |
| Database network | Stable private IPv4; no public database ingress |
| App configuration | Private S3 object, refreshed when ALB DNS changes; delivered by SSM |
| Database configuration | Local protected `.env` on persistent database EC2 |
| Terraform state | Private S3 backend, separate prefix from application config |
| State locking | S3 backend native lock file, subject to Terraform version support |
| Remote administration | SSM; no public SSH requirement |
| Automation | EventBridge + Step Functions + CodeBuild + Lambda |
| Observability | CloudWatch |
| Notifications | SES sends current healthy ALB endpoint |
| DNS | Use AWS ALB-generated DNS; no purchased domain or Route 53 hosted zone |
| Data safety | Daily shutdown must not delete RDS, MongoDB EBS, or persistent database EC2 |

## Decisions requiring resolution before related Terraform is implemented

### 1. Application EC2 lifecycle versus Auto Scaling Group

The project has two requirements that cannot be combined naively:

- Stop application EC2 instances at night and preserve them for the next day.
- Earlier topology proposal: application EC2 instances in an ASG.

An ASG normally treats manually stopped instances as unhealthy and may replace them. Setting desired capacity to zero terminates instances rather than simply stopping them.

**Status: BLOCKING.** Do not create the application ASG or implement daily app-instance stop logic until the user chooses one consistent model. Preserve the explicit stop-not-terminate requirement in the meantime.

### 2. ALB and application origin update ordering

ALB DNS is generated when the ALB is created. The startup workflow must create the ALB, publish its DNS into the application S3 environment object, deliver that object through SSM, then start/recreate containers and wait for target health. The frontend image uses relative paths and does not require rebuilding.

**Status: Agreed workflow; exact workflow implementation pending.**

### 3. NAT Gateway lifecycle

NAT Gateway has hourly and data-processing costs. Decide whether it remains provisioned overnight or is removed and recreated with its EIP and route updates. Do not let daily Terraform destroy the persistent network accidentally.

**Status: Pending cost/lifecycle implementation.**

### 4. RDS availability and schedule

Initial design is Single-AZ to control cost. RDS stop is temporary: AWS automatically restarts a DB instance after seven consecutive days stopped. Startup/shutdown workflows must handle RDS state transitions and this limit.

**Status: Single-AZ initial baseline; automation pending.**

### 5. EBS mount and Docker startup ordering

The MongoDB EBS volume must be formatted only on first creation, mounted persistently via UUID in `/etc/fstab`, and mounted before Docker Compose starts. Never format an existing data volume during instance boot.

**Status: Design agreed; implementation pending.**

## Change control

- Do not modify application source or rebuild application images.
- Do not use Secrets Manager for this project; use the agreed private S3 environment-file pattern.
- Do not store real credentials in Git.
- Do not run a daily full Terraform destroy.
- Keep persistent and temporary infrastructure in separate Terraform state boundaries.
- A decision is not complete until implemented and verified.
