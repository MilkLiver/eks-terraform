variable "aws_region" {
  description = "AWS region."
  type        = string
  default     = "ap-northeast-1"
}

variable "project" {
  description = "Project name used for resource names."
  type        = string
  default     = "eks-platform"
}

variable "environment" {
  description = "Environment name."
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "VPC CIDR block."
  type        = string
  default     = "10.40.0.0/16"
}

variable "availability_zones" {
  description = "AZs to use. Leave empty to use the first three available AZs."
  type        = list(string)
  default     = []
}

variable "public_subnet_cidrs" {
  description = "Optional explicit public subnet CIDRs."
  type        = list(string)
  default     = []
}

variable "private_subnet_cidrs" {
  description = "Optional explicit private subnet CIDRs."
  type        = list(string)
  default     = []
}

variable "nat_gateway_strategy" {
  description = "NAT gateway strategy. one_per_az is HA; single lowers non-production cost."
  type        = string
  default     = "one_per_az"
}

variable "enable_nat_gateway" {
  description = "Whether private subnets get NAT egress."
  type        = bool
  default     = true
}

variable "enable_vpc_endpoints" {
  description = "Whether to create VPC endpoints for private AWS service access."
  type        = bool
  default     = true
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version."
  type        = string
  default     = "1.33"
}

variable "cluster_admin_principal_arns" {
  description = "IAM principals granted EKS cluster-admin access through EKS access entries."
  type        = list(string)
  default     = []

  validation {
    condition     = length(var.cluster_admin_principal_arns) > 0
    error_message = "At least one cluster admin principal is required. bootstrap_cluster_creator_admin_permissions is disabled, so the cluster will have no kubectl/Helm access without this value."
  }
}

variable "cluster_viewer_principal_arns" {
  description = "IAM principals granted read-only EKS access through EKS access entries."
  type        = list(string)
  default     = []
}

variable "infra_instance_types" {
  description = "Instance types for the infra managed node group."
  type        = list(string)
  default     = ["t3.medium"]
}

variable "infra_capacity_type" {
  description = "Capacity type for infra nodes."
  type        = string
  default     = "ON_DEMAND"
}

variable "worker_instance_types" {
  description = "Instance types for the worker managed node group."
  type        = list(string)
  default     = ["t3.medium"]
}

variable "worker_capacity_type" {
  description = "Capacity type for worker nodes. SPOT can reduce cost for interruption-tolerant workloads."
  type        = string
  default     = "ON_DEMAND"
}

variable "infra_node_scaling" {
  description = "Scaling config for infra nodes."
  type = object({
    min_size     = number
    desired_size = number
    max_size     = number
  })
  default = {
    min_size     = 1
    desired_size = 1
    max_size     = 3
  }
}

variable "worker_node_scaling" {
  description = "Scaling config for worker nodes."
  type = object({
    min_size     = number
    desired_size = number
    max_size     = number
  })
  default = {
    min_size     = 1
    desired_size = 1
    max_size     = 6
  }
}

variable "enable_ssm_bastion" {
  description = "Create a private EC2 bastion reachable through SSM Session Manager."
  type        = bool
  default     = true
}

variable "bastion_instance_type" {
  description = "SSM bastion instance type."
  type        = string
  default     = "t3.micro"
}

variable "cluster_enabled_log_types" {
  description = "EKS control plane log types to send to CloudWatch."
  type        = list(string)
  default     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
}

variable "cluster_log_retention_in_days" {
  description = "CloudWatch retention for EKS control plane logs."
  type        = number
  default     = 90
}

variable "infra_root_volume_size" {
  description = "Infra node root volume size in GiB."
  type        = number
  default     = 40
}

variable "worker_root_volume_size" {
  description = "Worker node root volume size in GiB."
  type        = number
  default     = 60
}

variable "efs_performance_mode" {
  description = "EFS performance mode."
  type        = string
  default     = "generalPurpose"
}

variable "efs_throughput_mode" {
  description = "EFS throughput mode."
  type        = string
  default     = "elastic"
}

variable "efs_transition_to_ia" {
  description = "EFS lifecycle transition to infrequent access."
  type        = string
  default     = "AFTER_30_DAYS"
}

variable "enable_efs_backup" {
  description = "Whether AWS Backup is enabled for EFS."
  type        = bool
  default     = true
}

variable "enable_monthly_budget" {
  description = "Create an AWS Budgets monthly cost budget for FinOps guardrails."
  type        = bool
  default     = false
}

variable "monthly_budget_limit_usd" {
  description = "Monthly budget limit in USD."
  type        = number
  default     = 300
}

variable "budget_notification_email" {
  description = "Optional email for AWS Budget notifications."
  type        = string
  default     = ""
}

variable "enable_cloudwatch_dashboard" {
  description = "Create a CloudWatch dashboard for EKS Container Insights metrics."
  type        = bool
  default     = true
}

variable "enable_metric_alarms" {
  description = "Create CloudWatch alarms for key EKS Container Insights metrics."
  type        = bool
  default     = true
}

variable "cloudwatch_alarm_actions" {
  description = "CloudWatch alarm action ARNs, such as SNS topic ARNs."
  type        = list(string)
  default     = []
}

variable "cloudwatch_ok_actions" {
  description = "CloudWatch OK action ARNs, such as SNS topic ARNs."
  type        = list(string)
  default     = []
}

variable "node_cpu_utilization_alarm_threshold" {
  description = "Average node CPU utilization percentage alarm threshold."
  type        = number
  default     = 80
}

variable "node_memory_utilization_alarm_threshold" {
  description = "Average node memory utilization percentage alarm threshold."
  type        = number
  default     = 80
}

variable "minimum_cluster_node_count" {
  description = "Minimum expected EKS node count before alarming."
  type        = number
  default     = 2
}

variable "tags" {
  description = "Additional tags."
  type        = map(string)
  default     = {}
}
