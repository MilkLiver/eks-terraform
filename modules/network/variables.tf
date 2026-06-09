variable "name" {
  type        = string
  description = "Name prefix."
}

variable "vpc_cidr" {
  type        = string
  description = "VPC CIDR block."
}

variable "availability_zones" {
  type        = list(string)
  description = "Availability zones."

  validation {
    condition     = length(var.availability_zones) >= 2
    error_message = "At least two Availability Zones are required for high availability."
  }
}

variable "public_subnet_cidrs" {
  type        = list(string)
  description = "Optional explicit public subnet CIDRs. When empty, CIDRs are derived from vpc_cidr."
  default     = []

  validation {
    condition     = length(var.public_subnet_cidrs) == 0 || length(var.public_subnet_cidrs) == length(var.availability_zones)
    error_message = "public_subnet_cidrs must be empty or have the same length as availability_zones."
  }
}

variable "private_subnet_cidrs" {
  type        = list(string)
  description = "Optional explicit private subnet CIDRs. When empty, CIDRs are derived from vpc_cidr."
  default     = []

  validation {
    condition     = length(var.private_subnet_cidrs) == 0 || length(var.private_subnet_cidrs) == length(var.availability_zones)
    error_message = "private_subnet_cidrs must be empty or have the same length as availability_zones."
  }
}

variable "subnet_newbits" {
  type        = number
  description = "New bits used when deriving subnet CIDRs from vpc_cidr."
  default     = 8
}

variable "private_subnet_netnum_offset" {
  type        = number
  description = "Offset used when deriving private subnet CIDRs from vpc_cidr."
  default     = 10
}

variable "nat_gateway_strategy" {
  type        = string
  description = "NAT gateway strategy. one_per_az is highly available; single lowers cost for non-production."
  default     = "one_per_az"

  validation {
    condition     = contains(["one_per_az", "single"], var.nat_gateway_strategy)
    error_message = "nat_gateway_strategy must be one_per_az or single."
  }
}

variable "enable_nat_gateway" {
  type        = bool
  description = "Whether private subnets get NAT egress. Keep true when workloads must reach public registries or APIs."
  default     = true
}

variable "enable_vpc_endpoints" {
  type        = bool
  description = "Whether to create AWS PrivateLink and S3 gateway endpoints."
  default     = true
}

variable "enable_vpc_flow_logs" {
  type        = bool
  description = "Whether to enable VPC Flow Logs to CloudWatch Logs."
  default     = true
}

variable "vpc_flow_log_retention_in_days" {
  type        = number
  description = "CloudWatch retention in days for VPC Flow Logs."
  default     = 365
}

variable "vpc_flow_logs_kms_key_deletion_window_in_days" {
  type        = number
  description = "KMS key deletion window in days for the VPC Flow Logs customer managed key."
  default     = 30
}

variable "interface_endpoint_services" {
  type        = set(string)
  description = "AWS interface endpoint service suffixes to create."
  default = [
    "autoscaling",
    "ec2",
    "ecr.api",
    "ecr.dkr",
    "eks",
    "eks-auth",
    "elasticloadbalancing",
    "kms",
    "logs",
    "monitoring",
    "ssm",
    "ssmmessages",
    "ec2messages",
    "sts",
    "xray"
  ]
}

variable "cluster_name" {
  type        = string
  description = "EKS cluster name for subnet discovery tags."
}

variable "enable_ssm_bastion" {
  type        = bool
  description = "Whether to create an SSM-only bastion."
}

variable "bastion_instance_type" {
  type        = string
  description = "Bastion instance type."
}

variable "bastion_root_volume_size" {
  type        = number
  description = "SSM bastion root volume size in GiB."
  default     = 30
}

variable "bastion_kubectl_version" {
  type        = string
  description = "kubectl version installed on the SSM bastion. Use the full Kubernetes patch version, for example 1.35.2."
  default     = "1.35.2"
}

variable "bastion_kubectl_fallbacks" {
  type = list(object({
    version     = string
    eks_release = string
  }))
  description = "Amazon EKS S3 kubectl fallbacks used when the primary kubectl download is unavailable. Versions must remain within one minor version of the EKS control plane."
  default = [
    {
      version     = "1.35.3"
      eks_release = "2026-04-08"
    }
  ]
}

variable "bastion_eks_cluster_name" {
  type        = string
  description = "Optional EKS cluster name used to bootstrap kubeconfig on the SSM bastion."
  default     = null
}

variable "bastion_eks_region" {
  type        = string
  description = "Optional EKS cluster region used to bootstrap kubeconfig on the SSM bastion. Defaults to the provider region."
  default     = null
}

variable "bastion_eks_describe_cluster_arns" {
  type        = list(string)
  description = "EKS cluster ARNs the SSM bastion role can describe for kubeconfig bootstrap."
  default     = []
}

variable "bastion_kubernetes_auth_role_arn" {
  type        = string
  description = "Optional IAM role ARN that kubectl on the bastion should assume through the kubeconfig exec plugin."
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
