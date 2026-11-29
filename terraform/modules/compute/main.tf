resource "aws_instance" "app" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.private_subnet_id
  vpc_security_group_ids      = [var.app_security_group_id]
  iam_instance_profile        = var.instance_profile_name
  user_data                   = file("${path.module}/user_data.sh")
  user_data_replace_on_change = true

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
    volume_type           = var.root_volume_type
    encrypted             = true
    delete_on_termination = true
  }

  # Daily shutdown is a stop/start operation. A guest OS shutdown must not
  # terminate this instance.
  instance_initiated_shutdown_behavior = "stop"

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-app"
    Tier = "application"
    Lifecycle = "persistent-stop-start"
  })

  volume_tags = merge(var.tags, {
    Name       = "${var.name_prefix}-app-root"
    Tier       = "application"
    VolumeRole = "disposable-root"
  })

  lifecycle {
    prevent_destroy = true
  }
}
