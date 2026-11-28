# DevSync AWS architecture

## 1. Goal and boundaries

Deploy the existing DevSync application to AWS with a repeatable Terraform-managed infrastructure and automated daily lifecycle.

**Application is frozen:** do not change application source code, rebuild images, change image tags, or alter API/database logic. Changes are limited to AWS infrastructure, Docker Compose deployment files, and environment configuration.

Region: `ap-southeast-2` (Sydney). Current scope: STAGING.

## 2. Logical architecture

```text
GitHub repository
  ├── Terraform source
  ├── deployment/application/compose.app.yaml
  └── deployment/database/compose.data.yaml
          |
          v
Terraform + S3 remote state
          |
          v
AWS VPC (two Availability Zones)
  ├── Public subnets
  │     └── Application Load Balancer (temporary daily resource)
  └── Private subnets
        ├── Application EC2 compute
        │     ├── Existing backend image
        │     ├── Existing frontend/Nginx image
        │     └── Existing chat image
        ├── Database EC2 (persistent instance)
        │     ├── MongoDB 7
        │     ├── Redis 7
        │     └── Dedicated EBS volume -> /data/mongodb
        └── RDS PostgreSQL (persistent database resource)

Private S3 bucket
  ├── terraform-state/       Terraform remote state + lock file
  ├── application-config/    Current application .env
  └── runtime-metadata/      Latest ALB DNS metadata

EventBridge -> Step Functions
                  ├── CodeBuild -> Terraform plan/apply/destroy
                  └── Lambda -> AWS API lifecycle operations
SSM -> remote EC2 configuration and commands
CloudWatch -> logs, metrics, alarms
SES -> staging endpoint notification
```

## 3. Application containers

The application EC2 runs only these existing images:

- Backend: `ankit42098/devsync-main:sha-46986102dd729ae0fcc4950c74af4ddda67e118f-41198550343-1`
- Frontend: `ankit42098/devsync-frontend:sha-95c8b276bd3f2526d3ac8a8cbbaa59c389c6a880-41198514458-1`
- Chat: `ankit42098/devsync-chat:sha-774e1cb4326affa1983cb354042501e99e1f8c10-41198535485-1`
- Migration: `ankit42098/devsync-backend-migrate:sha-46986102dd729ae0fcc4950c74af4ddda67e118f-41198550343-1`

Compose exposes the frontend on host port 8080 for the ALB target group. Backend and chat remain internal to the Compose network. The frontend image already uses relative browser paths `/api` and `/chat`; do not rebuild it or inject an ALB URL into its build-time variables.

## 4. Database tier

A dedicated private database EC2 runs MongoDB 7 and Redis 7.

- MongoDB data is bind-mounted from `/data/mongodb`, which must be a separately attached and mounted EBS filesystem.
- Redis requires a password but remains disposable: no RDB snapshots and no AOF.
- The database EC2 is stopped/started during the daily lifecycle, not routinely terminated.
- Assign a stable private IPv4 address to the database EC2.
- Database security group allows TCP 27017 and 6379 only from the application security group.
- The database environment file is created and protected locally on this persistent database EC2; it does not need daily S3 refreshes.

## 5. PostgreSQL

PostgreSQL remains Amazon RDS. The application connects using `DB_URL` and the RDS CA bundle mounted into the backend and migration containers. The RDS instance is a persistent resource and is stopped/started for the daily schedule rather than destroyed. Initial cost-conscious configuration is Single-AZ; revisit only if the project requirements change.

## 6. Network and access

- One VPC across two Availability Zones.
- Public subnets host the ALB and NAT egress.
- Private subnets host application EC2, database EC2 and RDS.
- No public IP or public inbound database access.
- ALB accepts browser traffic; target traffic reaches application EC2 on TCP 8080.
- Application security group can reach database EC2 on TCP 27017/6379 and RDS on TCP 5432.
- SSM is used for administration; avoid opening SSH to the internet.
- NAT Gateway provides outbound access for private instances where required. Its lifecycle/cost treatment is recorded as an implementation decision to validate.

## 7. Configuration and dynamic ALB DNS

A private S3 bucket stores the current application environment file. After the daily ALB is created, automation obtains its DNS name, updates the relevant application origins, writes the refreshed environment object to S3, and tells SSM to download it to the application EC2 before Compose starts.

The environment values that may need the current public endpoint include:

- `FRONTEND_URL` — allowed browser origin(s) used by the backend/chat services.
- `PUBLIC_FRONTEND_URL` — public URL used in invitation emails.

The frontend uses relative `/api` and `/chat` paths, so its existing image does not need rebuilding when the ALB DNS changes.

The database environment remains local because its private IP and credentials are stable across the normal stop/start lifecycle.

S3 controls:
- Block Public Access enabled.
- Default encryption enabled.
- Versioning enabled.
- Separate prefixes for state, app configuration and runtime metadata.
- Separate least-privilege IAM permissions for Terraform automation, application EC2 and database EC2.
- Never print environment contents in logs or commit real environment files.

## 8. Daily lifecycle concept

### Morning startup

1. EventBridge starts the startup Step Functions workflow.
2. Lambda starts persistent stopped resources: database EC2 and RDS.
3. Wait for database EC2, EBS mount, MongoDB/Redis health and RDS availability.
4. CodeBuild applies the temporary application-edge resources, including the ALB and target group, using the designated Terraform state.
5. Start or provision application compute according to the final compute lifecycle decision.
6. Read the newly created ALB DNS name and update the application environment object in S3.
7. Use SSM to download the refreshed environment file with restrictive permissions.
8. Run the migration container as a controlled one-shot operation, then start/recreate application Compose services.
9. Wait for ALB target health and verify application health.
10. Send the endpoint notification through SES only after the application is healthy.

### Evening shutdown

1. Stop application services cleanly.
2. Stop application EC2 according to the final compute lifecycle decision; do not destroy persistent application data.
3. Delete temporary ALB resources through the dedicated temporary Terraform state.
4. Stop database EC2 cleanly; retain its root and data EBS volumes.
5. Stop RDS; do not delete it.
6. Retain VPC, subnets, security groups, S3 backend/configuration, IAM, automation resources, database EBS and RDS storage.

RDS stopped instances automatically restart after seven consecutive days. The schedule and runbook must account for this AWS behavior.

## 9. Automation responsibilities

- **Terraform:** create/update/destroy AWS infrastructure. Separate persistent foundation, persistent data/compute, and temporary ALB state/configuration so daily cleanup cannot destroy data.
- **S3 backend:** remote Terraform state and native S3 lock file. Bootstrap bucket before initializing the main backend.
- **EventBridge:** scheduled startup/shutdown triggers.
- **Step Functions:** coordinate ordered operations, waits, retries and failure paths.
- **CodeBuild:** run reviewed Terraform plans/applies/destroys.
- **Lambda (Boto3):** start/stop EC2 and RDS, inspect status and perform narrowly scoped AWS API actions.
- **SSM:** download the application environment file and run deployment commands without SSH.
- **CloudWatch:** central logs, metrics and alarms.
- **SES:** notify the team after the application is healthy and the current ALB endpoint is known.

## 10. Explicitly unresolved design gate

The requirement to stop and preserve application EC2 instances conflicts with a conventional Auto Scaling Group lifecycle that replaces stopped/unhealthy instances. Do not implement an ASG or daily EC2 stop workflow until the compute model is settled. The repository records this as a blocking decision rather than silently choosing an incompatible design.
