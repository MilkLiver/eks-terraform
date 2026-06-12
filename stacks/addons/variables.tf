variable "aws_region" {
  type        = string
  description = "AWS region."
  default     = "ap-northeast-1"
}

variable "project" {
  type        = string
  description = "Project name."
  default     = "eks-platform"
}

variable "project_id" {
  type        = string
  description = "Optional project identifier applied to AWS resources as the ProjectId tag."
  default     = null
}

variable "environment" {
  type        = string
  description = "Environment name."
  default     = "dev"
}

variable "cluster_name" {
  type        = string
  description = "EKS cluster name from core output."
}

variable "vpc_id" {
  type        = string
  description = "VPC ID from core output."
}

variable "cluster_oidc_provider_arn" {
  type        = string
  description = "OIDC provider ARN from core output."
}

variable "cluster_oidc_provider_url" {
  type        = string
  description = "OIDC provider URL from core output."
}

variable "efs_file_system_id" {
  type        = string
  description = "EFS file system ID from core output."
}

variable "kubernetes_api_endpoint_override" {
  type        = string
  description = "Optional Kubernetes API endpoint override for private endpoint access through a local tunnel."
  default     = null
}

variable "kubernetes_api_skip_tls_verify" {
  type        = bool
  description = "Whether to skip Kubernetes API TLS verification for local private-endpoint tunnel validation."
  default     = false
}

variable "kubernetes_auth_role_arn" {
  type        = string
  description = "Optional IAM role ARN used by aws eks get-token for Kubernetes and Helm provider authentication."
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Additional AWS tags. Reserved keys are managed by the stack and must not be set here: Project, ProjectId, Environment, ManagedBy."
  default     = {}

  validation {
    condition = length(setintersection(
      keys(var.tags),
      ["Project", "ProjectId", "Environment", "ManagedBy"]
    )) == 0
    error_message = "tags must not include reserved keys: Project, ProjectId, Environment, ManagedBy."
  }
}
