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

variable "tags" {
  type        = map(string)
  description = "Tags."
  default     = {}
}
