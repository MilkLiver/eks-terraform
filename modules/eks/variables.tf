variable "name" {
  type        = string
  description = "Cluster name."
}

variable "kubernetes_version" {
  type        = string
  description = "Kubernetes version."
}

variable "vpc_id" {
  type        = string
  description = "VPC ID."
}

variable "cluster_subnet_ids" {
  type        = list(string)
  description = "Subnets for EKS control plane ENIs."

  validation {
    condition     = length(var.cluster_subnet_ids) >= 2
    error_message = "At least two cluster subnets are required for high availability."
  }
}

variable "private_subnet_ids" {
  type        = list(string)
  description = "Private subnets for node groups."

  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "At least two private subnets are required for highly available node groups."
  }
}

variable "cluster_admin_principal_arns" {
  type        = list(string)
  description = "IAM principals with EKS cluster admin access."
  default     = []
}

variable "cluster_viewer_principal_arns" {
  type        = list(string)
  description = "IAM principals with read-only EKS access."
  default     = []
}

variable "infra_instance_types" {
  type        = list(string)
  description = "Infra node instance types."
}

variable "infra_capacity_type" {
  type        = string
  description = "Infra node capacity type."
  default     = "ON_DEMAND"

  validation {
    condition     = contains(["ON_DEMAND", "SPOT"], var.infra_capacity_type)
    error_message = "infra_capacity_type must be ON_DEMAND or SPOT."
  }
}

variable "worker_instance_types" {
  type        = list(string)
  description = "Worker node instance types."
}

variable "worker_capacity_type" {
  type        = string
  description = "Worker node capacity type. SPOT can reduce cost for interruption-tolerant workloads."
  default     = "ON_DEMAND"

  validation {
    condition     = contains(["ON_DEMAND", "SPOT"], var.worker_capacity_type)
    error_message = "worker_capacity_type must be ON_DEMAND or SPOT."
  }
}

variable "node_security_group_name" {
  type        = string
  description = "Optional custom name for the EKS managed node group security group."
  default     = null
}

variable "infra_node_scaling" {
  type = object({
    min_size     = number
    desired_size = number
    max_size     = number
  })
  description = "Infra node scaling."

  validation {
    condition     = var.infra_node_scaling.min_size >= 1 && var.infra_node_scaling.desired_size >= var.infra_node_scaling.min_size && var.infra_node_scaling.max_size >= var.infra_node_scaling.desired_size
    error_message = "infra_node_scaling must keep at least one infra node and satisfy min_size <= desired_size <= max_size."
  }
}

variable "worker_node_scaling" {
  type = object({
    min_size     = number
    desired_size = number
    max_size     = number
  })
  description = "Worker node scaling."

  validation {
    condition     = var.worker_node_scaling.min_size >= 0 && var.worker_node_scaling.desired_size >= var.worker_node_scaling.min_size && var.worker_node_scaling.max_size >= var.worker_node_scaling.desired_size
    error_message = "worker_node_scaling must satisfy min_size <= desired_size <= max_size."
  }
}

variable "cluster_enabled_log_types" {
  type        = list(string)
  description = "EKS control plane log types to send to CloudWatch."
  default     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
}

variable "cluster_log_retention_in_days" {
  type        = number
  description = "CloudWatch retention for EKS control plane logs."
  default     = 365
}

variable "kms_key_deletion_window_in_days" {
  type        = number
  description = "KMS key deletion window in days."
  default     = 30
}

variable "node_ami_type" {
  type        = string
  description = "Managed node group AMI type."
  default     = "AL2023_x86_64_STANDARD"
}

variable "infra_root_volume_size" {
  type        = number
  description = "Infra node root volume size in GiB."
  default     = 40
}

variable "worker_root_volume_size" {
  type        = number
  description = "Worker node root volume size in GiB."
  default     = 60
}

variable "root_volume_type" {
  type        = string
  description = "Node root EBS volume type."
  default     = "gp3"
}

variable "tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
