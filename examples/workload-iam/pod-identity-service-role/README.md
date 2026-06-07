# EKS Pod Identity Service Role Example

This example associates one Kubernetes ServiceAccount with one IAM role through
EKS Pod Identity. Use it for workloads that need AWS permissions beyond
Parameter Store, such as S3, DynamoDB, SQS, SNS, Secrets Manager, or a
cross-account target role.

The preferred pattern is:

- one Kubernetes ServiceAccount per workload
- one IAM role per workload
- least-privilege IAM policies scoped to only the AWS actions and resources the
  workload needs
- no application permissions on the EKS node IAM role

## Create a dedicated role with inline permissions

```hcl
module "orders_api_aws_role" {
  source = "../../../examples/workload-iam/pod-identity-service-role"

  cluster_name         = "eks-platform-dev"
  namespace            = "orders"
  service_account_name = "orders-api"

  inline_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "dynamodb:GetItem",
          "dynamodb:Query",
          "dynamodb:PutItem"
        ]
        Resource = "arn:aws:dynamodb:ap-northeast-1:123456789012:table/orders-dev"
      }
    ]
  })
}
```

## Bind an existing role

```hcl
module "orders_api_existing_role" {
  source = "../../../examples/workload-iam/pod-identity-service-role"

  cluster_name         = "eks-platform-dev"
  namespace            = "orders"
  service_account_name = "orders-api"
  existing_role_arn    = "arn:aws:iam::123456789012:role/orders-api-dev"
}
```

When `existing_role_arn` is set, this example only creates the Kubernetes
namespace, service account, and EKS Pod Identity association. The existing role
must already trust `pods.eks.amazonaws.com` and have the needed AWS permissions.

## Smoke Test

After applying an association for service account
`pod-identity-smoke-test/aws-caller`, run:

```bash
./scripts/smoke/run.sh --environment dev --test pod-identity-role --action run
```

Expected output includes the assumed role ARN and:

```text
Value     |  <cloudwatch-metric-value>
pod-identity-role-ok
```
