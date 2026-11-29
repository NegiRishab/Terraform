# Database EC2 module

Creates one persistent private EC2 instance for MongoDB 7 and Redis 7.

- Encrypted root EBS volume for OS and Docker.
- SSM-enabled instance profile; no public IP or public SSH.
- IMDSv2 required and detailed monitoring enabled.
- Shutdown behavior is stop, and Terraform destruction is protected.
- The separate MongoDB data EBS volume is attached by the storage module.
- Initialize and mount the MongoDB data filesystem before starting the database Compose stack.
