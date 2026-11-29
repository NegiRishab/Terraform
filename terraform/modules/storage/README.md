# Persistent application EBS storage module

Creates one encrypted, persistent EBS data volume in the same Availability Zone as the single STAGING application EC2 instance.

## Resources and defaults

- One standalone `aws_ebs_volume`.
- Default size: 30 GiB (configurable).
- Default type: `gp3` (configurable).
- Encryption is always enabled. By default, AWS uses the account's default EBS KMS key; an optional customer-managed KMS key can be supplied.
- Volume is tagged with its role and Availability Zone.
- Terraform lifecycle `prevent_destroy` protects the data volume from accidental destruction through a normal Terraform plan/apply.

## Inputs and outputs

Inputs: `name_prefix`, `availability_zone`, optional `volume_size`, `volume_type`, `kms_key_id` and `tags`.

Outputs: `volume_id`, `volume_arn` and `availability_zone`.

The environment root should create an `aws_volume_attachment` connecting this volume to the application EC2 instance. Keep the instance and volume in the same Availability Zone.

## Lifecycle ownership and safety

The data volume remains attached while the EC2 instance is stopped and started each day. No daily detach/reattach or lifecycle-hook automation is required. The module creates the volume only; the environment root owns its attachment.

The module uses `prevent_destroy` intentionally. Removing or replacing this volume requires an explicit, reviewed data-retention and backup/migration procedure; do not remove the lifecycle guard merely to make a destroy succeed.

This module has not been applied. Creating it in Git does not create AWS resources. Validate and review a plan before any apply.
