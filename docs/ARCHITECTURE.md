# DevSync AWS architecture

## Goal and boundaries

Deploy the existing DevSync application with Terraform and automate its daily lifecycle. Application source and Docker images are frozen: no code changes, rebuilds, or image-tag changes. Region: `ap-southeast-2` (Sydney). Scope: STAGING.

## Logical architecture

```text
GitHub -> Terraform -> S3 remote state

AWS VPC (2 AZs)
  Public subnets: ALB, NAT
  Private subnets:
    Application ASG
      Morning: desired capacity > 0 -> fresh EC2 instances
      Evening: desired capacity = 0 -> EC2 instances terminated
      Persistent EBS data volumes detached before termination
      Matching AZ EBS volumes reattached to replacement instances
    Persistent database EC2
      MongoDB 7 -> dedicated EBS data volume (/data/mongodb)
      Redis 7 -> disposable cache/PubSub
    Persistent RDS PostgreSQL

Private S3: Terraform state / application config / runtime metadata
EventBridge -> Step Functions -> CodeBuild (Terraform) + Lambda (AWS APIs)
SSM -> EC2 commands and config delivery
CloudWatch -> logs, metrics, alarms
SES -> staging endpoint notification
```

## Application compute and storage

The application runs in an **EC2 Auto Scaling Group** across private subnets.

- Morning startup: set ASG desired capacity to the required count. ASG launches new EC2 instances.
- Evening shutdown: drain traffic, stop Compose, detach persistent EBS data volumes, then set/maintain ASG desired capacity at zero so instances terminate.
- The EC2 instances are disposable and recreated daily.
- Persistent application data must live on separately managed EBS data volumes, not on the disposable root filesystem.
- Keep a persistent EBS data volume per Availability Zone. A volume can only attach to an instance in the same AZ.
- Use ASG lifecycle hooks and Lambda automation to pause launch/termination while volumes are attached/detached and mounted safely.
- Configure instance profiles for SSM and least-privilege S3 config reads. No public IP or public SSH.

The existing application images remain unchanged:

- Backend: `ankit42098/devsync-main:sha-46986102dd729ae0fcc4950c74af4ddda67e118f-41198550343-1`
- Frontend: `ankit42098/devsync-frontend:sha-95c8b276bd3f2526d3ac8a8cbbaa59c389c6a880-41198514458-1`
- Chat: `ankit42098/devsync-chat:sha-774e1cb4326affa1983cb354042501e99e1f8c10-41198535485-1`
- Migration: `ankit42098/devsync-backend-migrate:sha-46986102dd729ae0fcc4950c74af4ddda67e118f-41198550343-1`

Compose exposes frontend host port 8080 for the ALB target group. Backend and chat remain internal. Frontend already uses relative `/api` and `/chat` paths; do not rebuild it.

## Database tier

A separate persistent private database EC2 runs MongoDB 7 and Redis 7.

- MongoDB data is stored on a dedicated EBS filesystem mounted at `/data/mongodb`.
- Format only on first creation; mount by UUID and ensure mount readiness before Docker starts.
- Redis is password-protected but disposable (no RDB/AOF persistence).
- Database EC2 is stopped/started, not terminated daily.
- Keep a stable private IPv4 address.
- Allow TCP 27017 and 6379 only from the application security group.

## PostgreSQL

PostgreSQL remains on Amazon RDS, initially Single-AZ. It is stopped/started daily, never deleted. Application uses `DB_URL` and the RDS CA bundle. AWS automatically restarts an RDS instance after seven consecutive days stopped; automation must account for this.

## Network and access

- One VPC across two AZs, two public and two private subnets.
- ALB in public subnets; app ASG, database EC2 and RDS in private subnets.
- ALB reaches application instances on TCP 8080.
- App SG reaches database EC2 on TCP 27017/6379 and RDS on TCP 5432.
- SSM for administration; no public SSH or public database ingress.
- NAT provides private-subnet egress where required; lifecycle/cost remains to be finalized.

## Configuration and dynamic ALB DNS

A private S3 bucket stores the application environment file. Each morning, after the temporary ALB is created, automation reads its DNS name, updates `FRONTEND_URL` and `PUBLIC_FRONTEND_URL`, writes the refreshed object to S3, and uses SSM to deliver it to the newly launched app instances before Compose starts.

The frontend uses relative paths, so ALB DNS changes do not require a frontend rebuild. Database configuration remains local to the persistent database EC2.

S3: Block Public Access, encryption, versioning, separate prefixes and least-privilege policies. Never log or commit real credentials.

## Daily lifecycle

### Morning
1. EventBridge triggers the startup Step Functions workflow.
2. Start database EC2 and RDS; wait for readiness, EBS mount and MongoDB/Redis health.
3. Create temporary ALB/target group resources using their dedicated Terraform state.
4. Scale the application ASG to the required desired capacity.
5. Launch lifecycle hook/Lambda attaches the correct same-AZ persistent EBS volume to each new instance.
6. Update application environment in S3 with current ALB DNS.
7. SSM delivers the environment file; run migration as a controlled one-shot operation, then start Compose.
8. Complete launch lifecycle hooks and wait for healthy ALB targets.
9. Send endpoint notification through SES.

### Evening
1. Drain ALB targets and stop application Compose services.
2. Set ASG desired capacity to zero.
3. Termination lifecycle hook/Lambda safely detaches persistent app EBS volumes before allowing termination.
4. ASG terminates application EC2 instances; EBS data volumes remain.
5. Delete temporary ALB resources using the dedicated temporary Terraform state.
6. Stop database EC2 and RDS; retain their EBS/storage.
7. Retain VPC, subnets, security groups, IAM, S3, automation and persistent data resources.

## Automation and safety

- Terraform manages persistent foundation/data resources and temporary ALB resources in separate state boundaries.
- S3 backend is bootstrapped separately; use native S3 lock files if supported by the pinned Terraform version.
- EventBridge schedules Step Functions.
- Step Functions orchestrates waits, retries, timeouts and failure paths.
- CodeBuild runs Terraform plan/apply/destroy.
- Lambda uses narrowly scoped AWS APIs for ASG desired capacity, lifecycle hook completion, EBS attach/detach, EC2 and RDS start/stop.
- SSM delivers config and runs commands.
- CloudWatch monitors lifecycle hooks, ASG, EC2, EBS, RDS, ALB and workflows.
- SES sends the endpoint only after application health succeeds.

**Critical:** Never allow a termination lifecycle hook to complete until the persistent EBS volume is detached and confirmed available. On launch, do not start Compose until the correct volume is attached and mounted. Handle AZ mismatch, attach failures, lifecycle-hook timeout, interrupted workflows and retries explicitly. Do not use daily full Terraform destroy.
