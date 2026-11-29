module "networking" {
  source = "../modules/networking"

  name_prefix               = var.name_prefix
  vpc_cidr                  = var.vpc_cidr
  availability_zones        = var.availability_zones
  public_subnet_cidrs       = var.public_subnet_cidrs
  private_subnet_cidrs      = var.private_subnet_cidrs
  enable_single_nat_gateway = var.enable_single_nat_gateway
}

module "security_groups" {
  source = "../modules/security-groups"

  name_prefix = var.name_prefix
  vpc_id      = module.networking.vpc_id
}

# Separate least-privilege roles for the application and database EC2 tiers.
module "iam" {
  source = "../modules/iam"

  name_prefix            = var.name_prefix
  app_config_bucket_name  = var.app_config_bucket_name
  app_config_prefix       = var.app_config_prefix
}

# One persistent application EC2 instance in each private subnet/AZ.
# Each instance uses its encrypted root EBS volume; no additional app data
# volume is needed. Daily lifecycle is stop/start, never termination.
module "app" {
  count  = length(module.networking.private_subnet_ids)
  source = "../modules/compute"

  name_prefix           = "${var.name_prefix}-${count.index + 1}"
  ami_id                = var.app_ami_id
  instance_type         = var.app_instance_type
  instance_profile_name = module.iam.app_instance_profile_name
  app_security_group_id = module.security_groups.app_security_group_id
  private_subnet_id     = module.networking.private_subnet_ids[count.index]

  tags = {
    AvailabilityZone = module.networking.availability_zones[count.index]
    Lifecycle        = "persistent-stop-start"
  }
}
