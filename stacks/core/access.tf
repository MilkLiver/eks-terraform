data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  cluster_admin_role_name               = coalesce(var.cluster_admin_role_name, "${local.name}-cluster-admin")
  cluster_arn                           = "arn:aws:eks:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:cluster/${local.name}"
  cluster_admin_role_arn                = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${local.cluster_admin_role_name}"
  cluster_admin_role_arns               = var.create_cluster_admin_role ? [local.cluster_admin_role_arn] : []
  bastion_role_arn                      = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${local.name}-ssm-bastion"
  bastion_kubernetes_operator_role_name = coalesce(var.bastion_kubernetes_operator_role_name, "${local.name}-bastion-eks-operator")
  bastion_kubernetes_operator_role_arn  = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${local.bastion_kubernetes_operator_role_name}"
  bastion_cluster_admin_role_arns = var.enable_ssm_bastion && var.enable_bastion_cluster_admin_access ? [
    local.bastion_kubernetes_operator_role_arn
  ] : []
  cluster_admin_principal_arns = distinct(concat(
    var.cluster_admin_principal_arns,
    local.cluster_admin_role_arns,
    local.bastion_cluster_admin_role_arns
  ))
}

data "aws_iam_policy_document" "bastion_kubernetes_operator_assume_role" {
  count = var.enable_ssm_bastion && var.enable_bastion_cluster_admin_access ? 1 : 0

  statement {
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = [local.bastion_role_arn]
    }

    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "bastion_kubernetes_operator" {
  count = var.enable_ssm_bastion && var.enable_bastion_cluster_admin_access ? 1 : 0

  name        = local.bastion_kubernetes_operator_role_name
  description = "Role assumed by the private SSM bastion for kubectl access to ${local.name}."

  assume_role_policy = data.aws_iam_policy_document.bastion_kubernetes_operator_assume_role[0].json

  tags = merge(local.tags, {
    Name                       = local.bastion_kubernetes_operator_role_name
    "eks-platform/role-scope"  = "bastion-kubernetes-operator"
    "eks-platform/clusterName" = local.name
  })

  depends_on = [module.network]
}

data "aws_iam_policy_document" "bastion_assume_kubernetes_operator" {
  count = var.enable_ssm_bastion && var.enable_bastion_cluster_admin_access ? 1 : 0

  statement {
    effect    = "Allow"
    actions   = ["sts:AssumeRole"]
    resources = [aws_iam_role.bastion_kubernetes_operator[0].arn]
  }
}

resource "aws_iam_role_policy" "bastion_assume_kubernetes_operator" {
  count = var.enable_ssm_bastion && var.enable_bastion_cluster_admin_access ? 1 : 0

  name   = "${local.name}-ssm-bastion-assume-eks-operator"
  role   = "${local.name}-ssm-bastion"
  policy = data.aws_iam_policy_document.bastion_assume_kubernetes_operator[0].json

  depends_on = [
    module.network,
    aws_iam_role.bastion_kubernetes_operator
  ]
}

resource "terraform_data" "cluster_admin_access_guard" {
  input = local.cluster_admin_principal_arns

  lifecycle {
    precondition {
      condition     = length(local.cluster_admin_principal_arns) > 0
      error_message = "Configure at least one EKS cluster admin principal, either through cluster_admin_principal_arns or by enabling create_cluster_admin_role."
    }

    precondition {
      condition     = !var.create_cluster_admin_role || length(var.cluster_admin_role_trusted_principal_arns) > 0
      error_message = "cluster_admin_role_trusted_principal_arns is required when create_cluster_admin_role is true."
    }
  }
}

data "aws_iam_policy_document" "cluster_admin_assume_role" {
  count = var.create_cluster_admin_role ? 1 : 0

  statement {
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = var.cluster_admin_role_trusted_principal_arns
    }

    actions = ["sts:AssumeRole"]
  }
}

data "aws_iam_policy_document" "cluster_admin_describe_cluster" {
  count = var.create_cluster_admin_role ? 1 : 0

  statement {
    effect = "Allow"
    actions = [
      "eks:DescribeCluster"
    ]
    resources = [
      local.cluster_arn
    ]
  }
}

resource "aws_iam_role" "cluster_admin" {
  count = var.create_cluster_admin_role ? 1 : 0

  name               = local.cluster_admin_role_name
  description        = "EKS Kubernetes admin role for ${local.name}. Assume this role for kubectl, Helm, and Kubernetes-provider Terraform access."
  assume_role_policy = data.aws_iam_policy_document.cluster_admin_assume_role[0].json

  tags = merge(local.tags, {
    Name                       = local.cluster_admin_role_name
    "eks-platform/role-scope"  = "kubernetes-admin"
    "eks-platform/clusterName" = local.name
  })
}

resource "aws_iam_role_policy" "cluster_admin_describe_cluster" {
  count = var.create_cluster_admin_role ? 1 : 0

  name   = "${local.cluster_admin_role_name}-describe-cluster"
  role   = aws_iam_role.cluster_admin[0].id
  policy = data.aws_iam_policy_document.cluster_admin_describe_cluster[0].json
}
