output "parameter_name" {
  value = aws_ssm_parameter.smoke.name
}

output "parameter_role_arn" {
  value = aws_iam_role.parameter.arn
}

output "parameter_namespace" {
  value = kubernetes_namespace_v1.parameter.metadata[0].name
}

output "parameter_service_account_name" {
  value = kubernetes_service_account_v1.parameter.metadata[0].name
}

output "service_role_arn" {
  value = aws_iam_role.service_role.arn
}

output "service_role_namespace" {
  value = kubernetes_namespace_v1.service_role.metadata[0].name
}

output "service_role_service_account_name" {
  value = kubernetes_service_account_v1.service_role.metadata[0].name
}
