output "role_arn" {
  value       = local.role_arn
  description = "IAM role ARN associated to the Kubernetes service account."
}

output "namespace" {
  value       = kubernetes_namespace_v1.this.metadata[0].name
  description = "Kubernetes namespace."
}

output "service_account_name" {
  value       = kubernetes_service_account_v1.this.metadata[0].name
  description = "Kubernetes service account name."
}

output "pod_identity_association_id" {
  value       = aws_eks_pod_identity_association.this.association_id
  description = "EKS Pod Identity association ID."
}
