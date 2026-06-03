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

locals {
  kubernetes_exec_args = concat(
    [
      "eks",
      "get-token",
      "--cluster-name",
      var.cluster_name,
      "--region",
      var.aws_region
    ],
    var.kubernetes_auth_role_arn != null ? ["--role-arn", var.kubernetes_auth_role_arn] : []
  )
}

provider "kubernetes" {
  host                   = coalesce(var.kubernetes_api_endpoint_override, data.aws_eks_cluster.this.endpoint)
  cluster_ca_certificate = var.kubernetes_api_skip_tls_verify ? null : base64decode(data.aws_eks_cluster.this.certificate_authority[0].data)
  insecure               = var.kubernetes_api_skip_tls_verify

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = local.kubernetes_exec_args
  }
}

provider "helm" {
  kubernetes = {
    host                   = coalesce(var.kubernetes_api_endpoint_override, data.aws_eks_cluster.this.endpoint)
    cluster_ca_certificate = var.kubernetes_api_skip_tls_verify ? null : base64decode(data.aws_eks_cluster.this.certificate_authority[0].data)
    insecure               = var.kubernetes_api_skip_tls_verify

    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = local.kubernetes_exec_args
    }
  }
}
