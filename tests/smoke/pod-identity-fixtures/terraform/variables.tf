variable "aws_region" {
  description = "AWS region."
  type        = string
  default     = "ap-northeast-1"
}

variable "project" {
  description = "Project name."
  type        = string
  default     = "eks-platform"
}

variable "project_id" {
  description = "Optional project identifier applied to AWS smoke-test resources as the ProjectId tag."
  type        = string
  default     = null
}

variable "environment" {
  description = "Environment name."
  type        = string
  default     = "dev"
}

variable "cluster_name" {
  description = "EKS cluster name."
  type        = string
}

variable "kubernetes_api_endpoint_override" {
  description = "Optional Kubernetes API endpoint override, for example an SSM local port-forward URL."
  type        = string
  default     = null
}

variable "kubernetes_api_skip_tls_verify" {
  description = "Skip TLS verification for the Kubernetes provider. Use only with a local SSM port-forward endpoint."
  type        = bool
  default     = false
}

variable "kubernetes_auth_role_arn" {
  description = "Optional IAM role ARN used by the Kubernetes provider exec token command."
  type        = string
  default     = null
}

variable "parameter_name" {
  description = "SSM Parameter Store name used by the parameter smoke test."
  type        = string
  default     = "/eks-platform/dev/smoke/parameter-store"
}

variable "parameter_value" {
  description = "Non-sensitive smoke test value written to Parameter Store."
  type        = string
  default     = "parameter-store-smoke-value"
}

variable "ssm_kms_key_deletion_window_in_days" {
  description = "KMS key deletion window in days for the temporary SSM Parameter Store smoke-test key."
  type        = number
  default     = 30
}

variable "parameter_namespace" {
  description = "Kubernetes namespace for the Parameter Store smoke test."
  type        = string
  default     = "parameter-store-smoke-test"
}

variable "parameter_service_account_name" {
  description = "Service account allowed to read the smoke test Parameter Store value."
  type        = string
  default     = "parameter-reader"
}

variable "service_role_namespace" {
  description = "Kubernetes namespace for the generic service-role smoke test."
  type        = string
  default     = "pod-identity-smoke-test"
}

variable "service_role_service_account_name" {
  description = "Service account bound to a dedicated AWS role for the generic service-role smoke test."
  type        = string
  default     = "aws-caller"
}

variable "tags" {
  description = "Additional tags."
  type        = map(string)
  default     = {}
}
