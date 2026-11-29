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
- [x] Apply the reviewed foundation root; Terraform outputs confirmed the VPC, subnet, NAT, security-group, IAM and application EC2 resources. Detailed AWS-side verification remains pending.
- [ ] VPC and CIDR plan (confirm no overlap with existing VPCs before apply).
- [x] Two public and two private subnet IDs returned by the applied foundation root; verify route-table associations separately.
- [ ] IGW, public routes, NAT and private routes.
- [ ] VPC endpoints where justified.
- [x] Define shared ALB, application EC2, database EC2 and RDS security groups in the foundation root.
- [x] Apply the foundation root containing shared security groups; verify the actual rules and least-privilege connectivity separately.
- [ ] Verify routing and least privilege.

## Phase 3 — Persistent data tier

Repository preparation: Terraform resources, database Compose configuration, MongoDB EBS mount script and post-apply runbook are present. These are code-preparation items only; none of the data-tier AWS resources are marked deployed until the user reviews and applies this root.
- [ ] Single-AZ RDS PostgreSQL.
- [ ] Persistent database EC2 with stable private IPv4.
- [ ] Encrypted database EC2 root EBS volume for OS and container runtime.
- [ ] Exactly one additional encrypted EBS data volume attached to database EC2 for MongoDB only.
- [ ] No separate Redis EBS volume; Redis remains disposable.
- [x] Add a first-boot-only filesystem creation and UUID mount script for `/data/mongodb` (AWS execution/verification still pending).
- [ ] Ensure MongoDB EBS mount before Docker/MongoDB startup.
- [x] Add database EC2 user data for Docker/Compose installation and database deployment scripts (AWS execution/verification still pending).
- [ ] Create protected local database `.env`.
- [ ] Verify MongoDB persistence, Redis auth and SG restrictions.
- [ ] Verify app-to-RDS connectivity.

## Phase 4 — Persistent application EC2
- [x] Choose two persistent EC2 instances, one per AZ, instead of an ASG.
- [x] Replace the compute module ASG with one `aws_instance` per AZ (two total).
- [x] Protect both instances from accidental Terraform destruction.
- [x] Use the EC2 encrypted root EBS volume for OS and container runtime; do not attach extra app data EBS volumes.
- [ ] Select instance type and approved AMI ID.
- [ ] Configure instance profile for SSM and application-config S3 read.
- [x] Add Docker, Docker Compose and Docker group setup to application EC2 user data.
- [ ] Verify Docker/Compose installation on a launched instance.
- [ ] Deploy exact existing Docker images; no source/image changes.
- [ ] Verify application works after EC2 stop/start.
- [ ] Verify no public IP or SSH access.

## Phase 5 — ALB and dynamic endpoint
- [ ] Create ALB across both public subnets.
- [ ] Create target group for both app EC2 instances on port 8080.
- [ ] Register both existing EC2 instances using `aws_lb_target_group_attachment`.
- [ ] Configure listener and health checks.
- [ ] Capture ALB DNS and update application S3 environment object.
- [ ] Deliver updated env using SSM before Compose startup.
- [ ] Verify CORS and invitation links without source changes.
- [ ] Verify endpoint refresh after ALB recreation.

## Phase 6 — Lifecycle automation
- [ ] Lambda/Step Functions workflow to start both existing application EC2 instances.
- [ ] Wait for EC2 status checks and SSM readiness before deployment.
- [ ] Stop application services cleanly on both instances and stop the same two EC2 instances each evening.
- [ ] Lambda for database EC2/RDS start/stop.
- [ ] Step Functions morning startup and evening shutdown workflows.
- [ ] EventBridge schedules and manual triggers.
- [ ] CodeBuild Terraform plan/apply/destroy projects for approved infrastructure and temporary ALB state.
- [ ] Separate persistent and temporary Terraform state/configuration.
- [ ] Add retries, timeouts, idempotency and failure recovery.
- [ ] Prevent overlapping workflows and Terraform runs.
- [ ] Verify both application EC2 instance IDs remain unchanged across daily cycles.

## Phase 7 — Observability and notifications
- [ ] SES sender identity and delivery permissions.
- [ ] Send endpoint only after both ALB targets are healthy.
- [ ] CloudWatch logs, metrics, retention and alarms.
- [ ] Alert on EC2 start/stop, SSM, EBS, ALB, RDS and workflow failures.

## Phase 8 — Final verification
- [ ] Verify application root EBS volumes remain attached through EC2 stop/start.
- [ ] Verify both application EC2 instance IDs remain the same after each daily cycle.
- [ ] Verify MongoDB data EBS survives database EC2 stop/start.
- [ ] Verify RDS stop/start and seven-day auto-restart.
- [ ] Verify dynamic ALB DNS refresh.
- [ ] Verify no public access to app or databases.
- [ ] Review IAM, actual costs, recovery and runbooks.

A checkbox is complete only after implementation and verification. A Terraform plan alone is not deployment.
