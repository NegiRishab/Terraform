# EC2 IAM module

Creates separate IAM roles and instance profiles for the persistent application and database EC2 tiers.

## Application role

- Trusts the EC2 service through an assume-role policy.
- Attaches the AWS-managed `AmazonSSMManagedInstanceCore` policy for Systems Manager.
- Allows only `s3:GetObject` for objects under the configured application-config prefix.
- Does not grant bucket listing, object writes, Terraform state access, or general S3 read access.

## Database role

- Trusts the EC2 service through an assume-role policy.
- Attaches `AmazonSSMManagedInstanceCore`.
- Receives no S3 permissions.

## Instance profiles

The application profile is shared by the two persistent application EC2 instances. The database profile is intended for the separate persistent database EC2 instance.

This module creates IAM resources only. It does not create or modify EC2 instances, S3 buckets, or application configuration objects.
