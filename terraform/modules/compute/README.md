# Application compute module

Creates one persistent private EC2 instance for the STAGING application. There is no Auto Scaling Group and no automatic replacement or horizontal scaling.

## Resources

- One EC2 instance using an explicitly supplied Amazon Linux 2023 AMI.
- Encrypted, disposable root EBS volume (deleted only if the instance is intentionally terminated).
- IMDSv2 required; metadata hop limit set to 1.
- Detailed EC2 monitoring enabled.
- Private subnet only; no public IP.
- Instance-initiated shutdown behavior is `stop`.
- Terraform lifecycle `prevent_destroy` protects against accidental instance replacement or deletion.

## Inputs and outputs

The module requires the approved AMI ID, instance type, IAM instance profile, application security group and one private subnet ID. Root volume settings and extra tags are configurable.

Outputs include the EC2 instance ID, private IP and Availability Zone. The temporary ALB Terraform root can use the instance ID to register it in the target group.

The instance profile must be created separately and grant Systems Manager access plus least-privilege read access to the private S3 application configuration object. Do not put credentials in user data.

## Daily lifecycle

- Morning: start the existing EC2 instance, wait for EC2 and SSM readiness, deliver the current protected environment file through SSM, start the existing Docker Compose application, then wait for ALB target health.
- Evening: drain or deregister the target, stop the application containers cleanly, then stop the same EC2 instance.
- Do not terminate and recreate the instance as part of the daily schedule.

Stopping an EC2 instance preserves its instance ID and attached EBS data volumes. Its private IPv4 address is normally retained while stopped, but public IPv4 addresses are released; this design does not assign a public IP. The ALB target must be registered and healthy after startup before sending user traffic.

## Bootstrap behavior

The user data installs and starts Docker, enables the preinstalled SSM Agent, and creates `/opt/devsync`. It does not fetch application configuration or Docker images. SSM deployment automation delivers the protected environment file and deployment files after startup.

## Persistent application data

The module's root volume is disposable and must not hold data that needs to survive instance replacement. A separately managed encrypted EBS data volume is attached to this persistent EC2 instance and remains attached during normal stop/start operations. The storage module owns the data volume; the environment root owns its attachment.

## Safety

- No public IP, SSH key or inbound SSH rule.
- Root EBS is encrypted.
- `prevent_destroy` blocks accidental Terraform destruction of the instance.
- No ASG, lifecycle hooks, daily termination, or EBS detach/reattach automation.
- An intentional instance replacement requires a reviewed migration/backup procedure and explicit removal of the lifecycle guard.
