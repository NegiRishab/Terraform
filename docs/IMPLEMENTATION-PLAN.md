# Implementation plan and checklist

Complete one layer at a time and verify it before moving on.

## Phase 0 — Repository and deployment
- [x] Establish clean repository structure and architecture source of truth.
- [x] Record frozen application source and image constraints.
- [x] Create database Compose configuration.
- [ ] Validate Compose files with `docker compose config`.
- [ ] Review environment variable names against the working deployment.
- [ ] Document deployment and rollback commands.

## Phase 1 — Terraform bootstrap
- [x] Agree on candidate S3 backend bucket name: `devsync-staging-tfstate-2026-a7f3c9d2` (global availability to be checked before apply).
- [x] Bootstrap private S3 bucket with Block Public Access, encryption and versioning.
- [x] Configure remote state and native S3 lock file (`use_lockfile = true`).
- [ ] Define and enforce separate Terraform state, app config and runtime metadata prefixes/policies.

## Phase 2 — Persistent network
- [x] Draft VPC CIDR plan (`10.20.0.0/16`) and two-AZ subnet layout in Terraform.
- [x] Add reusable networking module and persistent foundation root with S3 remote backend.
- [ ] Run formatting, initialization, validation and inspect the first Terraform plan.
- [ ] Apply the reviewed network foundation and verify AWS resources.
- [ ] VPC and CIDR plan (confirm no overlap with existing VPCs before apply).
- [ ] Two public and two private subnets across two AZs.
- [ ] IGW, public routes, NAT and private routes.
- [ ] VPC endpoints where justified.
- [x] Define shared ALB, application EC2, database EC2 and RDS security groups in the foundation root.
- [ ] Run a Terraform plan, review the security-group changes, then apply and verify least-privilege connectivity.
- [ ] Verify routing and least privilege.

## Phase 3 — Persistent data tier
- [ ] Single-AZ RDS PostgreSQL.
- [ ] Persistent database EC2 with stable private IPv4.
- [ ] Dedicated same-AZ EBS volume for MongoDB.
- [ ] First-boot-only filesystem creation and UUID mount.
- [ ] Ensure EBS mount before Docker startup.
- [ ] Install Docker/Compose and deploy MongoDB/Redis.
- [ ] Create protected local database `.env`.
- [ ] Verify MongoDB persistence, Redis auth and SG restrictions.
- [ ] Verify app-to-RDS connectivity.

## Phase 4 — Application ASG and persistent EBS
- [ ] Decide ASG min/desired/max capacity and EC2 instance type.
- [ ] Decide persistent application EBS volume size, mount path and encryption.
- [ ] Create one persistent app data EBS volume per AZ.
- [ ] Create launch template and ASG in private subnets.
- [ ] Configure instance profile for SSM and application-config S3 read.
- [ ] Configure launch lifecycle hook and Lambda to attach the matching AZ volume.
- [ ] Mount volume safely before Docker Compose starts.
- [ ] Configure termination lifecycle hook and Lambda to drain/stop, unmount and detach volume.
- [ ] Ensure ASG scale-in to zero does not delete persistent EBS volumes.
- [ ] Deploy exact existing Docker images; no source/image changes.
- [ ] Verify fresh EC2 can reattach and use preserved volume after daily termination.

## Phase 5 — ALB and dynamic endpoint
- [ ] Create ALB across both public subnets.
- [ ] Create target group for app instances on TCP 8080.
- [ ] Register ASG as target group attachment.
- [ ] Configure listener and health checks.
- [ ] Capture ALB DNS and update application S3 environment object.
- [ ] Deliver updated env using SSM before Compose startup.
- [ ] Verify CORS and invitation links without source changes.
- [ ] Verify endpoint refresh after ALB recreation.

## Phase 6 — Lifecycle automation
- [ ] Lambda for ASG desired-capacity changes, lifecycle hooks and EBS attach/detach.
- [ ] Lambda for database EC2/RDS start/stop.
- [ ] Step Functions morning startup and evening shutdown workflows.
- [ ] EventBridge schedules and manual triggers.
- [ ] CodeBuild Terraform plan/apply/destroy projects.
- [ ] Separate persistent and temporary Terraform state/configuration.
- [ ] Add retries, timeouts, idempotency and failure recovery.
- [ ] Prevent overlapping workflows and Terraform runs.
- [ ] Verify daily scale-in/out and volume preservation.

## Phase 7 — Observability and notifications
- [ ] SES sender identity and delivery permissions.
- [ ] Send endpoint only after healthy targets.
- [ ] CloudWatch logs, metrics, retention and alarms.
- [ ] Alert on failed lifecycle hooks, EBS attach/detach, ASG, RDS and workflow failures.

## Phase 8 — Final verification
- [ ] Verify app EBS data survives ASG termination and replacement.
- [ ] Verify volume AZ mapping and no cross-AZ attachment attempts.
- [ ] Verify database EBS survives DB EC2 stop/start.
- [ ] Verify RDS stop/start and seven-day auto-restart.
- [ ] Verify dynamic ALB DNS refresh.
- [ ] Verify no public access to app or databases.
- [ ] Review IAM, actual costs, recovery and runbooks.

A checkbox is complete only after implementation and verification. A Terraform plan alone is not deployment.
