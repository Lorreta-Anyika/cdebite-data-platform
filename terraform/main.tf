terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket  = "cdebite-tfstate-lorreta"
    key     = "cdebite/terraform.tfstate"
    region  = "eu-central-1"
    profile = "mine"
  }
}

provider "aws" {
  region  = "eu-central-1"
  profile = "mine"
}

resource "aws_s3_bucket" "raw" {
  bucket = "cdebite-raw-lorreta"
}