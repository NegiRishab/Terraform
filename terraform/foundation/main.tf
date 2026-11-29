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

# One persistent application EC2 instance in each private subnet/AZ.
# Instances are stopped and started daily; they are never replaced as part
# of the normal daily lifecycle.
module "app" {
  count  = length(module.networking.private_subnet_ids)
  source = "../modules/compute"

  name_prefix           = "${var.name_prefix}-${count.index + 1}"
  ami_id                = var.app_ami_id
  instance_type         = var.app_instance_type
  instance_profile_name = var.app_instance_profile_name
  app_security_group_id = module.security_groups.app_security_group_id
  private_subnet_id     = module.networking.private_subnet_ids[count.index]

  tags = {
    AvailabilityZone = module.networking.availability_zones[count.index]
    Lifecycle        = "persistent-stop-start"
  }
}

# Each EC2 instance receives its own EBS volume in the same AZ.
# Terraform attaches it once; daily stop/start keeps the attachment intact.
module "app_data" {
  count  = length(module.app)
  source = "../modules/storage"

  name_prefix       = "${var.name_prefix}-${count.index + 1}"
  availability_zone = module.networking.availability_zones[count.index]
  volume_size       = var.app_data_volume_size
  instance_id       = module.app[count.index].instance_id
  device_name       = "/dev/sdf"

  tags = {
    AvailabilityZone = module.networking.availability_zones[count.index]
    Lifecycle        = "persistent-stop-start"
  }
}
