# Terraform backend bootstrap

This directory contains the one-time Terraform configuration that creates the S3 bucket used by the other Terraform configurations.

## Design

- Region: `ap-southeast-2` (Sydney).
- Candidate bucket name: `devsync-staging-tfstate-2026-a7f3c9d2`.
- S3 Block Public Access: all four settings enabled.
- Default server-side encryption: SSE-S3 (AES256).
- Versioning: enabled.
- Object ownership: bucket-owner enforced; ACLs disabled.
- Bucket policy: deny requests that do not use TLS.
- Deletion protection: Terraform `prevent_destroy`.

The bucket name must be globally unique. If AWS reports that it is already owned by another account, change `state_bucket_name` in `variables.tf` before applying.

## Prerequisites

1. Terraform CLI version 1.10.0 or newer.
2. AWS CLI credentials configured through an approved AWS credential provider (for example, an IAM Identity Center profile or environment/instance role). Do not put access keys in Terraform files.
3. The caller needs permission to create and configure the S3 bucket and its policy in `ap-southeast-2`.

## Create and verify the bucket

Run these commands from this directory:

```bash
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
```

Review the plan before approving `terraform apply`. The configuration creates only the backend bucket and its security controls; it does not create the VPC or application infrastructure.

After apply, verify the bucket controls in the AWS Console or with the AWS CLI:

```bash
aws s3api get-public-access-block --bucket devsync-staging-tfstate-2026-a7f3c9d2
aws s3api get-bucket-versioning --bucket devsync-staging-tfstate-2026-a7f3c9d2
aws s3api get-bucket-encryption --bucket devsync-staging-tfstate-2026-a7f3c9d2
aws s3api get-bucket-ownership-controls --bucket devsync-staging-tfstate-2026-a7f3c9d2
```

Use the actual bucket name if the candidate had to be changed.

## Bootstrap state handling

This bootstrap configuration intentionally starts with local Terraform state because the remote bucket does not exist before the first apply. Keep its state file and backup in a secure location; never commit them. The bootstrap state is not stored inside the bucket it creates.

The main infrastructure state will use the created bucket with native S3 lock-file support (`use_lockfile = true`, Terraform 1.10+). State, application configuration and runtime metadata will use distinct object prefixes and narrowly scoped IAM access.

Do not routinely destroy this bucket. It is foundational to all subsequent Terraform operations.
