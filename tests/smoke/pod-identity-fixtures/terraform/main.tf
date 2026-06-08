data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

locals {
  parameter_role_name   = "${local.name}-parameter-reader-smoke"
  service_role_name     = "${local.name}-service-role-smoke"
  parameter_arn         = "arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter${var.parameter_name}"
  parameter_path_prefix = trimsuffix(var.parameter_name, "/")
}

data "aws_iam_policy_document" "ssm_smoke_kms" {
  #checkov:skip=CKV_AWS_109: Smoke-test CMK uses account-root key administration so IAM can delegate least-privilege key usage.
  #checkov:skip=CKV_AWS_111: Smoke-test CMK account-root key administration intentionally uses kms:* in the key policy.
  #checkov:skip=CKV_AWS_356: Smoke-test CMK administration is restricted to the current AWS account root principal.

  statement {
    sid    = "EnableRootPermissions"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:root"]
    }

    actions   = ["kms:*"]
    resources = ["*"]
  }
}

resource "aws_kms_key" "ssm_smoke" {
  description             = "Temporary SSM Parameter Store smoke-test key for ${local.name}"
  deletion_window_in_days = var.ssm_kms_key_deletion_window_in_days
  enable_key_rotation     = true
  policy                  = data.aws_iam_policy_document.ssm_smoke_kms.json

  tags = merge(local.tags, {
    Name = "${local.name}-ssm-smoke"
  })
}

resource "aws_kms_alias" "ssm_smoke" {
  name          = "alias/${local.name}-ssm-smoke"
  target_key_id = aws_kms_key.ssm_smoke.key_id
}

resource "aws_ssm_parameter" "smoke" {
  name        = var.parameter_name
  description = "Temporary EKS Pod Identity Parameter Store smoke test value."
  type        = "SecureString"
  value       = var.parameter_value
  key_id      = aws_kms_key.ssm_smoke.arn

  tags = merge(local.tags, {
    Name = var.parameter_name
  })
}

resource "kubernetes_namespace_v1" "parameter" {
  metadata {
    name = var.parameter_namespace
    labels = {
      "eks-platform/smoke-test" = "parameter-store"
    }
  }
}

resource "kubernetes_service_account_v1" "parameter" {
  metadata {
    name      = var.parameter_service_account_name
    namespace = kubernetes_namespace_v1.parameter.metadata[0].name
    labels = {
      "eks-platform/smoke-test" = "parameter-store"
    }
  }
}

resource "kubernetes_namespace_v1" "service_role" {
  metadata {
    name = var.service_role_namespace
    labels = {
      "eks-platform/smoke-test" = "pod-identity-role"
    }
  }
}

resource "kubernetes_service_account_v1" "service_role" {
  metadata {
    name      = var.service_role_service_account_name
    namespace = kubernetes_namespace_v1.service_role.metadata[0].name
    labels = {
      "eks-platform/smoke-test" = "pod-identity-role"
    }
  }
}

data "aws_iam_policy_document" "pod_identity_trust" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }

    actions = [
      "sts:AssumeRole",
      "sts:TagSession"
    ]
  }
}

resource "aws_iam_role" "parameter" {
  name               = local.parameter_role_name
  description        = "Temporary role for the Parameter Store Pod Identity smoke test."
  assume_role_policy = data.aws_iam_policy_document.pod_identity_trust.json

  tags = merge(local.tags, {
    Name                       = local.parameter_role_name
    "eks-platform/role-scope"  = "parameter-store-smoke"
    "eks-platform/clusterName" = var.cluster_name
  })
}

data "aws_iam_policy_document" "parameter_reader" {
  statement {
    sid    = "ReadOnlySmokeParameter"
    effect = "Allow"
    actions = [
      "ssm:GetParameter",
      "ssm:GetParameters"
    ]
    resources = [local.parameter_arn]
  }

  statement {
    sid       = "DecryptSmokeParameter"
    effect    = "Allow"
    actions   = ["kms:Decrypt"]
    resources = [aws_kms_key.ssm_smoke.arn]
  }

  statement {
    sid    = "ReadOnlySmokeParameterPath"
    effect = "Allow"
    actions = [
      "ssm:GetParametersByPath"
    ]
    resources = [
      "arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter${local.parameter_path_prefix}/*"
    ]
  }
}

resource "aws_iam_policy" "parameter_reader" {
  name        = "${local.parameter_role_name}-policy"
  description = "Read only the temporary Parameter Store smoke test value."
  policy      = data.aws_iam_policy_document.parameter_reader.json

  tags = local.tags
}

resource "aws_iam_role_policy_attachment" "parameter_reader" {
  role       = aws_iam_role.parameter.name
  policy_arn = aws_iam_policy.parameter_reader.arn
}

resource "aws_eks_pod_identity_association" "parameter" {
  cluster_name    = var.cluster_name
  namespace       = kubernetes_namespace_v1.parameter.metadata[0].name
  service_account = kubernetes_service_account_v1.parameter.metadata[0].name
  role_arn        = aws_iam_role.parameter.arn

  tags = local.tags

  depends_on = [aws_iam_role_policy_attachment.parameter_reader]
}

resource "aws_iam_role" "service_role" {
  name               = local.service_role_name
  description        = "Temporary role for the service-specific Pod Identity smoke test."
  assume_role_policy = data.aws_iam_policy_document.pod_identity_trust.json

  tags = merge(local.tags, {
    Name                       = local.service_role_name
    "eks-platform/role-scope"  = "service-specific-smoke"
    "eks-platform/clusterName" = var.cluster_name
  })
}

data "aws_iam_policy_document" "service_role" {
  #checkov:skip=CKV_AWS_111: CloudWatch ListMetrics/GetMetricData require wildcard resources; this temporary smoke-test policy only grants read-only metric discovery.
  #checkov:skip=CKV_AWS_356: CloudWatch metrics read actions do not support resource-level scoping and are limited to read-only smoke-test validation.

  statement {
    sid    = "AllowCloudWatchMetricsReadForSmokeTest"
    effect = "Allow"
    actions = [
      "cloudwatch:GetMetricData",
      "cloudwatch:ListMetrics"
    ]
    resources = ["*"]
  }
}

resource "aws_iam_policy" "service_role" {
  name        = "${local.service_role_name}-policy"
  description = "Temporary service-specific AWS permission for Pod Identity smoke testing."
  policy      = data.aws_iam_policy_document.service_role.json

  tags = local.tags
}

resource "aws_iam_role_policy_attachment" "service_role" {
  role       = aws_iam_role.service_role.name
  policy_arn = aws_iam_policy.service_role.arn
}

resource "aws_eks_pod_identity_association" "service_role" {
  cluster_name    = var.cluster_name
  namespace       = kubernetes_namespace_v1.service_role.metadata[0].name
  service_account = kubernetes_service_account_v1.service_role.metadata[0].name
  role_arn        = aws_iam_role.service_role.arn

  tags = local.tags

  depends_on = [aws_iam_role_policy_attachment.service_role]
}
