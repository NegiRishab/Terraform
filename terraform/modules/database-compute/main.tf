resource "aws_instance" "database" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.private_subnet_id
  vpc_security_group_ids      = [var.database_security_group_id]
  iam_instance_profile        = var.instance_profile_name
  user_data                   = file("${path.module}/user_data.sh")
  user_data_replace_on_change = false

  associate_public_ip_address = false
  ebs_optimized               = true
  monitoring                  = true

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "enabled"
  }

  root_block_device {
    volume_size           = var.root_volume_size
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  instance_initiated_shutdown_behavior = "stop"

  tags = merge(var.tags, {
    Name      = "${var.name_prefix}-database"
    Tier      = "data"
    Lifecycle = "persistent-stop-start"
  })

  volume_tags = merge(var.tags, {
    Name       = "${var.name_prefix}-database-root"
    Tier       = "data"
    VolumeRole = "database-root"
  })

  lifecycle {
    prevent_destroy = false
  }
}
