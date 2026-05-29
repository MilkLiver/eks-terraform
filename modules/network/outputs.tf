output "vpc_id" {
  value = aws_vpc.this.id
}

output "vpc_cidr_block" {
  value = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  value = values(aws_subnet.public)[*].id
}

output "private_subnet_ids" {
  value = values(aws_subnet.private)[*].id
}

output "bastion_instance_id" {
  value = try(aws_instance.bastion[0].id, null)
}

output "bastion_role_arn" {
  value = try(aws_iam_role.bastion[0].arn, null)
}

output "bastion_security_group_id" {
  value = try(aws_security_group.bastion[0].id, null)
}
