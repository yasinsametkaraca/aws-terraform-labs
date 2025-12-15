# providers.tf is used to configure the Terraform providers and backend settings.
terraform {

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.26.0"
    }
  }

  backend "s3" {
    bucket         = "yskdev-iac"
    key            = "terraform.tfstate"
    region         = "eu-central-1"
  }
}

provider "aws" {
  region = var.aws_region
}
