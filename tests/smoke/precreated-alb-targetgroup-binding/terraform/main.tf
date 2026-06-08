resource "aws_security_group" "alb" {
  name        = substr("${local.name}-alb", 0, 63)
  description = "Pre-created ALB smoke-test security group"
  vpc_id      = var.vpc_id

  tags = merge(local.tags, {
    Name = substr("${local.name}-alb", 0, 63)
  })
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  #checkov:skip=CKV_AWS_260: Smoke test intentionally exposes HTTP on a temporary ALB; production ingress should use HTTPS and controlled CIDRs.
  for_each = toset(var.allowed_source_cidrs)

  security_group_id = aws_security_group.alb.id
  cidr_ipv4         = each.value
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  description       = "Allow HTTP to the pre-created ALB smoke test"
}

resource "aws_vpc_security_group_egress_rule" "http_to_targets" {
  for_each = toset(var.alb_target_cidrs)

  security_group_id = aws_security_group.alb.id
  cidr_ipv4         = each.value
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  description       = "Allow HTTP from ALB to Kubernetes pod IP targets"
}

resource "aws_lb" "this" {
  #checkov:skip=CKV_AWS_91: Temporary smoke-test ALB; access logging is not required for short-lived validation resources.
  #checkov:skip=CKV_AWS_131: Temporary smoke-test ALB; production ALBs should enable drop_invalid_header_fields.
  #checkov:skip=CKV_AWS_150: Deletion protection must stay disabled so cleanup scripts can remove the smoke-test ALB.
  #checkov:skip=CKV2_AWS_20: Temporary smoke test intentionally validates HTTP TargetGroupBinding behavior without ACM/TLS setup.
  #checkov:skip=CKV2_AWS_28: Temporary smoke-test ALB; WAF integration is out of scope for this validation fixture.

  name               = substr(local.name, 0, 32)
  load_balancer_type = "application"
  internal           = var.internal
  security_groups    = [aws_security_group.alb.id]
  subnets            = var.public_subnet_ids

  tags = merge(local.tags, {
    Name = substr(local.name, 0, 32)
  })
}

resource "aws_lb_target_group" "service_a" {
  #checkov:skip=CKV_AWS_378: Temporary smoke-test target group uses HTTP to validate Kubernetes TargetGroupBinding.

  name_prefix = "pc-a-"
  port        = 80
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = var.vpc_id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 15
    matcher             = "200"
    path                = "/"
    port                = "traffic-port"
    protocol            = "HTTP"
    timeout             = 5
    unhealthy_threshold = 2
  }

  tags = merge(local.tags, {
    Name = "${local.name}-service-a"
  })
}

resource "aws_lb_target_group" "service_b" {
  #checkov:skip=CKV_AWS_378: Temporary smoke-test target group uses HTTP to validate Kubernetes TargetGroupBinding.

  name_prefix = "pc-b-"
  port        = 80
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = var.vpc_id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 15
    matcher             = "200"
    path                = "/"
    port                = "traffic-port"
    protocol            = "HTTP"
    timeout             = 5
    unhealthy_threshold = 2
  }

  tags = merge(local.tags, {
    Name = "${local.name}-service-b"
  })
}

resource "aws_lb_listener" "http" {
  #checkov:skip=CKV_AWS_2: Temporary smoke test intentionally uses HTTP; production ALBs should use HTTPS.
  #checkov:skip=CKV_AWS_103: Temporary HTTP listener has no TLS policy; production ALBs should require TLS 1.2 or newer.

  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "fixed-response"

    fixed_response {
      content_type = "text/plain"
      message_body = "precreated-alb-smoke"
      status_code  = "404"
    }
  }

  tags = local.tags
}

resource "aws_lb_listener_rule" "service_a" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 10

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.service_a.arn
  }

  condition {
    path_pattern {
      values = ["/service-a", "/service-a/"]
    }
  }

  transform {
    type = "url-rewrite"

    url_rewrite_config {
      rewrite {
        regex   = "^/service-a/?$"
        replace = "/"
      }
    }
  }

  tags = local.tags
}

resource "aws_lb_listener_rule" "service_b" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 20

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.service_b.arn
  }

  condition {
    path_pattern {
      values = ["/service-b", "/service-b/"]
    }
  }

  transform {
    type = "url-rewrite"

    url_rewrite_config {
      rewrite {
        regex   = "^/service-b/?$"
        replace = "/"
      }
    }
  }

  tags = local.tags
}
