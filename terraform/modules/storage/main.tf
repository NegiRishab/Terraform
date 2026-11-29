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
