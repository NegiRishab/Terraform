# Read stable foundation resources and the two persistent app EC2 IDs.
data "terraform_remote_state" "foundation" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket_name
    key     = "foundation/terraform.tfstate"
    region  = var.aws_region
    encrypt = true
  }
}

module "alb" {
  source = "../../modules/alb"

  name_prefix           = var.name_prefix
  vpc_id                = data.terraform_remote_state.foundation.outputs.vpc_id
  public_subnet_ids     = data.terraform_remote_state.foundation.outputs.public_subnet_ids
  alb_security_group_id = data.terraform_remote_state.foundation.outputs.alb_security_group_id
  target_instance_ids   = data.terraform_remote_state.foundation.outputs.app_instance_ids
  target_port           = 8080
  health_check_path     = var.health_check_path
  health_check_matcher  = var.health_check_matcher
}
