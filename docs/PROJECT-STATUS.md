# DevSync AWS project status

Last reviewed: 2026-11-29

This file is the working status summary for the project. The architecture and decisions documents remain the detailed design references. Update this checklist only after checking the repository and, for AWS resources, verifying the actual AWS resource.

## Source of truth

- Repository: `NegiRishab/Terraform`
- Working branch: `main`
- Region: `ap-southeast-2` (Sydney)
- Application: existing DevSync application and pinned Docker images; do not change application source, rebuild images, or change image tags.
- Work one component at a time. Explain the purpose, dependencies, Terraform changes, commands, expected output, and verification before moving on.

## Agreed target architecture

```text
                         Internet
                            |
                     Temporary Public ALB
                            |
                 +----------+----------+
                 |                     |
          Private App EC2-1     Private App EC2-2
             AZ 1                   AZ 2
          Existing Compose        Existing Compose
                 |                     |
                 +----------+----------+
                            |
                  Private data services
                            |
                 Database EC2 (one AZ)
                   |              |
               MongoDB 7       Redis 7
                   |
          One extra encrypted EBS
             mounted /data/mongodb

          Amazon RDS PostgreSQL
          (private, managed database)

 VPC spans two AZs; public and private subnets.
 EC2 administration/config delivery: SSM.
 App config: private S3 app-config/ prefix + least-privilege app role.
 Terraform state: same S3 bucket, separate state keys and lock files.
 Monitoring: CloudWatch.
 Lifecycle orchestration: EventBridge + Step Functions,
 CodeBuild (Terraform) and Lambda (AWS API actions).
 Notifications: SES after successful health checks.
```

### Resource and access rules

- Exactly two persistent application EC2 instances, one per AZ. They use encrypted root EBS volumes only. Daily lifecycle is stop/start; never terminate or replace them.
- One separate persistent database EC2 instance runs MongoDB 7 and Redis 7.
- The database EC2 has an encrypted root volume and exactly one additional encrypted EBS data volume for MongoDB, mounted at `/data/mongodb`.
- Redis is disposable cache/PubSub; no persistence volume.
- PostgreSQL runs on private Amazon RDS.
- Separate security groups: ALB, application, database EC2, and RDS. ALB -> app TCP 8080; app -> MongoDB TCP 27017, Redis TCP 6379, and PostgreSQL TCP 5432. Database ports are never open to the internet.
- EC2 instance roles/profiles grant SSM permissions and narrowly scoped access to the private S3 application-config object. Do not use Secrets Manager for this project.
- No public IP or public SSH on application/database EC2 instances.
- Keep persistent infrastructure/data separate from temporary ALB resources. Never run a daily full destroy.
- Do not introduce EKS, Kubernetes, ASG replacement, or changes to the existing application images.
- Use the same private S3 bucket for state and app config, separated by key prefixes. The app role may read only `app-config/*`; it must not read Terraform state keys.

## Current deployment progress

- [x] Foundation root applied by the user on 2026-11-29. Terraform outputs confirmed the VPC ID, two public and two private subnet IDs, NAT Gateway ID, two application EC2 instance IDs/private IPs, security-group IDs and IAM instance-profile outputs.
- [ ] Complete detailed AWS-side verification of foundation routing, subnet associations, security-group rules and SSM readiness.
- [ ] Persistent data-tier root is prepared in the repository but has not yet been planned or applied.
- [ ] Temporary ALB root has not yet been planned or applied.

## Verified repository state (code inspection only; not AWS deployment)

- [x] Repository and default branch confirmed: `NegiRishab/Terraform`, `main`.
- [x] Architecture, decisions and implementation-plan documents exist.
- [x] Terraform S3 backend bootstrap code exists; the prior project session recorded the private, versioned, encrypted backend and native S3 lock-file setup.
- [x] Networking module code exists.
- [x] Security-group module code exists for ALB, app, database EC2 and RDS.
- [x] Application EC2 module code exists, including encrypted root EBS, IMDSv2 and Docker/Compose bootstrap.
- [x] Database EC2 module code exists, including encrypted root EBS, IMDSv2 and Docker/Compose bootstrap.
- [x] Persistent EBS volume module code exists for the MongoDB data disk.
- [x] EC2 IAM module code exists: separate app/database roles and profiles; app role has SSM plus app-config-prefix GetObject only.
- [x] RDS PostgreSQL module code exists.
- [x] ALB module code exists.
- [x] Foundation root exists for networking, security groups, IAM and two persistent application EC2 instances.
- [x] STAGING data-tier root exists for database EC2, MongoDB EBS and RDS; it reads foundation outputs through remote state.
- [x] Temporary ALB root exists and reads foundation outputs through remote state.
- [x] Application deployment script exists to fetch app config from S3, obtain the RDS CA bundle, run migration and start the existing Compose stack.
- [x] Database scripts exist to initialize/mount the MongoDB EBS volume and start the database Compose stack.
- [x] Application and database Docker Compose files exist and use the pinned application images.
- [ ] Validate Compose files with `docker compose config`.
- [ ] Run Terraform fmt, init and validate for all three roots.
- [ ] Review complete plans for dependencies, resource counts, replacements, security and cost.
- [ ] Test the deployment scripts and MongoDB mount script in a safe environment.

## AWS implementation checklist

A Terraform resource block or a successful plan does not mean the AWS resource exists. Mark an AWS item complete only after apply and AWS-side verification.

### 1. Backend bootstrap
- [x] Private S3 backend bucket, versioning, encryption and Block Public Access (previously completed; re-check before relying on it).
- [x] Native S3 state locking with `use_lockfile = true` (previously completed; verify configuration).
- [ ] Verify backend bucket policy, TLS-only access and state/config/runtime prefix separation.

### 2. Network foundation
- [ ] VPC and CIDR plan confirmed against existing AWS networks.
- [ ] Two public and two private subnets across two AZs.
- [ ] Internet Gateway and public route table.
- [ ] NAT Gateway and private routes (cost and lifecycle decision required).
- [ ] VPC endpoints where justified.
- [ ] Apply and verify routes, subnet associations and DNS settings.

### 3. Security and IAM
- [ ] Apply and verify ALB, app, database EC2 and RDS security groups.
- [ ] Create EC2 IAM roles and instance profiles for SSM.
- [ ] Add least-privilege S3 read access for the application config prefix.
- [ ] Confirm no public SSH, public EC2 IPs or public database ingress.

### 4. Persistent application compute
- [ ] Create two private application EC2 instances, one per AZ.
- [ ] Verify encrypted root EBS volumes, IMDSv2 and SSM connectivity.
- [ ] Deploy existing Compose files and exact pinned images.
- [ ] Verify application health and stable instance IDs after stop/start.

### 5. Persistent data tier
- [ ] Create one private database EC2 instance.
- [ ] Create and attach exactly one additional encrypted EBS volume for MongoDB.
- [ ] Format only on first creation; mount by UUID at `/data/mongodb`.
- [ ] Deploy MongoDB 7 and Redis 7; verify MongoDB persistence and Redis authentication.
- [ ] Create private RDS PostgreSQL and its subnet group/security-group association.
- [ ] Verify app-to-MongoDB, app-to-Redis and app-to-RDS connectivity.

### 6. Application configuration and ALB
- [ ] Create private S3 application environment object without committing real secrets.
- [ ] Verify app EC2 instance role can read only the required object/prefix.
- [ ] Deliver configuration using SSM with restrictive file permissions.
- [ ] Create temporary ALB, target group and listener in their separate state.
- [ ] Register both existing app EC2 instances on HTTP 8080 and verify both healthy.
- [ ] Verify ALB endpoint refresh and invitation/CORS behavior without application code changes.

### 7. Lifecycle automation
- [ ] Lambda actions for start/stop of the same app EC2 IDs, database EC2 and RDS.
- [ ] Step Functions startup/shutdown workflows with waits, retries, timeouts and failure paths.
- [ ] EventBridge schedules and manual execution.
- [ ] CodeBuild projects for approved Terraform plan/apply/destroy operations.
- [ ] Prevent overlapping workflows and Terraform runs.
- [ ] Verify daily shutdown stops instances and removes only temporary resources.

### 8. Observability and notifications
- [ ] CloudWatch logs, metrics, alarms and retention.
- [ ] SES sender identity and delivery permissions.
- [ ] Notify only after both application targets are healthy.
- [ ] Failure notifications and operational runbooks.

### 9. Final verification
- [ ] Confirm persistent EC2 instance IDs remain unchanged across lifecycle runs.
- [ ] Confirm MongoDB data survives database EC2 stop/start.
- [ ] Confirm RDS stop/start behavior, including AWS's seven-day stopped-instance auto-restart.
- [ ] Confirm all data services remain private and security groups are least-privilege.
- [ ] Review actual monthly/hourly cost and recovery procedures.

## Terraform state boundaries

All roots use the same private, versioned, encrypted S3 bucket, with separate keys:

- Foundation: `foundation/terraform.tfstate`
- Persistent STAGING data tier: `staging/data/terraform.tfstate`
- Temporary ALB: `staging/temporary-alb/terraform.tfstate`

The app configuration object belongs under `app-config/`; runtime metadata belongs under `runtime/`. The application EC2 role is scoped to `s3:GetObject` on `app-config/*` only.

The backend bootstrap is separate because Terraform cannot store its state in an S3 bucket before that bucket exists. Apply each root only after its plan is reviewed. Remote-state outputs connect the roots. Never run a daily full destroy.

## Next task

Finish reviewing the persistent data-tier root only. Run `terraform fmt -check -recursive`, `terraform init`, `terraform validate`, and `terraform plan` from `terraform/environments/staging/`. Review the database EC2, encrypted root EBS, one MongoDB EBS volume and attachment, RDS subnet group, and private Single-AZ RDS instance. Do not apply until the plan has been reviewed. After the data tier is applied, configure the MongoDB EBS mount and database Compose stack through SSM, then verify connectivity. The Foundation root has already been applied; do not re-apply it as part of this task.
