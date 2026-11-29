resource "aws_ebs_volume" "app_data" {
  availability_zone = var.availability_zone
  size              = var.volume_size
  type              = var.volume_type
  encrypted         = true
  kms_key_id        = var.kms_key_id

  tags = merge(var.tags, {
    Name             = "${var.name_prefix}-app-data"
    Tier             = "application"
    DataRole         = "persistent-app-data"
    AvailabilityZone = var.availability_zone
    ManagedBy        = "Terraform"
  })

  lifecycle {
    prevent_destroy = true
  }
}

# This is a one-time Terraform-managed attachment, not a daily detach/attach
# operation. EC2 stop/start preserves the EBS attachment.
resource "aws_volume_attachment" "app_data" {
  device_name = var.device_name
  volume_id   = aws_ebs_volume.app_data.id
  instance_id = var.instance_id
}
