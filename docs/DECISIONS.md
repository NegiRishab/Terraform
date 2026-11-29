# Architecture decisions

## Locked decisions

| Topic | Decision |
|---|---|
| Region / scope | `ap-southeast-2` (Sydney), STAGING |
| Application source and images | Frozen; no source changes, rebuilds, or image-tag changes |
| Application compute | One persistent private EC2 instance; no ASG |
| Daily app lifecycle | Start the same EC2 instance in the morning; stop it in the evening |
| App instance lifecycle | Preserve the same EC2 instance ID; do not terminate/recreate daily |
| App persistent storage | One encrypted EBS data volume in the instance AZ; keep attached during stop/start |
| App deployment | Docker Compose with existing images |
| ALB | Temporary ALB in public subnets; target group registers the single app EC2 instance on port 8080 |
| Data services | MongoDB 7 and Redis 7 on a separate database EC2 |
| Database EC2 lifecycle | Stop/start; retain instance and attached EBS volumes |
| MongoDB persistence | Dedicated EBS filesystem mounted at `/data/mongodb` |
| Redis persistence | Disabled; cache/Pub/Sub is disposable |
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
2. Start the existing application EC2 instance by its stable instance ID.
3. Wait for EC2 status checks to pass and SSM to report the instance online.
4. Update the private S3 app environment object with the current ALB DNS.
5. Deliver the protected environment file and deployment files using SSM.
6. Run migrations as a controlled one-shot operation, then start the existing Compose services.
7. Register the EC2 instance in the ALB target group (or ensure the target attachment exists) and wait for it to become healthy.
8. Notify users only after health checks pass.

### Evening stop

1. Deregister the instance from the ALB target group and wait for connection draining.
2. Stop Compose services cleanly through SSM.
3. Stop the same EC2 instance.
4. Keep the instance and its attached persistent EBS data volume. Do not terminate it.

**Why this is simpler:** EC2 stop/start preserves the instance ID and attached EBS volumes. We do not need an ASG, lifecycle hooks, SQS notifications, or Lambda-driven EBS detach/reattach workflows for the application tier. The ALB target is unavailable while the instance is stopped; startup orchestration must wait for a healthy target before announcing availability.

## Other implementation decisions still pending

- Exact application instance type and approved AMI ID.
- Application persistent EBS volume size, filesystem and mount path.
- Whether the temporary ALB is created/destroyed daily or retained to reduce startup delay/cost.
- NAT Gateway overnight lifecycle and cost.
- RDS stop/start orchestration, including its seven-day automatic restart behavior.
- First-boot-only filesystem creation and safe UUID-based mounts for MongoDB EBS.
- Recovery behavior if the application EC2 instance or its EBS volume becomes unhealthy.

## Change control

- Do not modify application source or rebuild existing images.
- Do not use Secrets Manager; use the agreed private S3 environment-file pattern.
- Never commit real credentials.
- Never run a daily full Terraform destroy.
- Keep persistent foundation/data and temporary ALB resources in separate Terraform state boundaries.
- Daily application shutdown means stop the existing application EC2 instance, not ASG scale-in, termination, or replacement.
- A decision is complete only after implementation and verification.
