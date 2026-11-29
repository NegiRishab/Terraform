# Security Groups Module

Creates the network security boundaries for the DevSync STAGING stack.

## Traffic model

- Internet clients -> ALB: TCP 80 and 443.
- ALB -> application EC2: TCP 8080, using the ALB security group as the source.
- Application EC2 -> database EC2: TCP 27017 (MongoDB) and 6379 (Redis).
- Application EC2 -> RDS PostgreSQL: TCP 5432.
- No inbound SSH rule is created. EC2 administration is intended to use AWS Systems Manager Session Manager.

The module accepts the VPC ID from the networking module and exports each security group ID for downstream modules such as ALB, compute and database.

Outbound rules currently allow all IPv4 destinations so instances can reach dependencies, updates and AWS APIs through the configured network paths. They can be narrowed after all required egress destinations are established.
