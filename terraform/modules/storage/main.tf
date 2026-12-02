resource "aws_ebs_volume" "data" {
  availability_zone = var.availability_zone
  size              = var.volume_size
  type              = var.volume_type
  encrypted         = true
  kms_key_id        = var.kms_key_id

  tags = merge(var.tags, {
    Name             = "${var.name_prefix}-data"
    Tier             = "data"
    DataRole         = "persistent-data"
    AvailabilityZone = var.availability_zone
    ManagedBy        = "Terraform"
  })

  lifecycle {
    prevent_destroy = false
  }
}

# Attach the persistent data volume once. EC2 stop/start preserves the
# attachment; no daily detach/attach operation is required.
resource "aws_volume_attachment" "data" {
  device_name = var.device_name
  volume_id   = aws_ebs_volume.data.id
  instance_id = var.instance_id
}
