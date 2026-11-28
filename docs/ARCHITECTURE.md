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
        ├── Standalone application EC2 instances (persistent; stop/start daily)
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

## 3. Application containers and compute

The application runs on **standalone EC2 instances, not an Auto Scaling Group**. Terraform creates the instances once. Daily lifecycle automation stops and starts those same instances; it never sets ASG desired capacity to zero and never terminates/replaces them as part of normal shutdown.

- Instances stay in private subnets with no public IP.
- Use an instance profile for SSM and narrowly scoped access to the application config S3 object.
- Keep attached EBS volumes across stop/start.
- The ALB target group registers the fixed application instance targets. Startup must wait for EC2 and the application to become healthy before sending the endpoint notification.
- This design prioritizes preserving the same instances over automatic horizontal scaling/self-healing. If an instance is manually terminated or fails permanently, replacement is an explicit recovery operation, not daily lifecycle behavior.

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
2. Lambda starts persistent stopped resources: database EC2, application EC2 instances and RDS.
3. Wait for EC2 instances, database EBS mount, MongoDB/Redis health and RDS availability.
4. CodeBuild applies the temporary application-edge resources, including the ALB and target group, using the designated Terraform state.
5. Read the newly created ALB DNS name and update the application environment object in S3.
6. Use SSM to download the refreshed environment file with restrictive permissions to each application EC2 instance.
7. Run the migration container as a controlled one-shot operation, then start/recreate application Compose services.
8. Wait for ALB target health and verify application health.
9. Send the endpoint notification through SES only after the application is healthy.

### Evening shutdown

1. Stop application services cleanly on each application EC2 instance.
2. Stop the same application EC2 instances; do not terminate them or delete attached EBS volumes.
3. Delete temporary ALB resources through the dedicated temporary Terraform state.
4. Stop database EC2 cleanly; retain its root and data EBS volumes.
5. Stop RDS; do not delete it.
6. Retain VPC, subnets, security groups, S3 backend/configuration, IAM, automation resources, database EBS, application EC2/EBS and RDS storage.

RDS stopped instances automatically restart after seven consecutive days. The schedule and runbook must account for this AWS behavior.

## 9. Automation responsibilities

- **Terraform:** create/update/destroy AWS infrastructure. Separate persistent foundation, persistent compute/data, and temporary ALB state/configuration so daily cleanup cannot destroy data or EC2 instances.
- **S3 backend:** remote Terraform state and native S3 lock file. Bootstrap bucket before initializing the main backend.
- **EventBridge:** scheduled startup/shutdown triggers.
- **Step Functions:** coordinate ordered operations, waits, retries and failure paths.
- **CodeBuild:** run reviewed Terraform plans/applies/destroys.
- **Lambda (Boto3):** start/stop existing EC2 and RDS instances, inspect status and perform narrowly scoped AWS API actions. Do not terminate application or database instances.
- **SSM:** download the application environment file and run deployment commands without SSH.
- **CloudWatch:** central logs, metrics and alarms.
- **SES:** notify the team after the application is healthy and the current ALB endpoint is known.

## 10. Operational trade-off

Standalone EC2 instances satisfy the stop-and-preserve requirement but do not provide ASG self-healing or automatic horizontal scaling. The project will use explicit health checks, CloudWatch alarms and a documented manual replacement/recovery procedure. Daily shutdown is a stop operation, never a destroy operation.
