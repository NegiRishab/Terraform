# DevSync AWS project status

Last reviewed: 2026-11-30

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

This records the user's AWS deployment confirmation. It does not claim that every route, IAM permission, security-group rule, SSM command, target health check or application workflow has been independently re-tested in this documentation update.

## Repository and state layout

- Foundation state: `foundation/terraform.tfstate`
- Persistent data-tier state: `staging/data/terraform.tfstate`
- Temporary ALB state: `staging/temporary-alb/terraform.tfstate`

All roots use the existing private S3 backend bucket and native S3 lock file configuration. Keep the roots separate: temporary ALB operations must not destroy or replace persistent compute, database or storage resources.

## Resource and access rules

- Exactly two persistent application EC2 instances, one per AZ. Keep their instance IDs; daily lifecycle is stop/start, never terminate or replace.
- One separate persistent database EC2 runs MongoDB 7 and Redis 7.
- Database EC2 has encrypted root EBS plus exactly one additional encrypted EBS data volume for MongoDB, mounted at `/data/mongodb`.
- Redis is disposable cache/PubSub and has no persistence volume.
- PostgreSQL runs on private Amazon RDS, initially Single-AZ.
- ALB forwards to application instances on HTTP 8080. App ingress is only from the ALB security group.
- App-to-data traffic uses the required private security-group paths: MongoDB 27017, Redis 6379 and PostgreSQL 5432. No database ports are internet-facing.
- Use SSM for EC2 administration; no public SSH or public EC2 IPs.
- App configuration belongs in the private S3 `app-config/` prefix. The app role is limited to reading that prefix. Do not use Secrets Manager for this project.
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

## Next phase: manual application deployment

Infrastructure provisioning is complete. Do not begin lifecycle automation yet.

1. Review the current deployment scripts, Compose files and configuration requirements against the existing working application setup.
2. Prepare the private S3 application environment object. Never commit real credentials or print secret values.
3. Use SSM to deliver the required configuration and deployment files to both existing application EC2 instances with restrictive file permissions.
4. Confirm the persistent database services and RDS are ready and reachable from the application tier.
5. Deploy the existing pinned images on the two app instances; do not rebuild or change image tags.
6. Run migrations as a controlled one-time operation, not independently and concurrently on both app instances.
7. Verify both ALB targets become healthy and test the application end-to-end through the ALB DNS name, including API, chat, database-backed flows, login/invitations and CORS/URL behavior.
8. Record actual test results and any required fixes before moving to automation.

## Later phases (not started)

- [ ] Lifecycle automation for start/stop and temporary ALB create/delete, with retries, waits, idempotency and failure handling.
- [ ] CloudWatch logs, metrics, alarms and retention.
- [ ] SES endpoint/failure notifications after health checks.
- [ ] Operational runbooks, recovery checks and cost review.

## Important verification boundary

A successful Terraform apply confirms resource provisioning, not application readiness. Track these separately:
- Infrastructure provisioned: confirmed by the user for all three roots.
- Application deployed: not yet confirmed.
- End-to-end application tests: not yet completed.
- Lifecycle automation: intentionally deferred.

