variable "cluster_name" {
  type        = string
  description = "EKS cluster name."
}

variable "namespace" {
  type        = string
  description = "Kubernetes namespace for the workload service account."
}

variable "service_account_name" {
  type        = string
  description = "Kubernetes service account name to associate with the IAM role."
}

variable "existing_role_arn" {
  type        = string
  description = "Existing IAM role ARN to associate. Leave null to create a dedicated role in this module."
  default     = null
}

variable "role_name" {
  type        = string
  description = "IAM role name when this module creates the role."
  default     = null
}

variable "inline_policy_json" {
  type        = string
  description = "Optional inline IAM policy JSON for a role created by this module."
  default     = null
}

variable "managed_policy_arns" {
  type        = list(string)
  description = "Optional managed IAM policy ARNs to attach to a role created by this module."
  default     = []
}

variable "namespace_labels" {
  type        = map(string)
  description = "Labels for the Kubernetes namespace."
  default     = {}
}

variable "service_account_labels" {
  type        = map(string)
  description = "Labels for the Kubernetes service account."
  default     = {}
}

variable "tags" {
  type        = map(string)
  description = "AWS tags."
  default     = {}
}
