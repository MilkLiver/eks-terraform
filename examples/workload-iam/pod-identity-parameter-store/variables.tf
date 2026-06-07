variable "cluster_name" {
  type        = string
  description = "EKS cluster name."
}

variable "namespace" {
  type        = string
  description = "Kubernetes namespace for the workload."
}

variable "service_account_name" {
  type        = string
  description = "Kubernetes service account used by the workload."
}

variable "parameter_path" {
  type        = string
  description = "Parameter Store path dedicated to this service, for example /eks-platform/dev/orders-api."
}

variable "parameter_kms_key_arn" {
  type        = string
  description = "Optional KMS key ARN for SecureString parameters encrypted with a customer managed key."
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
