terraform {
  required_version = ">= 1.10.0"

  required_providers {
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.0"
    }
    # Only so Terraform can delete the old SSH deploy key that is still in
    # the state (replaced by the GitHub App). Remove after that apply.
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }

  # Same bucket as the cluster stack, separate state file.
  backend "s3" {
    bucket = "gtlab-tfstate"
    key    = "production/argocd.tfstate"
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

# The cluster stack (terraform/ovh/cluster) owns the cluster; read its
# kubeconfig from its state instead of from a file on disk.
data "terraform_remote_state" "cluster" {
  backend = "s3"
  config = {
    bucket = "gtlab-tfstate"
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

locals {
  kubeconfig   = yamldecode(data.terraform_remote_state.cluster.outputs.kubeconfig)
  kube_cluster = local.kubeconfig.clusters[0].cluster
  kube_user    = local.kubeconfig.users[0].user
}

provider "helm" {
  kubernetes = {
    host                   = local.kube_cluster.server
    cluster_ca_certificate = base64decode(local.kube_cluster["certificate-authority-data"])
    client_certificate     = base64decode(local.kube_user["client-certificate-data"])
    client_key             = base64decode(local.kube_user["client-key-data"])
  }
}

provider "kubernetes" {
  host                   = local.kube_cluster.server
  cluster_ca_certificate = base64decode(local.kube_cluster["certificate-authority-data"])
  client_certificate     = base64decode(local.kube_user["client-certificate-data"])
  client_key             = base64decode(local.kube_user["client-key-data"])
}
