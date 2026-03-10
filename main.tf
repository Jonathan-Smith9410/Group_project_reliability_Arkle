terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
  backend "s3" {
    bucket       = "arkle-s3-tf-bucket"
    key          = "tfstate"
    region       = "eu-west-2"
    use_lockfile = true
  }
  required_version = ">= 1.10"
}

provider "aws" {
  region = "eu-west-2"
}

