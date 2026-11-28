# Implementation plan and checklist

Work in order. Complete and verify one layer before moving to the next.

## Phase 0 — Repository and application deployment

- [x] Establish a clean repository structure and architecture source of truth.
- [x] Record frozen application-code and Docker-image constraints.
- [x] Create database Compose configuration using existing MongoDB/Redis images.
- [ ] Create application Compose configuration using the exact existing application image tags.
- [ ] Validate both Compose files with `docker compose config` (without starting containers).
- [ ] Review environment variable names against the currently working deployment.
- [ ] Document deployment and rollback commands.

## Phase 1 — Terraform bootstrap and remote state

- [ ] Decide unique S3 bucket name and ownership.
- [ ] Create a separate Terraform bootstrap configuration for the backend bucket.
- [ ] Enable S3 Block Public Access, encryption and versioning.
- [ ] Configure Terraform S3 backend with a dedicated state prefix and native lock file.
- [ ] Verify backend access and state locking.
- [ ] Ensure app configuration and Terraform state use separate prefixes and IAM policies.

## Phase 2 — Persistent network foundation

- [ ] VPC and CIDR plan.
- [ ] Two public and two private subnets across separate AZs.
- [ ] Internet Gateway and public routing.
- [ ] NAT Gateway and private egress routing.
- [ ] VPC endpoints where justified.
- [ ] ALB, application and database security groups.
- [ ] Verify routing and least-privilege traffic paths.

## Phase 3 — Persistent data tier

- [ ] RDS PostgreSQL (initial Single-AZ).
- [ ] Database EC2 with stable private IPv4 address.
- [ ] Dedicated EBS data volume in the same AZ as database EC2.
- [ ] First-boot-only filesystem creation and UUID-based mount.
- [ ] Ensure EBS mount is ready before Docker starts.
- [ ] Install Docker/Compose through EC2 User Data.
- [ ] Deploy MongoDB and Redis using `deployment/database/compose.data.yaml`.
- [ ] Create protected local database `.env` without committing real credentials.
- [ ] Verify MongoDB health, data persistence and Redis authentication.
- [ ] Verify application-SG-only access to TCP 27017 and 6379.
- [ ] Verify application-to-RDS connectivity on TCP 5432.

## Phase 4 — Persistent application compute and deployment

- [x] Choose standalone application EC2 instances; do not use an ASG.
- [ ] Define the number and instance type of application EC2 instances.
- [ ] Create persistent application EC2 instances in private subnets with attached EBS.
- [ ] Create application EC2 IAM role with SSM and read-only access to the application config S3 object.
- [ ] Install Docker/Compose and SSM Agent as required.
- [ ] Deploy the exact existing images using `deployment/application/compose.app.yaml`.
- [ ] Retrieve current app `.env` from S3 using SSM/instance role.
- [ ] Protect local `.env` permissions; never log its contents.
- [ ] Run migrations as a controlled one-shot operation before application rollout.
- [ ] Verify backend, frontend, chat and application health.
- [ ] Confirm daily lifecycle uses EC2 stop/start APIs and never terminates instances.

## Phase 5 — ALB and dynamic endpoint

- [ ] Create ALB across both public subnets.
- [ ] Create target group for application EC2 TCP 8080.
- [ ] Configure listener and health check.
- [ ] Register application target(s) and wait for healthy status.
- [ ] Capture ALB DNS output.
- [ ] Update the application S3 environment object with current public origins.
- [ ] Deliver refreshed environment file to app EC2 and recreate affected containers.
- [ ] Verify invitation links and CORS behavior without changing application code.
- [ ] Verify endpoint changes after ALB recreation.

## Phase 6 — Lifecycle automation

- [ ] Create Lambda functions for narrowly scoped EC2/RDS API operations.
- [ ] Create Step Functions startup workflow.
- [ ] Create Step Functions shutdown workflow.
- [ ] Configure EventBridge schedules and manual execution.
- [ ] Configure CodeBuild for Terraform plan/apply/destroy.
- [ ] Use separate persistent and temporary Terraform state/configuration boundaries.
- [ ] Add status waits, retries, timeouts and failure handling.
- [ ] Prevent concurrent Terraform runs and overlapping workflows.
- [ ] Test startup and shutdown idempotency.
- [ ] Verify app/database EC2 instances are stopped, not terminated, during shutdown.

## Phase 7 — Notifications and observability

- [ ] Verify SES sender identity and recipient delivery permissions.
- [ ] Send current ALB URL only after application health succeeds.
- [ ] CloudWatch log groups and retention.
- [ ] EC2, RDS, ALB and workflow metrics/alarms.
- [ ] Alert on failed startup/shutdown and unhealthy targets.

## Phase 8 — Final verification and documentation

- [ ] Verify database EBS data survives database EC2 stop/start.
- [ ] Verify application EC2 identities and EBS volumes survive daily stop/start.
- [ ] Verify RDS stop/start and seven-day auto-restart behavior.
- [ ] Verify application environment refresh when ALB DNS changes.
- [ ] Verify no public access to MongoDB, Redis, PostgreSQL or application EC2.
- [ ] Review IAM least privilege and S3 access boundaries.
- [ ] Review actual daily cost and unused resources.
- [ ] Document recovery, rollback and operational runbooks.

## Completion rule

A checkbox is marked complete only after implementation and verification. A Terraform plan alone does not count as deployed infrastructure.
