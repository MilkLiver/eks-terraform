terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.100"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.37"
    }
  }
}

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

locals {
  parameter_path = trimsuffix(var.parameter_path, "/")
}

resource "aws_iam_role" "this" {
  name = "${var.cluster_name}-${var.namespace}-${var.service_account_name}-ssm"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "pods.eks.amazonaws.com"
      }
      Action = [
        "sts:AssumeRole",
        "sts:TagSession"
      ]
    }]
  })

  tags = var.tags
}

resource "aws_iam_policy" "parameter_reader" {
  name        = "${var.cluster_name}-${var.namespace}-${var.service_account_name}-parameter-reader"
  description = "Read only ${local.parameter_path} Parameter Store values for one EKS service account"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [{
        Sid    = "ReadServiceParameterPath"
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:GetParameters",
          "ssm:GetParametersByPath"
        ]
        Resource = [
          "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:parameter${local.parameter_path}",
          "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:parameter${local.parameter_path}/*"
        ]
      }],
      var.parameter_kms_key_arn == null ? [] : [{
        Sid      = "DecryptServiceParameters"
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = var.parameter_kms_key_arn
        Condition = {
          StringEquals = {
            "kms:ViaService" = "ssm.${data.aws_region.current.name}.amazonaws.com"
          }
        }
      }]
    )
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "parameter_reader" {
  role       = aws_iam_role.this.name
  policy_arn = aws_iam_policy.parameter_reader.arn
}

resource "kubernetes_namespace_v1" "this" {
  metadata {
    name = var.namespace
  }
}

resource "kubernetes_service_account_v1" "this" {
  metadata {
    name      = var.service_account_name
    namespace = kubernetes_namespace_v1.this.metadata[0].name
  }
}

resource "aws_eks_pod_identity_association" "this" {
  cluster_name    = var.cluster_name
  namespace       = kubernetes_namespace_v1.this.metadata[0].name
  service_account = kubernetes_service_account_v1.this.metadata[0].name
  role_arn        = aws_iam_role.this.arn

  depends_on = [aws_iam_role_policy_attachment.parameter_reader]
}
