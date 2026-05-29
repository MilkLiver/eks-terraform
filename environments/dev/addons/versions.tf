terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.100"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.1"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.37"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.tags
  }
}

data "aws_eks_cluster" "this" {
  name = var.cluster_name
}

data "aws_eks_cluster_auth" "this" {
  name = var.cluster_name
}

provider "kubernetes" {
  host                   = coalesce(var.kubernetes_api_endpoint_override, data.aws_eks_cluster.this.endpoint)
  cluster_ca_certificate = var.kubernetes_api_skip_tls_verify ? null : base64decode(data.aws_eks_cluster.this.certificate_authority[0].data)
  token                  = data.aws_eks_cluster_auth.this.token
  insecure               = var.kubernetes_api_skip_tls_verify
}

provider "helm" {
  kubernetes = {
    host                   = coalesce(var.kubernetes_api_endpoint_override, data.aws_eks_cluster.this.endpoint)
    cluster_ca_certificate = var.kubernetes_api_skip_tls_verify ? null : base64decode(data.aws_eks_cluster.this.certificate_authority[0].data)
    token                  = data.aws_eks_cluster_auth.this.token
    insecure               = var.kubernetes_api_skip_tls_verify
  }
}
