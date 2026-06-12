resource "aws_security_group" "efs" {
  #checkov:skip=CKV2_AWS_5: Attached to EFS mount targets in the storage module through aws_efs_mount_target.security_groups.

  name        = "${var.name}-efs"
  description = "Allow NFS from EKS nodes"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${var.name}-efs"
  })
}

resource "aws_vpc_security_group_ingress_rule" "efs_nfs_from_nodes" {
  security_group_id            = aws_security_group.efs.id
  referenced_security_group_id = var.node_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 2049
  to_port                      = 2049
  description                  = "Allow NFS from EKS nodes to EFS mount targets"
}

resource "aws_vpc_security_group_ingress_rule" "bastion_to_cluster_api" {
  count = var.enable_ssm_bastion ? 1 : 0

  security_group_id            = var.cluster_security_group_id
  referenced_security_group_id = var.bastion_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  description                  = "Allow private SSM bastion to reach the private EKS API endpoint"
}
