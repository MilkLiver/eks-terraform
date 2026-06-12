data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = length(var.availability_zones) > 0 ? var.availability_zones : slice(data.aws_availability_zones.available.names, 0, 3)
}

module "network" {
  source = "../../modules/network"

  name                                          = local.name
  vpc_cidr                                      = var.vpc_cidr
  availability_zones                            = local.azs
  public_subnet_cidrs                           = var.public_subnet_cidrs
  private_subnet_cidrs                          = var.private_subnet_cidrs
  cluster_name                                  = local.name
  nat_gateway_strategy                          = var.nat_gateway_strategy
  enable_nat_gateway                            = var.enable_nat_gateway
  enable_vpc_endpoints                          = var.enable_vpc_endpoints
  enable_vpc_flow_logs                          = var.enable_vpc_flow_logs
  vpc_flow_log_retention_in_days                = var.vpc_flow_log_retention_in_days
  vpc_flow_logs_kms_key_deletion_window_in_days = var.vpc_flow_logs_kms_key_deletion_window_in_days
  enable_ssm_bastion                            = var.enable_ssm_bastion
  bastion_instance_type                         = var.bastion_instance_type
  bastion_kubectl_version                       = var.bastion_kubectl_version
  bastion_kubectl_fallbacks                     = var.bastion_kubectl_fallbacks
  bastion_eks_cluster_name                      = local.name
  bastion_eks_region                            = var.aws_region
  bastion_kubernetes_auth_role_arn              = var.enable_bastion_cluster_admin_access ? local.bastion_kubernetes_operator_role_arn : null
  bastion_eks_describe_cluster_arns = var.enable_bastion_cluster_admin_access ? [
    local.cluster_arn
  ] : []
  tags = local.tags
}

module "eks" {
  source = "../../modules/eks"

  name                          = local.name
  kubernetes_version            = var.kubernetes_version
  vpc_id                        = module.network.vpc_id
  private_subnet_ids            = module.network.private_subnet_ids
  cluster_subnet_ids            = module.network.private_subnet_ids
  cluster_admin_principal_arns  = local.cluster_admin_principal_arns
  cluster_viewer_principal_arns = var.cluster_viewer_principal_arns
  infra_instance_types          = var.infra_instance_types
  infra_capacity_type           = var.infra_capacity_type
  worker_instance_types         = var.worker_instance_types
  worker_capacity_type          = var.worker_capacity_type
  node_security_group_name      = var.node_security_group_name
  infra_node_scaling            = var.infra_node_scaling
  worker_node_scaling           = var.worker_node_scaling
  cluster_enabled_log_types     = var.cluster_enabled_log_types
  cluster_log_retention_in_days = var.cluster_log_retention_in_days
  infra_root_volume_size        = var.infra_root_volume_size
  worker_root_volume_size       = var.worker_root_volume_size
  tags                          = local.tags

  depends_on = [
    terraform_data.cluster_admin_access_guard,
    aws_iam_role.cluster_admin,
    aws_iam_role.bastion_kubernetes_operator
  ]
}

module "security" {
  source = "../../modules/security"

  name                      = local.name
  vpc_id                    = module.network.vpc_id
  cluster_security_group_id = module.eks.cluster_security_group_id
  node_security_group_id    = module.eks.node_security_group_id
  bastion_security_group_id = module.network.bastion_security_group_id
  enable_ssm_bastion        = var.enable_ssm_bastion
  depends_on                = [module.eks]
  tags                      = local.tags
}

module "storage" {
  source = "../../modules/storage"

  name                      = local.name
  private_subnet_ids        = module.network.private_subnet_ids
  efs_security_group_id     = module.security.efs_security_group_id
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

module "observability" {
  source = "../../modules/observability"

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

  source = "../../modules/finops"

  name                     = "${local.name}-monthly"
  monthly_budget_limit_usd = var.monthly_budget_limit_usd
  notification_email       = var.budget_notification_email
}
