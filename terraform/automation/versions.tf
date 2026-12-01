terraform {
  required_version = ">= 1.10.0"

  backend "s3" {
    bucket       = "devsync-staging-tfstate-2026-a7f3c9d2"
    key          = "automation/terraform.tfstate"
    region       = "ap-southeast-2"
    encrypt      = true
    use_lockfile = true
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }

    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.7"
    }
  }
}
