data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "state_kms" {
  #checkov:skip=CKV_AWS_109: Terraform state CMK uses account-root key administration so IAM can delegate state backend key usage.
  #checkov:skip=CKV_AWS_111: Terraform state CMK account-root key administration intentionally uses kms:* in the key policy.
  #checkov:skip=CKV_AWS_356: Terraform state CMK administration is restricted to the current AWS account root principal.

  count = var.enable_state_backend ? 1 : 0

  statement {
    sid    = "EnableRootPermissions"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }

    actions   = ["kms:*"]
    resources = ["*"]
  }
}

resource "aws_kms_key" "state" {
  count = var.enable_state_backend ? 1 : 0

  description             = "Terraform remote state KMS key for ${var.project}"
  deletion_window_in_days = 30
  enable_key_rotation     = true
  policy                  = data.aws_iam_policy_document.state_kms[0].json

  tags = merge(local.tags, {
    Name = "${var.project}-terraform-state"
  })
}

resource "aws_kms_alias" "state" {
  count = var.enable_state_backend ? 1 : 0

  name          = "alias/${var.project}-terraform-state"
  target_key_id = aws_kms_key.state[0].key_id
}

resource "aws_s3_bucket" "state" {
  #checkov:skip=CKV_AWS_18: Terraform state access logging needs a separate account-level logging bucket; avoid circular bootstrap complexity in this reusable stack.
  #checkov:skip=CKV_AWS_21: Versioning is managed by aws_s3_bucket_versioning.state.
  #checkov:skip=CKV_AWS_144: Cross-region replication is optional for single-region or sandbox accounts.
  #checkov:skip=CKV_AWS_145: KMS encryption is managed by aws_s3_bucket_server_side_encryption_configuration.state.
  #checkov:skip=CKV2_AWS_6: Public access block is managed by aws_s3_bucket_public_access_block.state.
  #checkov:skip=CKV2_AWS_61: Lifecycle configuration is managed by aws_s3_bucket_lifecycle_configuration.state.
  #checkov:skip=CKV2_AWS_62: State changes are audited through Terraform runs and optional CloudTrail data events.

  count = var.enable_state_backend ? 1 : 0

  bucket        = var.state_bucket_name
  force_destroy = var.force_destroy_state_bucket

  tags = merge(local.tags, {
    Name = var.state_bucket_name
  })
}

resource "aws_s3_bucket_public_access_block" "state" {
  count = var.enable_state_backend ? 1 : 0

  bucket                  = aws_s3_bucket.state[0].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "state" {
  count = var.enable_state_backend ? 1 : 0

  bucket = aws_s3_bucket.state[0].id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  count = var.enable_state_backend ? 1 : 0

  bucket = aws_s3_bucket.state[0].id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = aws_kms_key.state[0].arn
      sse_algorithm     = "aws:kms"
    }
  }
}

resource "aws_s3_bucket_ownership_controls" "state" {
  count = var.enable_state_backend ? 1 : 0

  bucket = aws_s3_bucket.state[0].id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "state" {
  count = var.enable_state_backend ? 1 : 0

  bucket = aws_s3_bucket.state[0].id

  rule {
    id     = "retain-noncurrent-state-versions"
    status = "Enabled"

    filter {
      prefix = ""
    }

    noncurrent_version_expiration {
      noncurrent_days = var.noncurrent_state_version_retention_days
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

data "aws_iam_policy_document" "state" {
  count = var.enable_state_backend ? 1 : 0

  dynamic "statement" {
    for_each = length(var.allowed_principal_arns) > 0 ? [1] : []

    content {
      sid    = "AllowTerraformStateAccess"
      effect = "Allow"

      principals {
        type        = "AWS"
        identifiers = var.allowed_principal_arns
      }

      actions = [
        "s3:GetObject",
        "s3:PutObject",
        "s3:DeleteObject",
        "s3:ListBucket"
      ]

      resources = [
        aws_s3_bucket.state[0].arn,
        "${aws_s3_bucket.state[0].arn}/*"
      ]
    }
  }

  statement {
    sid    = "DenyInsecureTransport"
    effect = "Deny"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions = ["s3:*"]

    resources = [
      aws_s3_bucket.state[0].arn,
      "${aws_s3_bucket.state[0].arn}/*"
    ]

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "state" {
  count = var.enable_state_backend ? 1 : 0

  bucket = aws_s3_bucket.state[0].id
  policy = data.aws_iam_policy_document.state[0].json
}
