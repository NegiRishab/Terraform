# DevSync AWS project status

Last reviewed: 2026-12-01

This is the working status summary. It distinguishes Terraform code, resources provisioned in AWS, and application-level verification. The architecture and decisions documents remain the detailed design references.

## Source of truth

- Repository: `NegiRishab/Terraform`
- Working branch: `main`
- Region: `ap-southeast-2` (Sydney)
- Scope: STAGING
- Application: existing DevSync application and pinned Docker images. Do not change application source, rebuild images, or change image tags.
- Work one component at a time. Explain purpose, dependencies, commands, expected output and verification before moving on.

## Agreed architecture

```text
Internet
   |
Temporary public ALB (temporary-staging Terraform state)
   | HTTP :80 -> target group :8080
   +--------------------------+
   |                          |
Private app EC2 #1       Private app EC2 #2
AZ 1                    AZ 2
   |                          |
   +------------+-------------+
                |
       Persistent private data tier
          Database EC2 (one AZ)
           |              |
        MongoDB 7       Redis 7
           |
    One encrypted EBS data volume
       mounted /data/mongodb

       Private Amazon RDS PostgreSQL

VPC spans two AZs; public and private subnets.
SSM for EC2 administration and configuration delivery.
Private S3 for Terraform state and app configuration.
```

Lifecycle automation (EventBridge, Step Functions, CodeBuild and Lambda), CloudWatch operational monitoring and SES notifications are later phases, not current work.

## Current AWS deployment status

The user has confirmed that all three Terraform infrastructure roots have been applied and their resources are present in AWS:

- [x] **Foundation** — VPC/networking, public and private subnets, routing/egress components, shared security groups, IAM/instance profiles and two persistent application EC2 instances.
- [x] **Persistent STAGING data tier** — private database EC2 for MongoDB/Redis, MongoDB EBS data volume and private RDS PostgreSQL.
- [x] **Temporary STAGING** — internet-facing ALB, target group, attachments for the two existing application EC2 instances and HTTP listener.

The user has now confirmed that the existing DevSync application is deployed and working on **both** application EC2 instances:

- [x] **Application EC2 AZ1** — existing frontend, backend and chat Docker Compose services started successfully.
- [x] **Application EC2 AZ2** — same existing frontend, backend and chat services started successfully using the pinned Docker Hub images.
- [x] RDS global CA bundle downloaded and mounted read-only for PostgreSQL TLS verification on the application hosts.
- [x] Application `.env` files created manually on both application hosts; runtime configuration uses the current ALB HTTP origin for `FRONTEND_URL` and `PUBLIC_FRONTEND_URL`.
- [x] TypeORM migration executed once from AZ1 against the shared RDS PostgreSQL database. It was intentionally not rerun from AZ2.
- [x] User confirmed the application is up and working on both application EC2 instances.

This is a user-confirmed deployment milestone. Do not infer that individual ALB target-health transitions, every application workflow, or every security control has been independently re-tested unless separately recorded.

## Repository and state layout

- Foundation state: `foundation/terraform.tfstate`
- Persistent data-tier state: `staging/data/terraform.tfstate`
- Temporary ALB state: `staging/temporary-alb/terraform.tfstate`

All roots use the existing private S3 backend bucket and native S3 lock file configuration. Keep the roots separate: temporary ALB operations must not destroy or replace persistent compute, database or storage resources.

## Resource and access rules

- Exactly two persistent application EC2 instances, one per AZ. Keep their instance IDs; daily lifecycle is stop/start, never terminate or replace.
- Both application EC2 instances run the same existing frontend, backend and chat services with the pinned image tags.
- One separate persistent database EC2 runs MongoDB 7 and Redis 7.
- Database EC2 has encrypted root EBS plus exactly one additional encrypted EBS data volume for MongoDB, mounted at `/data/mongodb`.
- Redis is disposable cache/PubSub and has no persistence volume.
- PostgreSQL runs on private Amazon RDS, initially Single-AZ.
- ALB forwards to application instances on HTTP 8080. App ingress is only from the ALB security group.
- App-to-data traffic uses the required private security-group paths: MongoDB 27017, Redis 6379 and PostgreSQL 5432. No database ports are internet-facing.
- Use SSM for EC2 administration; no public SSH or public EC2 IPs.
- The working `.env` file has been uploaded by the user to the private S3 object `app-config/.env` and its existence was verified. The existing `.env` files on both app EC2 instances remain unchanged; the running application was not interrupted.
- The app EC2 role is read-only for objects under the configured `app-config/` prefix. A separate Lambda config-updater role is being added with read/write access to the exact `app-config/.env` object only. Do not use Secrets Manager for this project.
- S3-based delivery to EC2 through SSM is not implemented yet.
- Do not change the existing application source or pinned Docker images.
- Never run a daily full destroy.

## Work completed in the repository

- [x] Terraform backend bootstrap and S3 remote-state configuration.
- [x] Reusable networking, security-group, IAM, application EC2, database EC2, MongoDB EBS, RDS and ALB modules.
- [x] Foundation root.
- [x] Persistent STAGING data-tier root.
- [x] Temporary STAGING ALB root.
- [x] Application and database Compose files and deployment scripts.
- [x] MongoDB EBS first-creation/mount script and deployment runbooks.

## Phase completed: manual application deployment

The manual deployment phase is complete based on the user's confirmation that the application is working on both app EC2 instances.

1. [x] Confirm database services and RDS are available for the application tier.
2. [x] Prepare the application environment configuration manually on both app EC2 instances.
3. [x] Install and verify Docker Engine and Docker Compose on both application hosts.
4. [x] Install the RDS global CA bundle and configure PostgreSQL TLS verification.
5. [x] Validate each Compose configuration with `docker compose config -q`.
6. [x] Deploy the exact existing pinned Docker images on both app EC2 instances; no source changes, image rebuilds or tag changes.
7. [x] Run the TypeORM database migration once from AZ1 against the shared RDS database.
8. [x] Start and verify the application Compose stack on both app EC2 instances.
9. [x] User-confirmed application functionality on both instances.

Do not repeat the database migration from AZ2 unless a future schema change specifically requires it. Both application hosts use the same shared RDS database.

## Phase 1: application configuration and IAM

The existing application remains running with its original `.env` files on both app EC2 instances. Do not overwrite those files or restart the application during this IAM/configuration preparation step.

- [x] Upload the working `.env` file to the private S3 object `app-config/.env`; user confirmed upload and verification.
- [x] Confirm from the Terraform module that the app EC2 role has only `s3:GetObject` for the configured `app-config/` prefix; it has no `PutObject` permission.
- [x] Add a separate Lambda-trusted config-updater role with `s3:GetObject` and `s3:PutObject` on the exact `app-config/.env` object only.
- [x] Expose the config-updater role ARN as a Terraform foundation output.
- [x] Run Terraform formatting and validation for the foundation root (completed before apply, per user confirmation).
- [x] Review and apply the foundation Terraform change; user confirmed the config-updater Lambda IAM role and its inline policy were created successfully in AWS.
- [ ] Independently test least privilege: updater can read/update the exact object but cannot list the bucket or access other keys; app EC2 role remains read-only.
- [x] Keep both EC2 `.env` files unchanged; the running application was not interrupted.

## Next phase: SSM configuration delivery and lifecycle automation

The S3 configuration object and its dedicated updater IAM role are in place. Delivery to the running app instances and daily lifecycle automation are not yet complete.

1. [ ] Independently verify the config-updater role's exact-object permissions and confirm the app EC2 role remains read-only.
2. [x] Confirm both app EC2 instances are online as Systems Manager managed nodes. User verified all three nodes are Online; instance mapping confirms the two app nodes are `i-0ccd23df454e588e0` (AZ1) and `i-0d797ef1cd103632b` (AZ2). The database node is `i-0dbb6c9e34f2bed14`.
3. [ ] Prepare and test the SSM command to download the S3 configuration with restrictive file permissions. Do not overwrite the working `.env` files until a controlled test is approved.
4. [ ] Automate startup of the same two application EC2 instances and persistent data services.
5. [ ] Wait for EC2 status checks, SSM readiness, database readiness and application health.
6. [ ] Create the temporary ALB from its dedicated Terraform state and refresh the ALB DNS configuration.
7. [ ] Deliver refreshed configuration through SSM before starting the app Compose services.
8. [ ] Automate safe shutdown, target draining and stop of the same persistent EC2 instances.
9. [ ] Delete only temporary ALB resources; never destroy foundation or persistent data resources.
10. [ ] Add EventBridge schedules and manual triggers.
11. [ ] Use Step Functions for orchestration, waits, retries, timeouts and failure paths.
12. [ ] Use CodeBuild for approved Terraform plan/apply/destroy operations and Lambda for narrowly scoped AWS API actions.
13. [ ] Prevent overlapping workflows and Terraform runs; make actions idempotent.
14. [ ] Verify persistent EC2 instance IDs and MongoDB data survive lifecycle cycles.

## Later phase: observability and notifications

- [ ] Configure CloudWatch logs, metrics, alarms and retention.
- [ ] Configure SES sender identity and delivery permissions.
- [ ] Notify the endpoint only after both ALB targets are healthy.
- [ ] Add failure notifications and operational runbooks.

## Final verification and operations

- [ ] Verify private-only access to app and database tiers.
- [ ] Verify encrypted root/data EBS volumes and MongoDB persistence.
- [ ] Verify RDS stop/start behavior, including AWS's seven-day stopped-instance auto-restart.
- [ ] Verify dynamic ALB DNS refresh after recreation.
- [ ] Review IAM least privilege, recovery procedures and actual costs.

## Important verification boundary

Keep these milestones distinct:
- Infrastructure provisioned: confirmed by the user for all three Terraform roots.
- Manual application deployment: completed; user confirmed both application EC2 instances are working.
- S3-based application configuration delivery: not yet implemented.
- Daily lifecycle automation: intentionally deferred.
- CloudWatch/SES operational monitoring and notifications: later work.
