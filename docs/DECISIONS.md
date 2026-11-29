# Architecture decisions

## Locked decisions

| Topic | Decision |
|---|---|
| Region / scope | `ap-southeast-2` (Sydney), STAGING |
| Application source and images | Frozen; no source changes, rebuilds, or image-tag changes |
| Application compute | Two persistent private EC2 instances, one per AZ; no ASG |
| Daily app lifecycle | Start both same EC2 instances in the morning; stop both in the evening |
| App instance lifecycle | Preserve both EC2 instance IDs; do not terminate/recreate daily |
| App storage | Only the encrypted root EBS volume per app EC2; no additional app data volume |
| App root volume | Holds OS, Docker and Compose; remains attached on stop/start; deleted only on EC2 termination |
| App deployment | Docker Compose with existing images |
| ALB | Temporary ALB in public subnets; target group registers both app EC2 instances on port 8080 |
| Data services | MongoDB 7 and Redis 7 on a separate database EC2 in one AZ |
| Database EC2 storage | Encrypted root EBS for OS/runtime plus exactly one additional encrypted EBS volume dedicated to MongoDB |
| MongoDB persistence | Dedicated EBS filesystem mounted at `/data/mongodb` |
| Redis persistence | Disabled; cache/Pub/Sub is disposable and needs no separate EBS volume |
| PostgreSQL | Amazon RDS, initial Single-AZ; stop/start, do not delete |
| App configuration | Private S3 object, refreshed when ALB DNS changes; delivered by SSM |
| Database configuration | Local protected `.env` on persistent database EC2 |
| Terraform state | Private S3 backend, separate prefixes for state/config/runtime metadata |
| Remote administration | SSM; no public SSH |
| Automation | EventBridge + Step Functions + CodeBuild + Lambda |
| Observability / notifications | CloudWatch / SES |
| DNS | ALB-generated DNS; no purchased domain or Route 53 hosted zone |

## Application EC2 daily lifecycle

### Morning start

1. Create the temporary ALB and target group using the separate temporary Terraform state.
2. Start both existing application EC2 instances by their stable instance IDs.
3. Wait for both EC2 status checks to pass and both SSM agents to report online.
4. Update the private S3 app environment object with the current ALB DNS.
5. Deliver the protected environment file and deployment files using SSM.
6. Run migrations as a controlled one-shot operation, then start the existing Compose services.
7. Ensure both EC2 instances are registered in the ALB target group and wait for both targets to become healthy.
8. Notify users only after health checks pass.

### Evening stop

1. Deregister both instances from the ALB target group and wait for connection draining.
2. Stop Compose services cleanly on both instances through SSM.
3. Stop both same EC2 instances.
4. Keep both instances and their root EBS volumes. Do not terminate them.

**Why this is simpler:** EC2 stop/start preserves both instance IDs and their attached root EBS volumes. We do not need an ASG, lifecycle hooks, SQS notifications, or Lambda-driven EBS detach/reattach workflows for the application tier. Targets are unavailable while their instances are stopped; startup orchestration must wait for both targets to become healthy before announcing availability.

## Other implementation decisions still pending

- Exact application instance type and approved AMI ID.
- Database EC2 instance type and approved AMI ID.
- MongoDB data EBS volume size, filesystem and mount behavior.
- Whether the temporary ALB is created/destroyed daily or retained to reduce startup delay/cost.
- NAT Gateway overnight lifecycle and cost.
- RDS stop/start orchestration, including its seven-day automatic restart behavior.
- First-boot-only filesystem creation and safe UUID-based mounts for MongoDB EBS.
- Recovery behavior if either application EC2 instance or its root volume becomes unhealthy.

## Change control

- Do not modify application source or rebuild existing images.
- Do not use Secrets Manager; use the agreed private S3 environment-file pattern.
- Never commit real credentials.
- Never run a daily full Terraform destroy.
- Keep persistent foundation/data and temporary ALB resources in separate Terraform state boundaries.
- Daily application shutdown means stop both existing application EC2 instances, not ASG scale-in, termination, or replacement.
- A decision is complete only after implementation and verification.
