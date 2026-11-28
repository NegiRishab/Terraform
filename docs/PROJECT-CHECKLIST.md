# DevSync AWS Infrastructure Automation — Project Checklist

## Project objective

Build a cost-conscious, multi-AZ AWS environment for the existing DevSync Docker Compose application. Provision infrastructure with Terraform, manage startup/configuration with AWS automation, and notify developers of the current ALB endpoint.

## Agreed project decisions

- AWS Region: `ap-southeast-2` (Sydney).
- Infrastructure as Code: Terraform.
- Application: Existing DevSync Docker Compose deployment; avoid application-code changes.
- No Ansible.
- Initial EC2 setup: EC2 User Data.
- EC2 remote management/configuration: AWS Systems Manager (SSM).
- Application configuration: private S3 prefix; SSM retrieves the current `.env`.
- Terraform state: same S3 bucket, separate prefix from application configuration.
- S3 security: Block Public Access, encryption, versioning, and narrowly scoped IAM permissions.
- Networking: VPC spanning two Availability Zones, public and private subnets, Internet Gateway, and NAT Gateway.
- Load balancing: Application Load Balancer; use its AWS-generated DNS name. No Route 53 domain purchase or hosted zone.
- Database: RDS PostgreSQL, initially Single-AZ to control cost.
- Automation: EventBridge + Step Functions + Lambda + CodeBuild.
- Notifications: Amazon SES emails the latest ALB DNS name to the developer team.
- Monitoring: CloudWatch.
- Preserve application data and database storage during normal shutdowns.

## Important architecture decisions to validate before implementation

- [ ] **EC2 and Auto Scaling Group lifecycle:** A stopped EC2 instance managed by an ASG can be considered unhealthy and replaced. Decide whether to keep one persistent EC2 outside an ASG, or redesign for replaceable ASG instances with application data on separate persistent storage. Do not configure ASG scale-in/health replacement until this is resolved.
- [ ] **Nightly NAT Gateway deletion:** Decide whether to delete/recreate NAT Gateway or keep it. Deletion saves hourly charges but requires route updates and may incur data processing charges while active. Reuse a retained Elastic IP if appropriate.
- [ ] **RDS stop duration:** RDS DB instances automatically restart after seven consecutive days stopped. Account for this in scheduling.
- [ ] **S3 backend bootstrap:** The S3 bucket must exist before Terraform can initialize a backend using it. Create the bucket in a separate bootstrap step/state, then configure the main Terraform backend.
- [ ] **S3 state locking:** Use the S3 backend's native lockfile support where supported by the installed Terraform version; do not assume a DynamoDB lock table is required.
- [ ] **ALB readiness ordering:** Create ALB and target group, wait for target health, then publish the endpoint and send SES notification.
- [ ] **ALB DNS metadata:** Store the latest ALB DNS in a separate S3 metadata object for practice/notification. The frontend already uses relative paths (`/api`, `/chat`), so do not inject ALB DNS into the frontend `.env` unnecessarily.
- [ ] **SES sandbox:** Verify sender and recipient addresses or request SES production access before sending to unverified recipients.
- [ ] **Secrets in S3:** The `.env` file contains credentials. Encrypt it, restrict access, avoid printing it in logs, and keep it out of Git.

## Phase 1 — Terraform foundation

- [x] Review repository and current files.
- [ ] Establish Terraform directory structure.
- [ ] Define naming, tagging, and variable conventions.
- [ ] Plan least-privilege IAM permissions for Terraform/CodeBuild, EC2, Lambda, and SSM.
- [ ] Create/bootstrap private S3 bucket.
- [ ] Enable S3 versioning and default encryption.
- [ ] Configure public access block.
- [ ] Create separate prefixes for Terraform state, application configuration, and ALB metadata.
- [ ] Configure Terraform S3 backend and state locking.
- [ ] Run `terraform init`, `validate`, and a safe initial plan.

## Phase 2 — VPC and networking

- [ ] Create VPC.
- [ ] Create two public subnets in separate AZs.
- [ ] Create two private subnets in separate AZs.
- [ ] Create and attach Internet Gateway.
- [ ] Create NAT Gateway strategy and Elastic IP.
- [ ] Configure public and private route tables and associations.
- [ ] Create ALB, application, and database security groups.
- [ ] Verify routing and security-group traffic paths.

## Phase 3 — Compute and database

- [ ] Resolve persistent EC2 versus ASG design before provisioning.
- [ ] Provision/manage EC2 and preserve its EBS data.
- [ ] Configure User Data for first-launch setup (Docker and Compose).
- [ ] Attach EC2 IAM instance role for SSM and scoped S3 access.
- [ ] Verify SSM managed-instance connectivity.
- [ ] Provision/manage RDS PostgreSQL in private subnets.
- [ ] Configure RDS subnet group and security group.
- [ ] Test EC2-to-RDS connectivity.

## Phase 4 — Application configuration and deployment

- [ ] Upload current application `.env` to the private S3 configuration prefix.
- [ ] Use SSM Run Command to retrieve the current configuration onto EC2.
- [ ] Protect local `.env` file permissions and avoid logging its contents.
- [ ] Recreate affected containers with `docker compose up -d` so changed environment variables take effect.
- [ ] Configure/verify Docker restart policy for reboot behavior.
- [ ] Verify backend, frontend, chat, Redis, and MongoDB services.
- [ ] Verify application health endpoints.

## Phase 5 — Load balancing and dynamic endpoint

- [ ] Create ALB across both public subnets.
- [ ] Create target group and health check.
- [ ] Configure listener(s).
- [ ] Register application target(s).
- [ ] Wait until target health is healthy.
- [ ] Export ALB DNS name from Terraform.
- [ ] Store latest ALB DNS in the S3 metadata prefix.
- [ ] Test ALB deletion/recreation and confirm the new DNS is published.

## Phase 6 — Lifecycle automation

- [ ] Create Lambda operations for RDS start/stop and EC2 start/stop.
- [ ] Create Step Functions startup workflow.
- [ ] Create Step Functions shutdown workflow.
- [ ] Configure EventBridge schedules and manual execution path.
- [ ] Configure CodeBuild to run Terraform using remote state.
- [ ] Ensure persistent and temporary resources are separated into safe Terraform states/configurations.
- [ ] Add waits and readiness checks between dependent operations.
- [ ] Test failure handling and prevent concurrent conflicting Terraform runs.

## Phase 7 — Developer notifications

- [ ] Verify SES sender identity.
- [ ] Verify recipient addresses or obtain SES production access.
- [ ] Read current ALB DNS metadata after target health succeeds.
- [ ] Send staging-ready email with the current application URL.
- [ ] Test notification after ALB recreation.

## Phase 8 — Monitoring, security, and final validation

- [ ] Configure CloudWatch logs and metrics.
- [ ] Add useful alarms for EC2, RDS, ALB, and automation failures.
- [ ] Verify IAM least privilege.
- [ ] Verify S3 encryption, versioning, and access boundaries.
- [ ] Test EC2 stop/start and EBS data persistence.
- [ ] Test RDS stop/start and seven-day automatic restart behavior.
- [ ] Test full startup and shutdown workflows.
- [ ] Review costs and clean up unused resources.
- [ ] Document final architecture and operational runbook.

## Working rules

1. Build one component at a time and explain why it is needed.
2. Verify each component in AWS Console and with CLI where useful.
3. Never run a full Terraform destroy as a daily shutdown action.
4. Keep persistent data separate from temporary infrastructure.
5. Never commit `.env`, credentials, Terraform state, or private keys to Git.
6. Do not mark a task complete until it has been implemented and verified.
