data "aws_region" "current" {}
data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

locals {
  az_count = length(var.availability_zones)

  public_subnet_cidrs      = length(var.public_subnet_cidrs) > 0 ? var.public_subnet_cidrs : [for index in range(local.az_count) : cidrsubnet(var.vpc_cidr, var.subnet_newbits, index)]
  private_subnet_cidrs     = length(var.private_subnet_cidrs) > 0 ? var.private_subnet_cidrs : [for index in range(local.az_count) : cidrsubnet(var.vpc_cidr, var.subnet_newbits, index + var.private_subnet_netnum_offset)]
  nat_gateway_subnet_keys  = var.nat_gateway_strategy == "single" ? [var.availability_zones[0]] : var.availability_zones
  first_nat_gateway_subnet = var.availability_zones[0]
  bastion_eks_region       = coalesce(var.bastion_eks_region, data.aws_region.current.name)
  vpc_flow_log_group_arn   = "arn:${data.aws_partition.current.partition}:logs:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:log-group:/aws/vpc/${var.name}/flow-logs"
}

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(var.tags, {
    Name = var.name
  })
}

resource "aws_default_security_group" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-default-deny"
  })
}

data "aws_iam_policy_document" "vpc_flow_logs_kms" {
  #checkov:skip=CKV_AWS_109: VPC Flow Logs CMK uses account-root key administration so IAM can delegate least-privilege key usage.
  #checkov:skip=CKV_AWS_111: VPC Flow Logs CMK account-root key administration intentionally uses kms:* in the key policy.
  #checkov:skip=CKV_AWS_356: VPC Flow Logs CMK administration is restricted to the current AWS account root principal.

  count = var.enable_vpc_flow_logs ? 1 : 0

  statement {
    sid    = "EnableRootPermissions"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:root"]
    }

    actions   = ["kms:*"]
    resources = ["*"]
  }

  statement {
    sid    = "AllowCloudWatchLogsUse"
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["logs.${data.aws_region.current.name}.amazonaws.com"]
    }

    actions = [
      "kms:Decrypt",
      "kms:Encrypt",
      "kms:GenerateDataKey",
      "kms:ReEncryptFrom",
      "kms:ReEncryptTo",
      "kms:DescribeKey"
    ]
    resources = ["*"]

    condition {
      test     = "ArnEquals"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = [local.vpc_flow_log_group_arn]
    }
  }
}

resource "aws_kms_key" "vpc_flow_logs" {
  count = var.enable_vpc_flow_logs ? 1 : 0

  description             = "VPC Flow Logs encryption key for ${var.name}"
  deletion_window_in_days = var.vpc_flow_logs_kms_key_deletion_window_in_days
  enable_key_rotation     = true
  policy                  = data.aws_iam_policy_document.vpc_flow_logs_kms[0].json

  tags = merge(var.tags, {
    Name = "${var.name}-vpc-flow-logs"
  })
}

resource "aws_kms_alias" "vpc_flow_logs" {
  count = var.enable_vpc_flow_logs ? 1 : 0

  name          = "alias/${var.name}-vpc-flow-logs"
  target_key_id = aws_kms_key.vpc_flow_logs[0].key_id
}

resource "aws_cloudwatch_log_group" "vpc_flow_logs" {
  count = var.enable_vpc_flow_logs ? 1 : 0

  name              = "/aws/vpc/${var.name}/flow-logs"
  kms_key_id        = aws_kms_key.vpc_flow_logs[0].arn
  retention_in_days = var.vpc_flow_log_retention_in_days

  tags = merge(var.tags, {
    Name = "${var.name}-vpc-flow-logs"
  })
}

data "aws_iam_policy_document" "vpc_flow_logs_assume" {
  count = var.enable_vpc_flow_logs ? 1 : 0

  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["vpc-flow-logs.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "vpc_flow_logs" {
  count = var.enable_vpc_flow_logs ? 1 : 0

  name               = "${var.name}-vpc-flow-logs"
  assume_role_policy = data.aws_iam_policy_document.vpc_flow_logs_assume[0].json

  tags = var.tags
}

data "aws_iam_policy_document" "vpc_flow_logs" {
  #checkov:skip=CKV_AWS_111: CloudWatch Logs DescribeLogGroups does not support resource-level scoping; write actions are scoped to the dedicated log group.
  #checkov:skip=CKV_AWS_356: CloudWatch Logs DescribeLogGroups requires a wildcard resource; write actions are scoped to the dedicated log group.
  count = var.enable_vpc_flow_logs ? 1 : 0

  statement {
    effect = "Allow"
    actions = [
      "logs:DescribeLogGroups",
    ]
    resources = ["*"]
  }

  statement {
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:DescribeLogStreams",
      "logs:PutLogEvents"
    ]
    resources = ["${aws_cloudwatch_log_group.vpc_flow_logs[0].arn}:*"]
  }
}

resource "aws_iam_role_policy" "vpc_flow_logs" {
  count = var.enable_vpc_flow_logs ? 1 : 0

  name   = "${var.name}-vpc-flow-logs"
  role   = aws_iam_role.vpc_flow_logs[0].id
  policy = data.aws_iam_policy_document.vpc_flow_logs[0].json
}

resource "aws_flow_log" "vpc" {
  count = var.enable_vpc_flow_logs ? 1 : 0

  iam_role_arn    = aws_iam_role.vpc_flow_logs[0].arn
  log_destination = aws_cloudwatch_log_group.vpc_flow_logs[0].arn
  traffic_type    = "ALL"
  vpc_id          = aws_vpc.this.id

  depends_on = [aws_iam_role_policy.vpc_flow_logs]

  tags = merge(var.tags, {
    Name = "${var.name}-vpc-flow-logs"
  })
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-igw"
  })
}

resource "aws_subnet" "public" {
  for_each = { for index, az in var.availability_zones : az => index }

  vpc_id                  = aws_vpc.this.id
  availability_zone       = each.key
  cidr_block              = local.public_subnet_cidrs[each.value]
  map_public_ip_on_launch = false

  tags = merge(var.tags, {
    Name                                        = "${var.name}-public-${each.key}"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "kubernetes.io/role/elb"                    = "1"
  })
}

resource "aws_subnet" "private" {
  for_each = { for index, az in var.availability_zones : az => index }

  vpc_id                  = aws_vpc.this.id
  availability_zone       = each.key
  cidr_block              = local.private_subnet_cidrs[each.value]
  map_public_ip_on_launch = false

  tags = merge(var.tags, {
    Name                                        = "${var.name}-private-${each.key}"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "kubernetes.io/role/internal-elb"           = "1"
    "karpenter.sh/discovery"                    = var.cluster_name
  })
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-public"
  })
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

resource "aws_eip" "nat" {
  for_each = var.enable_nat_gateway ? { for az in local.nat_gateway_subnet_keys : az => aws_subnet.public[az] } : {}

  domain = "vpc"

  tags = merge(var.tags, {
    Name = "${var.name}-nat-${each.key}"
  })
}

resource "aws_nat_gateway" "this" {
  for_each = var.enable_nat_gateway ? { for az in local.nat_gateway_subnet_keys : az => aws_subnet.public[az] } : {}

  allocation_id = aws_eip.nat[each.key].id
  subnet_id     = each.value.id

  tags = merge(var.tags, {
    Name = "${var.name}-nat-${each.key}"
  })

  depends_on = [aws_internet_gateway.this]
}

resource "aws_route_table" "private" {
  for_each = aws_subnet.private

  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-private-${each.key}"
  })
}

resource "aws_route" "private_nat" {
  for_each = var.enable_nat_gateway ? aws_route_table.private : {}

  route_table_id         = each.value.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.this[var.nat_gateway_strategy == "single" ? local.first_nat_gateway_subnet : each.key].id
}

resource "aws_route_table_association" "private" {
  for_each = aws_subnet.private

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private[each.key].id
}

resource "aws_security_group" "vpc_endpoints" {
  #checkov:skip=CKV2_AWS_5: Attached to interface VPC endpoints through aws_vpc_endpoint.interface security_group_ids.
  count = var.enable_vpc_endpoints ? 1 : 0

  name        = "${var.name}-vpce"
  description = "Allow HTTPS from inside the VPC to interface endpoints"
  vpc_id      = aws_vpc.this.id

  ingress {
    description = "HTTPS from VPC"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [aws_vpc.this.cidr_block]
  }

  tags = merge(var.tags, {
    Name = "${var.name}-vpce"
  })
}

resource "aws_vpc_endpoint" "interface" {
  for_each = var.enable_vpc_endpoints ? var.interface_endpoint_services : []

  vpc_id              = aws_vpc.this.id
  service_name        = "com.amazonaws.${data.aws_region.current.name}.${each.key}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = values(aws_subnet.private)[*].id
  security_group_ids  = [aws_security_group.vpc_endpoints[0].id]
  private_dns_enabled = true

  tags = merge(var.tags, {
    Name = "${var.name}-${replace(each.key, ".", "-")}-vpce"
  })
}

resource "aws_vpc_endpoint" "s3" {
  count = var.enable_vpc_endpoints ? 1 : 0

  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${data.aws_region.current.name}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = values(aws_route_table.private)[*].id

  tags = merge(var.tags, {
    Name = "${var.name}-s3-vpce"
  })
}

data "aws_ami" "amazon_linux" {
  count       = var.enable_ssm_bastion ? 1 : 0
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
}

resource "aws_iam_role" "bastion" {
  count = var.enable_ssm_bastion ? 1 : 0

  name = "${var.name}-ssm-bastion"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "bastion_ssm" {
  count = var.enable_ssm_bastion ? 1 : 0

  role       = aws_iam_role.bastion[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

data "aws_iam_policy_document" "bastion_eks_describe_cluster" {
  count = var.enable_ssm_bastion && length(var.bastion_eks_describe_cluster_arns) > 0 ? 1 : 0

  statement {
    effect    = "Allow"
    actions   = ["eks:DescribeCluster"]
    resources = var.bastion_eks_describe_cluster_arns
  }
}

resource "aws_iam_role_policy" "bastion_eks_describe_cluster" {
  count = var.enable_ssm_bastion && length(var.bastion_eks_describe_cluster_arns) > 0 ? 1 : 0

  name   = "${var.name}-ssm-bastion-describe-eks"
  role   = aws_iam_role.bastion[0].id
  policy = data.aws_iam_policy_document.bastion_eks_describe_cluster[0].json
}

resource "aws_iam_instance_profile" "bastion" {
  count = var.enable_ssm_bastion ? 1 : 0

  name = "${var.name}-ssm-bastion"
  role = aws_iam_role.bastion[0].name
}

resource "aws_security_group" "bastion" {
  #checkov:skip=CKV2_AWS_5: Attached to the SSM bastion EC2 instance through vpc_security_group_ids.
  count = var.enable_ssm_bastion ? 1 : 0

  name        = "${var.name}-ssm-bastion"
  description = "SSM-only bastion without inbound access"
  vpc_id      = aws_vpc.this.id

  egress {
    description = "HTTPS outbound for SSM, EKS API, AWS APIs, and package downloads"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "DNS UDP to the VPC resolver"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = [aws_vpc.this.cidr_block]
  }

  egress {
    description = "DNS TCP to the VPC resolver"
    from_port   = 53
    to_port     = 53
    protocol    = "tcp"
    cidr_blocks = [aws_vpc.this.cidr_block]
  }

  tags = merge(var.tags, {
    Name = "${var.name}-ssm-bastion"
  })
}

resource "aws_instance" "bastion" {
  count = var.enable_ssm_bastion ? 1 : 0

  ami                         = data.aws_ami.amazon_linux[0].id
  instance_type               = var.bastion_instance_type
  subnet_id                   = values(aws_subnet.private)[0].id
  vpc_security_group_ids      = [aws_security_group.bastion[0].id]
  iam_instance_profile        = aws_iam_instance_profile.bastion[0].name
  associate_public_ip_address = false
  ebs_optimized               = true
  monitoring                  = true
  user_data_replace_on_change = true

  user_data = templatefile("${path.module}/templates/bastion-user-data.sh.tftpl", {
    kubectl_version          = var.bastion_kubectl_version
    kubectl_fallbacks        = var.bastion_kubectl_fallbacks
    eks_cluster_name         = var.bastion_eks_cluster_name != null ? var.bastion_eks_cluster_name : ""
    aws_region               = local.bastion_eks_region
    kubernetes_auth_role_arn = var.bastion_kubernetes_auth_role_arn != null ? var.bastion_kubernetes_auth_role_arn : ""
  })

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    encrypted   = true
    volume_size = var.bastion_root_volume_size
    volume_type = "gp3"
  }

  tags = merge(var.tags, {
    Name = "${var.name}-ssm-bastion"
  })
}
