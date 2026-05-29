variable "aws_region" {
  description = "AWS region for Terraform state resources."
  type        = string
  default     = "ap-northeast-1"
}

variable "project" {
  description = "Project or organization name used for state resource names."
  type        = string
  default     = "eks-platform"
}

variable "enable_state_backend" {
  description = "Whether to create S3/KMS resources for remote Terraform state."
  type        = bool
  default     = true
}

variable "state_bucket_name" {
  description = "Globally unique S3 bucket name for Terraform state."
  type        = string
}

variable "force_destroy_state_bucket" {
  description = "Whether Terraform can destroy a non-empty state bucket. Keep false for safety."
  type        = bool
  default     = false
}

variable "allowed_principal_arns" {
  description = "Optional IAM principal ARNs allowed to read/write state. Empty means no restrictive bucket policy is created."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Additional tags."
  type        = map(string)
  default     = {}
}
