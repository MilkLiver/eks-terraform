output "iam_role_arn" {
  value = aws_iam_role.this.arn
}

output "parameter_policy_arn" {
  value = aws_iam_policy.parameter_reader.arn
}

output "pod_identity_association_id" {
  value = aws_eks_pod_identity_association.this.association_id
}
