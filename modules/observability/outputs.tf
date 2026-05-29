output "cloudwatch_observability_role_arn" {
  value = aws_iam_role.cloudwatch_observability.arn
}

output "dashboard_name" {
  value = try(aws_cloudwatch_dashboard.eks[0].dashboard_name, null)
}

output "metric_alarm_names" {
  value = compact([
    try(aws_cloudwatch_metric_alarm.node_cpu_high[0].alarm_name, null),
    try(aws_cloudwatch_metric_alarm.node_memory_high[0].alarm_name, null),
    try(aws_cloudwatch_metric_alarm.cluster_node_count_low[0].alarm_name, null)
  ])
}
