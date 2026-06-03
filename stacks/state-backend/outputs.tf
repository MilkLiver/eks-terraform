output "state_bucket_name" {
  value = try(aws_s3_bucket.state[0].bucket, null)
}

output "state_kms_key_arn" {
  value = try(aws_kms_key.state[0].arn, null)
}

output "core_backend_config" {
  value = var.enable_state_backend ? join("\n", [
    "bucket         = \"${aws_s3_bucket.state[0].bucket}\"",
    "key            = \"eks/dev/core.tfstate\"",
    "region         = \"${var.aws_region}\"",
    "use_lockfile   = true",
    "encrypt        = true",
    "kms_key_id     = \"${aws_kms_key.state[0].arn}\""
  ]) : null
}

output "addons_backend_config" {
  value = var.enable_state_backend ? join("\n", [
    "bucket         = \"${aws_s3_bucket.state[0].bucket}\"",
    "key            = \"eks/dev/addons.tfstate\"",
    "region         = \"${var.aws_region}\"",
    "use_lockfile   = true",
    "encrypt        = true",
    "kms_key_id     = \"${aws_kms_key.state[0].arn}\""
  ]) : null
}
