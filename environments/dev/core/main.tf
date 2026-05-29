data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = length(var.availability_zones) > 0 ? var.availability_zones : slice(data.aws_availability_zones.available.names, 0, 3)
}

module "network" {
  source = "../../../modules/network"

  name                  = local.name
  vpc_cidr              = var.vpc_cidr
  availability_zones    = local.azs
  public_subnet_cidrs   = var.public_subnet_cidrs
  private_subnet_cidrs  = var.private_subnet_cidrs
  cluster_name          = local.name
  nat_gateway_strategy  = var.nat_gateway_strategy
  enable_nat_gateway    = var.enable_nat_gateway
  enable_vpc_endpoints  = var.enable_vpc_endpoints
  enable_ssm_bastion    = var.enable_ssm_bastion
  bastion_instance_type = var.bastion_instance_type
  tags                  = local.tags
}

module "eks" {
  source = "../../../modules/eks"

  name                          = local.name
  kubernetes_version            = var.kubernetes_version
  vpc_id                        = module.network.vpc_id
  private_subnet_ids            = module.network.private_subnet_ids
  cluster_subnet_ids            = module.network.private_subnet_ids
  cluster_admin_principal_arns  = var.cluster_admin_principal_arns
  cluster_viewer_principal_arns = var.cluster_viewer_principal_arns
  infra_instance_types          = var.infra_instance_types
  infra_capacity_type           = var.infra_capacity_type
  worker_instance_types         = var.worker_instance_types
  worker_capacity_type          = var.worker_capacity_type
  infra_node_scaling            = var.infra_node_scaling
  worker_node_scaling           = var.worker_node_scaling
  cluster_enabled_log_types     = var.cluster_enabled_log_types
  cluster_log_retention_in_days = var.cluster_log_retention_in_days
  infra_root_volume_size        = var.infra_root_volume_size
  worker_root_volume_size       = var.worker_root_volume_size
  tags                          = local.tags
}

module "storage" {
  source = "../../../modules/storage"

  name                      = local.name
  vpc_id                    = module.network.vpc_id
  private_subnet_ids        = module.network.private_subnet_ids
  node_security_group_id    = module.eks.node_security_group_id
  cluster_name              = module.eks.cluster_name
  cluster_oidc_provider_arn = module.eks.oidc_provider_arn
  cluster_oidc_provider_url = module.eks.oidc_provider_url
  efs_performance_mode      = var.efs_performance_mode
  efs_throughput_mode       = var.efs_throughput_mode
  efs_transition_to_ia      = var.efs_transition_to_ia
  enable_efs_backup         = var.enable_efs_backup
  depends_on                = [module.eks]
  tags                      = local.tags
}

resource "aws_vpc_security_group_ingress_rule" "bastion_to_cluster_api" {
  count = var.enable_ssm_bastion ? 1 : 0

  security_group_id            = module.eks.cluster_security_group_id
  referenced_security_group_id = module.network.bastion_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  description                  = "Allow private SSM bastion to reach the private EKS API endpoint"
}

module "observability" {
  source = "../../../modules/observability"

  name                                    = local.name
  cluster_name                            = module.eks.cluster_name
  cluster_oidc_provider_arn               = module.eks.oidc_provider_arn
  cluster_oidc_provider_url               = module.eks.oidc_provider_url
  enable_cloudwatch_dashboard             = var.enable_cloudwatch_dashboard
  enable_metric_alarms                    = var.enable_metric_alarms
  alarm_actions                           = var.cloudwatch_alarm_actions
  ok_actions                              = var.cloudwatch_ok_actions
  node_cpu_utilization_alarm_threshold    = var.node_cpu_utilization_alarm_threshold
  node_memory_utilization_alarm_threshold = var.node_memory_utilization_alarm_threshold
  minimum_cluster_node_count              = var.minimum_cluster_node_count
  depends_on                              = [module.eks]
  tags                                    = local.tags
}

module "finops" {
  count = var.enable_monthly_budget ? 1 : 0

  source = "../../../modules/finops"

  name                     = "${local.name}-monthly"
  monthly_budget_limit_usd = var.monthly_budget_limit_usd
  notification_email       = var.budget_notification_email
}
