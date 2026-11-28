# Architecture decisions

## Locked decisions

| Topic | Decision |
|---|---|
| Region / scope | `ap-southeast-2` (Sydney), STAGING |
| Application source and images | Frozen; no source changes, rebuilds, or image-tag changes |
| Application compute | EC2 Auto Scaling Group (ASG) |
| Daily app lifecycle | ASG desired capacity scales up in the morning and to zero in the evening |
| App instance lifecycle | Application EC2 instances are terminated daily; new instances launch next morning |
| App persistent storage | Detach persistent EBS data volumes before termination; reattach them to replacement instances |
| App deployment | Docker Compose with existing images |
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

## ASG and persistent EBS lifecycle

### Morning scale-out
1. Set ASG desired capacity to the required number.
2. ASG launches fresh EC2 instances in the configured private subnets.
3. A launch lifecycle hook pauses instance launch completion.
4. Lambda identifies the instance Availability Zone and attaches the matching preserved EBS data volume.
5. Mount the volume, retrieve the current app environment from S3 through SSM, and start deployment.
6. Complete the lifecycle action; instance becomes InService and registers with the ALB.

### Evening scale-in
1. Drain application traffic and stop Compose services.
2. ASG desired capacity is set to zero.
3. A termination lifecycle hook pauses termination.
4. Lambda detaches the persistent EBS data volume and verifies it is available.
5. Complete the lifecycle action; ASG terminates the EC2 instance.
6. The EBS data volume remains available for the next launch.

**Important storage/AZ constraint:** EBS volumes are AZ-scoped. Maintain a persistent volume per application AZ and ensure a replacement instance attaches only the volume in its own AZ. ASG placement and AZ rebalance behavior must be designed so a volume is never attached across AZs. Root volumes are disposable; anything that must survive daily termination belongs on the persistent data volume or in durable AWS storage.

Do not rely on ASG termination alone to preserve attached EBS volumes. Configure explicit lifecycle hooks and volume-detach automation, and test failure/timeout paths before enabling the daily schedule.

## Other implementation decisions still pending

- NAT Gateway overnight lifecycle and cost.
- Exact ASG desired/min/max capacity and instance type.
- Persistent app EBS volume size, mount path, encryption and AZ mapping.
- Lifecycle-hook failure handling and recovery if detach/attach fails.
- RDS stop/start orchestration, including its seven-day automatic restart behavior.
- First-boot-only filesystem creation and safe UUID-based mounts for MongoDB EBS.

## Change control

- Do not modify application source or rebuild existing images.
- Do not use Secrets Manager; use the agreed private S3 environment-file pattern.
- Never commit real credentials.
- Never run a daily full Terraform destroy.
- Keep persistent foundation/data and temporary ALB resources in separate Terraform state boundaries.
- Daily application shutdown means ASG scale-in to zero after persistent EBS volumes are safely detached; it does not mean preserving the EC2 instance.
- A decision is complete only after implementation and verification.
