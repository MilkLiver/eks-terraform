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

variable "aws_region" {
  type        = string
  description = "AWS region."
}

variable "vpc_id" {
  type        = string
  description = "VPC ID."
}

variable "tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
