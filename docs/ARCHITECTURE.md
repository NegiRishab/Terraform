# DevSync AWS architecture

## Goal and boundaries

Deploy the existing DevSync application with Terraform and later automate its daily lifecycle. Application source and Docker images are frozen: no code changes, rebuilds or image-tag changes. Region: `ap-southeast-2` (Sydney). Scope: STAGING.

## Current implementation status

The three infrastructure layers have been provisioned in AWS, as confirmed by the user:

1. Foundation: VPC/networking, shared security/IAM resources and two persistent application EC2 instances.
2. Persistent STAGING data tier: database EC2 for MongoDB/Redis, MongoDB EBS data disk and private RDS PostgreSQL.
3. Temporary STAGING: public ALB, target group, target attachments for the two app EC2 instances and HTTP listener.

The next phase is manual application deployment and end-to-end testing. Lifecycle automation is intentionally deferred until the application works through the ALB. Infrastructure provisioning must not be confused with application readiness.

## Logical architecture

```text
GitHub -> Terraform -> S3 remote state

AWS VPC (2 AZs)
  Public subnets: temporary ALB, NAT
  Private subnets:
    Two persistent application EC2 instances (one per AZ)
      Each has its encrypted root EBS volume (OS + Docker + Compose)
      Existing pinned DevSync Docker images
      No extra application data EBS volume
      No ASG, no daily termination or replacement
    Persistent database EC2 (one AZ)
      Encrypted root EBS volume: OS + Docker + Compose
      One additional encrypted EBS data volume: MongoDB (/data/mongodb)
      Redis 7: disposable cache/PubSub, no persistent volume
    Persistent RDS PostgreSQL (managed storage)

Private S3: Terraform state / application config / runtime metadata
SSM -> EC2 commands and config delivery

Later lifecycle automation:
EventBridge -> Step Functions -> CodeBuild (Terraform) + Lambda (AWS APIs)
CloudWatch -> logs, metrics, alarms
SES -> staging endpoint notification
```

## Application compute and storage

The application runs on two persistent EC2 instances, one in each private subnet and Availability Zone. There is no Auto Scaling Group.

- Each application EC2 instance has its encrypted root EBS volume for the OS, Docker Engine, Docker Compose and host-level runtime files.
- Do not create or attach a second application EBS data volume.
- Keep both app EC2 instance IDs. Daily lifecycle is stop/start, never terminate or replace.
- SSM is used for administration and configuration delivery. No public IP or public SSH.
- The existing pinned application images must remain unchanged.

Compose exposes frontend host port 8080 for the ALB target group. Backend and chat remain internal. Frontend uses relative `/api` and `/chat` paths; do not rebuild it.

## Database tier

A separate persistent private database EC2 runs MongoDB 7 and Redis 7 in one Availability Zone.

- The database EC2 has an encrypted root EBS volume for its operating system and runtime.
- Exactly one additional encrypted EBS data volume is dedicated to MongoDB and mounted at `/data/mongodb`.
- Redis is password-protected but disposable (no RDB/AOF persistence) and has no separate EBS volume.
- Format the MongoDB data volume only on first creation; mount by UUID and ensure mount readiness before MongoDB starts.
- Keep the database EC2 instance and its data volume; use stop/start, not daily termination.
- Allow TCP 27017 and 6379 only from the application security group.

## PostgreSQL

PostgreSQL runs on private Amazon RDS, initially Single-AZ. The application uses `DB_URL` and the RDS CA bundle. AWS automatically restarts an RDS instance after seven consecutive days stopped; future lifecycle automation must account for this.

## Network and access

- One VPC across two AZs, two public and two private subnets.
- ALB spans both public subnets; application EC2 instances, database EC2 and RDS remain private.
- ALB target group registers both application EC2 instances and forwards to TCP 8080.
- ALB security group reaches the app security group on TCP 8080.
- App security group reaches database EC2 on TCP 27017/6379 and RDS on TCP 5432.
- SSM for administration; no public SSH or public database ingress.
- NAT provides private-subnet egress where required.

## Terraform state boundaries

All three roots use separate Terraform states in the same private S3 backend bucket:

- Foundation: `foundation/terraform.tfstate`
- Persistent STAGING data tier: `staging/data/terraform.tfstate`
- Temporary ALB: `staging/temporary-alb/terraform.tfstate`

The backend uses S3 versioning/encryption and native S3 lock files. Keep temporary ALB changes isolated from persistent foundation and data resources. Never run a daily full destroy.

## Configuration and dynamic ALB DNS

A private S3 bucket stores the application environment file under the agreed `app-config/` prefix. The application EC2 role is limited to reading the required app-config object/prefix, not Terraform state. The ALB DNS value must be reflected in the public-facing application URL configuration and delivered through SSM with restrictive file permissions.

Never commit real credentials or print secret values. Do not introduce Secrets Manager for this project.

## Current next steps: manual deployment

1. Verify database EC2, MongoDB EBS mount, MongoDB and Redis readiness through SSM.
2. Verify private RDS PostgreSQL readiness and app-tier connectivity.
3. Prepare the private S3 application environment object.
4. Deliver the environment and deployment files to both existing app EC2 instances using SSM.
5. Deploy the exact existing pinned images without rebuilding or changing tags.
6. Run migrations once as a controlled one-shot task.
7. Start the Compose stack on both application EC2 instances.
8. Verify both ALB targets become healthy.
9. Test frontend, API, authentication, chat, database-backed flows, invitation links and CORS through the ALB DNS.

## Later daily lifecycle (not started)

### Startup
1. Start persistent database EC2 and RDS; wait for database readiness and MongoDB mount.
2. Create temporary ALB resources using the dedicated temporary state.
3. Start the same two application EC2 instances and wait for EC2 status checks and SSM readiness.
4. Refresh ALB DNS-dependent configuration in S3 and deliver it through SSM.
5. Run any required one-time migration, start app services and wait for both ALB targets to become healthy.
6. Notify users only after health checks pass.

### Shutdown
1. Drain/deregister both ALB targets.
2. Stop application services cleanly.
3. Stop the same two application EC2 instances.
4. Delete only temporary ALB resources using the temporary Terraform state.
5. Stop persistent database EC2 and RDS; retain all persistent data resources.

Automation will use EventBridge, Step Functions, CodeBuild, Lambda, SSM, CloudWatch and SES. It must include retries, timeouts, idempotency, failure handling and protection against overlapping Terraform operations.
