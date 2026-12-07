terraform {
  required_version = ">= 1.17"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.6"
    }
  }
}

provider "kubernetes" {
  config_path    = pathexpand("~/.kube/config")
  config_context = "kind-inventory"
}

resource "kubernetes_namespace_v1" "demo" {
  metadata {
    name = "terraform-demo"
    labels = {
      "managed-by" = "terraform"
    }
  }
}