variable "name" {
  type        = string
  description = "Name prefix."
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

variable "tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}

variable "enable_cloudwatch_dashboard" {
  type        = bool
  description = "Whether to create an EKS CloudWatch metrics dashboard."
  default     = true
}

variable "enable_metric_alarms" {
  type        = bool
  description = "Whether to create CloudWatch metric alarms for EKS Container Insights metrics."
  default     = true
}

variable "alarm_actions" {
  type        = list(string)
  description = "SNS topic ARNs or other CloudWatch alarm action ARNs."
  default     = []
}

variable "ok_actions" {
  type        = list(string)
  description = "SNS topic ARNs or other CloudWatch OK action ARNs."
  default     = []
}

variable "node_cpu_utilization_alarm_threshold" {
  type        = number
  description = "Average node CPU utilization percentage threshold."
  default     = 80
}

variable "node_memory_utilization_alarm_threshold" {
  type        = number
  description = "Average node memory utilization percentage threshold."
  default     = 80
}

variable "minimum_cluster_node_count" {
  type        = number
  description = "Minimum healthy node count expected for the cluster."
  default     = 2
}
