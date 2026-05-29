output "vpc_id" {
  value = module.network.vpc_id
}

output "private_subnet_ids" {
  value = module.network.private_subnet_ids
}

output "public_subnet_ids" {
  value = module.network.public_subnet_ids
}

output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "cluster_certificate_authority_data" {
  value     = module.eks.cluster_certificate_authority_data
  sensitive = true
}

output "cluster_oidc_provider_arn" {
  value = module.eks.oidc_provider_arn
}

output "cluster_oidc_provider_url" {
  value = module.eks.oidc_provider_url
}

output "efs_file_system_id" {
  value = module.storage.efs_file_system_id
}

output "bastion_instance_id" {
  value = module.network.bastion_instance_id
}

output "bastion_role_arn" {
  value = module.network.bastion_role_arn
}

output "bastion_security_group_id" {
  value = module.network.bastion_security_group_id
}

output "cloudwatch_observability_role_arn" {
  value = module.observability.cloudwatch_observability_role_arn
}

output "cloudwatch_dashboard_name" {
  value = module.observability.dashboard_name
}

output "cloudwatch_metric_alarm_names" {
  value = module.observability.metric_alarm_names
}

output "monthly_budget_name" {
  value = try(module.finops[0].monthly_budget_name, null)
}
