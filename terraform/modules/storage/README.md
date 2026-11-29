# Persistent database EBS storage module

Creates one encrypted, persistent EBS data volume in the same Availability Zone as the database EC2 instance. This volume is intended for MongoDB data only.

## Resources and defaults

- One standalone `aws_ebs_volume`.
- Default size: 30 GiB (configurable).
- Default type: `gp3` (configurable).
- Encryption is always enabled. By default, AWS uses the account's default EBS KMS key; an optional customer-managed KMS key can be supplied.
- Terraform lifecycle `prevent_destroy` protects the data volume from accidental destruction through a normal Terraform plan/apply.
- One `aws_volume_attachment` attaches the volume to the database EC2 instance in the same Availability Zone.

## Inputs and outputs

Inputs: `name_prefix`, `availability_zone`, `instance_id`, optional `device_name`, `volume_size`, `volume_type`, `kms_key_id` and `tags`.

Outputs: `volume_id`, `volume_arn` and `availability_zone`.

The database environment root supplies the database EC2 instance ID and owns the module call. The volume is dedicated to MongoDB and will be mounted at `/data/mongodb` by the database host configuration.

## Lifecycle ownership and safety

The data volume remains attached while the database EC2 instance is stopped and started. No daily detach/reattach automation is required. The module creates and attaches the volume; the database environment root owns the EC2 instance.

Format the filesystem only on first creation, then mount it by UUID. Never run filesystem creation on every boot. Ensure the mount is ready before MongoDB starts.

The module uses `prevent_destroy` intentionally. Removing or replacing this volume requires an explicit, reviewed data-retention and backup/migration procedure; do not remove the lifecycle guard merely to make a destroy succeed.

This module has not been applied. Creating it in Git does not create AWS resources. Validate and review a plan before any apply.
