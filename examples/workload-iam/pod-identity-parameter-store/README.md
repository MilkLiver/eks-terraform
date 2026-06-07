# EKS Pod Identity for Parameter Store

This example gives one Kubernetes service account read access to one Systems
Manager Parameter Store path. Use this pattern per service instead of granting
Parameter Store permissions to the EKS node role.

Run it from a host that can reach the private EKS API endpoint, such as the
addons phase runner, SSM tunnel, VPN, Direct Connect, or another connected
private network.

Example input:

```hcl
cluster_name         = "eks-platform-dev"
namespace            = "orders"
service_account_name = "orders-api"
parameter_path       = "/eks-platform/dev/orders-api"
```

The workload should run with service account `orders/orders-api` and read only
parameters below `/eks-platform/dev/orders-api/*`.

For `SecureString` parameters encrypted with a customer managed KMS key, set
`parameter_kms_key_arn` so the role can call `kms:Decrypt` through SSM.
