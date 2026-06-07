variable "name" {
  type        = string
  description = "Name prefix."
}

variable "vpc_id" {
  type        = string
  description = "VPC ID."
}

variable "cluster_security_group_id" {
  type        = string
  description = "EKS cluster security group ID."
}

variable "node_security_group_id" {
  type        = string
  description = "Security group attached to EKS nodes."
}

variable "bastion_security_group_id" {
  type        = string
  description = "SSM bastion security group ID. Null when the bastion is disabled."
  default     = null
}

variable "enable_ssm_bastion" {
  type        = bool
  description = "Whether to allow the SSM bastion to reach the private EKS API."
}

variable "tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
