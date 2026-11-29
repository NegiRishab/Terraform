resource "aws_ebs_volume" "app_data" {
  for_each = toset(var.availability_zones)

  availability_zone = each.value
  size              = var.volume_size
  type              = var.volume_type
  encrypted         = true
  kms_key_id        = var.kms_key_id

  tags = merge(var.tags, {
    Name             = "${var.name_prefix}-app-data-${each.value}"
    Tier             = "application"
    DataRole         = "persistent-app-data"
    AvailabilityZone = each.value
    ManagedBy        = "Terraform"
  })

  lifecycle {
    prevent_destroy = true
  }
}
