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
