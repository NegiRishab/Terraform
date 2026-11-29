# The foundation root owns the VPC, subnets, security groups and two
# persistent application EC2 instances. This root owns only the data tier.
data "terraform_remote_state" "foundation" {
  backend = "s3"

  config = {
    bucket = var.state_bucket_name
    key    = "foundation/terraform.tfstate"
    region = var.aws_region
    encrypt = true
  }
}

module "database_compute" {
  source = "../../modules/database-compute"

  name_prefix                = var.name_prefix
  ami_id                     = var.database_ami_id
  instance_type              = var.database_instance_type
  private_subnet_id          = data.terraform_remote_state.foundation.outputs.private_subnet_ids[0]
  database_security_group_id = data.terraform_remote_state.foundation.outputs.database_security_group_id
  instance_profile_name      = data.terraform_remote_state.foundation.outputs.database_instance_profile_name
  root_volume_size           = var.database_root_volume_size

  tags = {
    Lifecycle = "persistent-stop-start"
    DataRole  = "mongodb-and-redis-host"
  }
}

# Exactly one additional encrypted EBS volume is dedicated to MongoDB.
# Redis remains disposable and has no data volume.
module "mongodb_storage" {
  source = "../../modules/storage"

  name_prefix       = "${var.name_prefix}-mongodb"
  availability_zone = module.database_compute.availability_zone
  instance_id       = module.database_compute.instance_id
  volume_size       = var.mongodb_data_volume_size
  device_name       = "/dev/sdf"

  tags = {
    Lifecycle = "persistent"
    DataRole  = "mongodb-only"
    MountPath = "/data/mongodb"
  }
}

module "postgres" {
  source = "../../modules/rds-postgres"

  name_prefix            = var.name_prefix
  private_subnet_ids     = data.terraform_remote_state.foundation.outputs.private_subnet_ids
  rds_security_group_id  = data.terraform_remote_state.foundation.outputs.rds_security_group_id
  engine_version         = var.postgres_engine_version
  instance_class         = var.postgres_instance_class
  allocated_storage      = var.postgres_allocated_storage
  max_allocated_storage  = var.postgres_max_allocated_storage
  database_name          = var.postgres_database_name
  master_username        = var.postgres_master_username
  master_password        = var.postgres_master_password
}
