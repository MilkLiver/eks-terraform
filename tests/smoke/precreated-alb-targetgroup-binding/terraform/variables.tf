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

variable "vpc_id" {
  description = "VPC ID where the pre-created ALB and target groups are created."
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs for the internet-facing pre-created ALB."
  type        = list(string)
}

variable "allowed_source_cidrs" {
  description = "CIDR blocks allowed to reach the smoke-test ALB on HTTP."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "alb_target_cidrs" {
  description = "CIDR blocks the smoke-test ALB can reach for Kubernetes pod IP targets."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for cidr in var.alb_target_cidrs : cidr != "0.0.0.0/0"])
    error_message = "alb_target_cidrs must not include 0.0.0.0/0."
  }
}

variable "internal" {
  description = "Whether the pre-created ALB is internal."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Additional tags."
  type        = map(string)
  default     = {}
}
