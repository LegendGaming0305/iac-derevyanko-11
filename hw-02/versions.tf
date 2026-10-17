terraform {
  required_version = ">= 1.8"

  required_providers {
    cloudru = {
      source  = "cloudru/cloud"
      version = "~> 2.1.4"
    }
  }
}

provider "cloudru" {}
