# DevSync AWS architecture

## Goal and boundaries

Deploy the existing DevSync application with Terraform and automate its daily lifecycle. Application source and Docker images are frozen: no code changes, rebuilds, or image-tag changes. Region: `ap-southeast-2` (Sydney). Scope: STAGING.

## Logical architecture

```text
GitHub -> Terraform -> S3 remote state

AWS VPC (2 AZs)
  Public subnets: temporary ALB, NAT
  Private subnets:
    Two persistent application EC2 instances (one per AZ)
      Morning: start both same EC2 instances
      Evening: stop both same EC2 instances
      Each instance keeps its own AZ-local EBS data volume attached
      No ASG, no daily termination or replacement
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

The application runs on **two persistent EC2 instances**, one in each private subnet and Availability Zone. There is no Auto Scaling Group. Both instances run the existing application deployment and are registered as independent targets behind the ALB.

- Morning startup: start both existing stopped EC2 instances. Keep both instance IDs and their respective attached EBS data volumes.
- Wait for EC2 status checks and SSM connectivity. Update the private S3 application environment object with the current ALB DNS, deliver it through SSM, and start the existing Compose services.
- Register both existing EC2 instances in the temporary ALB target group and wait for both health checks to pass before notifying users.
- Evening shutdown: drain/deregister both ALB targets, stop Compose services cleanly on both instances, then stop both same EC2 instances.
- Do not terminate or recreate either application EC2 instance in the daily workflow.
- The instance root volume is encrypted but disposable if an intentional replacement is performed. Persistent application data belongs on the separately managed encrypted EBS data volume.
- Each application EBS data volume is in the same AZ as its EC2 instance and remains attached through normal stop/start cycles. No daily EBS detach/reattach lifecycle automation is needed.
- Configure an instance profile for SSM and least-privilege S3 config reads. No public IP or public SSH.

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
- ALB spans both public subnets; both application EC2 instances, database EC2 and RDS remain private.
- ALB target group registers both application EC2 instances and forwards to TCP 8080. Traffic is sent only to healthy targets.
- ALB security group reaches the app SG on TCP 8080.
- App SG reaches database EC2 on TCP 27017/6379 and RDS on TCP 5432.
- SSM for administration; no public SSH or public database ingress.
- NAT provides private-subnet egress where required; lifecycle/cost remains to be finalized.

## Configuration and dynamic ALB DNS

A private S3 bucket stores the application environment file. Each morning, after the temporary ALB is created, automation reads its DNS name, updates `FRONTEND_URL` and `PUBLIC_FRONTEND_URL`, writes the refreshed object to S3, and uses SSM to deliver it to both existing app instances before Compose starts.

The frontend uses relative paths, so ALB DNS changes do not require a frontend rebuild. Database configuration remains local to the persistent database EC2.

S3: Block Public Access, encryption, versioning, separate prefixes and least-privilege policies. Never log or commit real credentials.

## Daily lifecycle

### Morning

1. EventBridge triggers the startup Step Functions workflow.
2. Start database EC2 and RDS; wait for readiness, EBS mount and MongoDB/Redis health.
3. Create the temporary ALB/target group resources using their dedicated Terraform state.
4. Start both existing application EC2 instances; do not create replacements.
5. Wait for EC2 status checks and SSM online status.
6. Update the application environment in S3 with current ALB DNS.
7. SSM delivers the environment file; run migration as a controlled one-shot operation, then start Compose.
8. Ensure both existing EC2 instances are registered in the ALB target group and wait for both targets to become healthy.
9. Send endpoint notification through SES.

### Evening

1. Deregister/drain both application EC2 targets from the ALB and wait for in-flight requests to finish.
2. Stop application Compose services cleanly on both instances.
3. Stop both application EC2 instances. Keep the same instance IDs and their attached persistent EBS volumes.
4. Delete temporary ALB resources using the dedicated temporary Terraform state.
5. Stop database EC2 and RDS; retain their EBS/storage.
6. Retain VPC, subnets, security groups, IAM, S3, automation and persistent data resources.

## Automation and safety

- Terraform manages persistent foundation/data resources and temporary ALB resources in separate state boundaries.
- S3 backend is bootstrapped separately; use native S3 lock files if supported by the pinned Terraform version.
- EventBridge schedules Step Functions.
- Step Functions orchestrates waits, retries, timeouts and failure paths.
- CodeBuild runs Terraform plan/apply/destroy for the temporary ALB and approved infrastructure changes.
- Lambda uses narrowly scoped AWS APIs for EC2 and RDS start/stop and target registration/deregistration where appropriate.
- SSM delivers config and runs commands.
- CloudWatch monitors EC2, EBS, RDS, ALB and workflows.
- SES sends the endpoint only after application health succeeds.

**Critical:** Daily shutdown must stop, not terminate, either application EC2 instance. Keep each persistent data EBS volume attached to its instance in the same AZ. Do not send traffic until both instances are ready and each registered ALB target passes health checks. Do not use daily full Terraform destroy.
