output "alb_dns_name" {
  value = aws_lb.this.dns_name
}

output "alb_security_group_id" {
  value = aws_security_group.alb.id
}

output "service_a_target_group_arn" {
  value = aws_lb_target_group.service_a.arn
}

output "service_b_target_group_arn" {
  value = aws_lb_target_group.service_b.arn
}
