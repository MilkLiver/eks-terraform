module "ingress" {
  source = "../../../modules/ingress"

  cluster_name              = var.cluster_name
  cluster_oidc_provider_arn = var.cluster_oidc_provider_arn
  cluster_oidc_provider_url = var.cluster_oidc_provider_url
  aws_region                = var.aws_region
  vpc_id                    = var.vpc_id
  tags                      = local.tags
}

module "kubernetes_storage" {
  source = "../../../modules/kubernetes-storage"

  efs_file_system_id = var.efs_file_system_id
}
