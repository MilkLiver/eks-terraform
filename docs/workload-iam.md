# Workload IAM and Pod Identity

## Rule

Do not put application AWS permissions on the EKS node role. Each application
gets its own Kubernetes ServiceAccount and IAM role.

This project enables the EKS Pod Identity Agent in `stacks/core`, so new
workloads should prefer EKS Pod Identity. IRSA remains valid for controllers or
older workloads that require it.

## Flow

```text
Pod -> Kubernetes ServiceAccount -> aws_eks_pod_identity_association -> IAM Role -> AWS API
```

## Parameter Store Example

Use this when a service needs to read only its own parameters.

```hcl
module "orders_api_parameter_access" {
  source = "../../examples/workload-iam/pod-identity-parameter-store"

  cluster_name         = var.cluster_name
  namespace            = "orders"
  service_account_name = "orders-api"
  parameter_path       = "/eks-platform/dev/orders-api"
}
```

The IAM policy should allow only:

- `ssm:GetParameter`
- `ssm:GetParameters`
- `ssm:GetParametersByPath`

Scope the resources to the exact service path:

```text
arn:aws:ssm:<region>:<account-id>:parameter/eks-platform/dev/orders-api
arn:aws:ssm:<region>:<account-id>:parameter/eks-platform/dev/orders-api/*
```

If parameters are `SecureString` values encrypted by a customer managed KMS key,
also grant `kms:Decrypt` on that key.

Smoke test:

```powershell
.\tests\smoke\pod-identity-fixtures\scripts\apply-windows.ps1 -Environment dev -Profile <aws-profile>
.\scripts\smoke\run.ps1 -Environment dev -Test parameter-store -Action run
```

Expected pod log:

```text
parameter-store-value=parameter-store-smoke-value
parameter-store-ok
```

## Generic Service AWS Role Example

Use this for services that need S3, SQS, DynamoDB, SNS, Secrets Manager, or
another AWS API.

```hcl
module "orders_api_aws_role" {
  source = "../../examples/workload-iam/pod-identity-service-role"

  cluster_name         = var.cluster_name
  namespace            = "orders"
  service_account_name = "orders-api"

  inline_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes"
        ]
        Resource = "arn:aws:sqs:ap-northeast-1:123456789012:orders-dev"
      }
    ]
  })
}
```

If IAM roles are created by a central platform team, use `existing_role_arn` in
`examples/workload-iam/pod-identity-service-role` and ensure that the role trusts
`pods.eks.amazonaws.com`.

Smoke test:

```powershell
.\scripts\smoke\run.ps1 -Environment dev -Test pod-identity-role -Action run
```

Expected pod log includes an assumed-role ARN and:

```text
Value     |  <cloudwatch-metric-value>
pod-identity-role-ok
```

## Target Service Security Groups

When another AWS service must allow traffic from EKS workloads, allow inbound
from the custom EKS node security group:

```text
module.eks.node_security_group_id
```

Use this SG for RDS, ElastiCache, OpenSearch, private EC2 services, or private
NLB targets that need to accept traffic from Pods on managed node groups.

For stricter per-Pod isolation in the future, design for Amazon VPC CNI security
groups for Pods and allow the pod-specific SG instead.
