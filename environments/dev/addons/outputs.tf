output "aws_load_balancer_controller_role_arn" {
  value = module.ingress.aws_load_balancer_controller_role_arn
}

output "efs_storage_class_name" {
  value = module.kubernetes_storage.efs_storage_class_name
}
