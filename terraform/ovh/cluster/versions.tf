terraform {
  required_version = ">= 1.10.0"

  required_providers {
    ovh = {
      source  = "ovh/ovh"
      version = "~> 2.27"
    }
  }

  # State lives in OVH Object Storage (S3-compatible). Credentials come from
  # AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY, never from this file.
  backend "s3" {
    bucket = "gtlab-tfstate-49b14591"
    key    = "production/cluster.tfstate"
    region = "waw"

    endpoints = {
      s3 = "https://s3.waw.io.cloud.ovh.net"
    }

    use_path_style              = true
    skip_credentials_validation = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true
  }
}

# Credentials come from OVH_ENDPOINT, OVH_APPLICATION_KEY,
# OVH_APPLICATION_SECRET and OVH_CONSUMER_KEY.
provider "ovh" {}
