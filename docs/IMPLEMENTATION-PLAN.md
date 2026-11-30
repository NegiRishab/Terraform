# Implementation plan and checklist

Complete one layer at a time. Keep infrastructure provisioning, application deployment and application verification as separate milestones.

## Phase 0 — Repository and deployment preparation
- [x] Establish repository structure and architecture source of truth.
- [x] Record frozen application source and pinned image constraints.
- [x] Create application and database Compose configurations.
- [x] Add application and database deployment scripts/runbooks.
- [ ] Review deployment scripts and Compose configuration against the existing working deployment.
- [ ] Validate Compose files with `docker compose config`.
- [ ] Document final deployment and rollback commands.

## Phase 1 — Terraform backend bootstrap
- [x] Create private S3 backend bucket with Block Public Access, encryption and versioning.
- [x] Configure remote state and native S3 lock file (`use_lockfile = true`).
- [x] Separate state keys for foundation, persistent data tier and temporary ALB.
- [ ] Review/enforce state, app-config and runtime prefix policies.

## Phase 2 — Foundation infrastructure
- [x] Provision the VPC and two-AZ network foundation.
- [x] Provision public/private subnets and routing/egress resources.
- [x] Provision shared ALB, application, database EC2 and RDS security groups.
- [x] Provision IAM roles/instance profiles for the EC2 tiers.
- [x] Provision two persistent private application EC2 instances, one per AZ.
- [ ] Complete operational checks for routing, security-group rules, SSM readiness and instance configuration as part of deployment validation.

## Phase 3 — Persistent STAGING data tier
- [x] Provision one private database EC2 instance for MongoDB 7 and Redis 7.
- [x] Provision encrypted database EC2 root EBS.
- [x] Provision and attach exactly one additional encrypted MongoDB data EBS volume.
- [x] Add first-creation-only filesystem creation and UUID mount logic for `/data/mongodb`.
- [x] Add database EC2 bootstrap and database deployment scripts.
- [x] Provision private Single-AZ RDS PostgreSQL.
- [ ] Configure/verify MongoDB EBS mount and database Compose stack through SSM.
- [ ] Verify MongoDB persistence, Redis authentication and app-to-data connectivity.

## Phase 4 — Temporary STAGING ALB
- [x] Provision internet-facing ALB across the two public subnets.
- [x] Provision target group forwarding to the existing app instances on HTTP 8080.
- [x] Attach/register both persistent application EC2 instances as targets.
- [x] Provision HTTP listener on port 80.
- [ ] Verify both targets are healthy after application services are deployed.
- [ ] Verify ALB DNS access, API routing, invitation links and CORS behavior.

## Phase 5 — Manual application deployment and end-to-end validation (current phase)
- [ ] Confirm database EC2 MongoDB/Redis services are running and healthy.
- [ ] Confirm RDS PostgreSQL is available and reachable from app EC2 instances.
- [ ] Prepare the private S3 application environment object; do not commit real secrets.
- [ ] Confirm app EC2 instance role can read only the required `app-config/*` object/prefix.
- [ ] Deliver environment configuration and deployment files to both app EC2 instances through SSM with restrictive permissions.
- [ ] Deploy the exact existing pinned Docker images; do not modify source, rebuild or change image tags.
- [ ] Run database migrations once as a controlled one-shot task.
- [ ] Start and verify the application Compose stack on both app EC2 instances.
- [ ] Confirm both ALB targets become healthy.
- [ ] Test the full application through the ALB DNS: frontend, API, authentication, organization/project flows, chat and database-backed operations.
- [ ] Verify invitation URL, CORS and public URL configuration.
- [ ] Record test results, known issues and rollback steps.

## Phase 6 — Lifecycle automation (deferred until manual deployment works)
- [ ] Automate startup of the same two application EC2 instances and persistent data services.
- [ ] Wait for EC2 status checks, SSM readiness, database readiness and application health.
- [ ] Create the temporary ALB from its dedicated Terraform state and refresh the ALB DNS configuration.
- [ ] Deliver refreshed configuration through SSM before starting the app Compose services.
- [ ] Automate safe shutdown, target draining and stop of the same persistent EC2 instances.
- [ ] Delete only temporary ALB resources; never destroy foundation or persistent data resources.
- [ ] Add EventBridge schedules and manual triggers.
- [ ] Use Step Functions for orchestration, waits, retries, timeouts and failure paths.
- [ ] Use CodeBuild for approved Terraform plan/apply/destroy operations and Lambda for narrowly scoped AWS API actions.
- [ ] Prevent overlapping workflows and Terraform runs; make actions idempotent.
- [ ] Verify persistent EC2 instance IDs and MongoDB data survive lifecycle cycles.

## Phase 7 — Observability and notifications
- [ ] Configure CloudWatch logs, metrics, alarms and retention.
- [ ] Configure SES sender identity and delivery permissions.
- [ ] Notify the endpoint only after both ALB targets are healthy.
- [ ] Add failure notifications and operational runbooks.

## Phase 8 — Final verification and operations
- [ ] Verify private-only access to app and database tiers.
- [ ] Verify encrypted root/data EBS volumes and MongoDB persistence.
- [ ] Verify RDS stop/start behavior, including AWS's seven-day stopped-instance auto-restart.
- [ ] Verify dynamic ALB DNS refresh after recreation.
- [ ] Review IAM least privilege, recovery procedures and actual costs.

A checkbox is complete only after the corresponding implementation or verification has happened. The three infrastructure roots are provisioned; that does not mean application deployment, end-to-end testing or lifecycle automation is complete.
