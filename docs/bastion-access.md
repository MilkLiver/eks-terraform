# Bastion Access Modes

The bastion exists to provide a private network path to the EKS API without
opening EC2 inbound access. It has no public IP and no inbound security group
rules. Operators access it through AWS Systems Manager Session Manager.

## Mode 1: Bastion Default Role Operates EKS

Set this in `environments/dev/core.tfvars`:

```hcl
enable_bastion_cluster_admin_access = true
```

Terraform then creates and wires:

- Bastion instance role: `eks-platform-dev-ssm-bastion`
- Bastion EKS operator role: `eks-platform-dev-bastion-eks-operator`
- IAM permission for the bastion role to assume the operator role
- EKS access entry for the operator role
- Bastion user data that installs AWS CLI and kubectl
- `/etc/eks-platform/kubeconfig`
- default kubeconfigs for `root` and `ec2-user`

This mode is convenient for operations directly on the bastion:

```bash
kubectl get nodes
```

Use it only when the bastion host itself is an approved operational endpoint.

## Mode 2: Use Your Own Identity Through the Bastion Network Path

Set:

```hcl
enable_bastion_cluster_admin_access = false
```

Then grant EKS access to your own role:

```hcl
cluster_admin_principal_arns = [
  "arn:aws:iam::<account-id>:role/<your-eks-admin-role>"
]
```

or use the dedicated cluster admin role pattern:

```hcl
create_cluster_admin_role = true
cluster_admin_role_trusted_principal_arns = [
  "arn:aws:iam::<account-id>:role/<trusted-sso-or-deployer-role>"
]
```

In this mode, the bastion is only a network tunnel. Your local AWS identity gets
the Kubernetes token:

```powershell
.\scripts\aws\start-eks-ssm-tunnel.ps1 `
  -BastionInstanceId <bastion-instance-id> `
  -EksEndpointHost <private-eks-api-host> `
  -Profile <your-aws-profile>

aws eks update-kubeconfig `
  --region ap-northeast-1 `
  --name eks-platform-dev `
  --role-arn arn:aws:iam::<account-id>:role/<your-eks-admin-role>

kubectl --kubeconfig .\.tmp\eks-platform-dev.kubeconfig get nodes
```

This is usually preferred for human access because Kubernetes authentication is
bound to the operator's own IAM role rather than the EC2 instance profile.

## Recommended Choice

- Use Mode 2 for normal human or CI/CD access.
- Use Mode 1 only for environments where running `kubectl` on the bastion is an
  explicit operational requirement.
- In both modes, keep the EKS endpoint private-only and keep the bastion security
  group inbound rules empty.
