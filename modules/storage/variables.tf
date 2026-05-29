variable "name" {
  type        = string
  description = "Name prefix."
}

variable "vpc_id" {
  type        = string
  description = "VPC ID."
}

variable "private_subnet_ids" {
  type        = list(string)
  description = "Private subnet IDs for EFS mount targets."
}

variable "node_security_group_id" {
  type        = string
  description = "Security group attached to EKS nodes."
}

variable "cluster_name" {
  type        = string
  description = "EKS cluster name."
}

variable "cluster_oidc_provider_arn" {
  type        = string
  description = "EKS OIDC provider ARN."
}

variable "cluster_oidc_provider_url" {
  type        = string
  description = "EKS OIDC provider URL."
}

variable "efs_performance_mode" {
  type        = string
  description = "EFS performance mode."
  default     = "generalPurpose"

  validation {
    condition     = contains(["generalPurpose", "maxIO"], var.efs_performance_mode)
    error_message = "efs_performance_mode must be generalPurpose or maxIO."
  }
}

variable "efs_throughput_mode" {
  type        = string
  description = "EFS throughput mode."
  default     = "elastic"

  validation {
    condition     = contains(["bursting", "provisioned", "elastic"], var.efs_throughput_mode)
    error_message = "efs_throughput_mode must be bursting, provisioned, or elastic."
  }
}

variable "efs_transition_to_ia" {
  type        = string
  description = "EFS lifecycle transition to infrequent access."
  default     = "AFTER_30_DAYS"
}

variable "enable_efs_backup" {
  type        = bool
  description = "Whether AWS Backup is enabled for the EFS file system."
  default     = true
}

variable "tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
