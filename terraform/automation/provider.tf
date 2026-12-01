provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "DevSync"
      Environment = "STAGING"
      ManagedBy   = "Terraform"
      Stack       = "automation"
    }
  }
}

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}
