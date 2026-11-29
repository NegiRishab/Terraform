# Persistent application EBS storage module

Creates one encrypted, persistent EBS data volume in each supplied Availability Zone.

## Resources and defaults

- One standalone `aws_ebs_volume` per distinct Availability Zone.
- Default size: 30 GiB per volume (configurable).
- Default type: `gp3` (configurable).
- Encryption is always enabled. By default, AWS uses the account's default EBS KMS key; an optional customer-managed KMS key can be supplied.
- Volumes are tagged with their role and Availability Zone.
- Terraform lifecycle `prevent_destroy` protects these data volumes from accidental destruction through a normal Terraform plan/apply.

## Inputs

- `name_prefix`: resource naming prefix.
- `availability_zones`: at least two distinct AZ names, for example `["ap-southeast-2a", "ap-southeast-2b"]`.
- `volume_size`: GiB per AZ; defaults to 30.
- `volume_type`: defaults to `gp3`.
- `kms_key_id`: optional customer-managed KMS key.
- `tags`: additional tags.

## Outputs

- `volume_ids_by_az`: map of AZ name to EBS volume ID.
- `volume_arns_by_az`: map of AZ name to EBS volume ARN.
- `availability_zones`: sorted AZ names with volumes.

## Lifecycle ownership and safety

This module only creates and owns the persistent volumes. It does **not** attach them to EC2 instances. Application instances are disposable and recreated daily, so Lambda lifecycle automation will later select the volume whose AZ matches the launched instance, attach and mount it, then unmount and detach it before termination.

An EBS volume can only attach to an instance in the same Availability Zone. Never attempt cross-AZ attachment. The lifecycle automation must also prevent two application instances from concurrently using the same filesystem volume.

The module uses `prevent_destroy` intentionally. Removing or replacing these volumes requires an explicit, reviewed data-retention and backup/migration procedure; do not remove the lifecycle guard merely to make a destroy succeed.

This module has not been applied. Creating it in Git does not create AWS resources. Validate and review a plan before any apply.
