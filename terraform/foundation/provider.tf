provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "DevSync"
      Environment = "STAGING"
      ManagedBy   = "Terraform"
      Stack       = "foundation"
    }
  }
}
