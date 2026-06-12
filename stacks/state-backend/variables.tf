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

variable "project_id" {
  description = "Optional project identifier applied to AWS resources as the ProjectId tag. Use this for internal project, chargeback, CMDB, or portfolio IDs."
  type        = string
  default     = null
}

variable "environment" {
  description = "Optional environment name applied as the Environment tag for state resources. Leave null when one state backend is shared by multiple environments."
  type        = string
  default     = null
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

variable "noncurrent_state_version_retention_days" {
  description = "Number of days to retain noncurrent Terraform state object versions."
  type        = number
  default     = 365
}

variable "allowed_principal_arns" {
  description = "Optional IAM principal ARNs allowed to read/write state. Empty means no restrictive bucket policy is created."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Additional AWS tags. Reserved keys are managed by the stack and must not be set here: Project, ProjectId, Environment, ManagedBy."
  type        = map(string)
  default     = {}

  validation {
    condition = length(setintersection(
      keys(var.tags),
      ["Project", "ProjectId", "Environment", "ManagedBy"]
    )) == 0
    error_message = "tags must not include reserved keys: Project, ProjectId, Environment, ManagedBy."
  }
}
