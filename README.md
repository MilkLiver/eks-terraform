# AWS EKS Terraform

This repository provisions a private-endpoint Amazon EKS platform with Terraform.

The design follows the AWS EKS best-practice guidance for private endpoint access, managed node groups, AWS-supported EKS add-ons, subnet tagging for load balancers, and EFS CSI storage. It also follows Terraform guidance by splitting AWS infrastructure (`environments/dev/core`) from Kubernetes/Helm resources (`environments/dev/addons`) because a private EKS API endpoint is only reachable from inside the VPC or a connected network.

## Layout

```text
environments/dev/core     # AWS-only resources: VPC, endpoints, EKS, node groups, EFS, EKS/CloudWatch add-ons
environments/dev/addons   # Kubernetes/Helm resources: ingress controller, StorageClass
environments/state-backend # Optional S3/KMS remote state bootstrap using S3 native lock files
modules/network           # VPC, private/public subnets, NAT, VPC endpoints, SSM bastion
modules/eks               # EKS cluster, managed infra/worker node groups, IAM, core add-ons
modules/storage           # EFS and EFS CSI IAM/add-on
modules/observability     # CloudWatch Observability add-on, dashboard, and metric alarms
modules/ingress           # AWS Load Balancer Controller via Helm
modules/kubernetes-storage # EFS StorageClass
modules/finops            # Optional monthly AWS Budget
tests/dev/smoke           # Dev nginx ingress and StorageClass smoke tests
```

## Design Documents

- [Architecture plan](docs/architecture-plan.md)
- [EKS platform design](docs/eks-platform-design.md)
- [Terraform state and team collaboration](docs/terraform-state.md)

## Important Private Endpoint Note

The EKS cluster API endpoint is private-only. Run `environments/dev/addons` from one of these locations:

- an SSM Session Manager bastion in the VPC,
- a CI/CD runner in the VPC,
- a connected network such as VPN, Direct Connect, or a peered/transit VPC with DNS resolution.

## Apply Order

1. Configure AWS credentials and choose a region.
2. Copy `environments/dev/core/terraform.tfvars.example` to `terraform.tfvars` and set at least one `cluster_admin_principal_arns` entry. This is required because bootstrap cluster creator admin is disabled.
3. Apply core:

```bash
cd environments/dev/core
terraform init
terraform plan
terraform apply
```

4. From a host that can reach the private EKS endpoint, copy `environments/dev/addons/terraform.tfvars.example` to `terraform.tfvars`, fill values from core outputs, then apply:

```bash
cd environments/dev/addons
terraform init
terraform plan
terraform apply
```

## Destroy Order

Destroy Kubernetes/Helm resources before the AWS core stack:

```bash
cd environments/dev/addons
terraform destroy

cd ../core
terraform destroy
```

If you ran the smoke tests, delete their namespaces first. The EFS smoke test uses a Retain policy, so remove any released test PV and matching EFS access point before destroying EFS.

## Smoke Tests

Reusable dev smoke test manifests and helpers live in `tests/dev/smoke`:

Linux:

```bash
./tests/dev/smoke/linux/run-nginx-ingress.sh
./tests/dev/smoke/linux/cleanup-nginx-ingress.sh

./tests/dev/smoke/linux/run-storageclass.sh
./tests/dev/smoke/linux/cleanup-storageclass.sh
```

Windows PowerShell:

```powershell
.\tests\dev\smoke\windows\run-nginx-ingress.ps1
.\tests\dev\smoke\windows\cleanup-nginx-ingress.ps1

.\tests\dev\smoke\windows\run-storageclass.ps1
.\tests\dev\smoke\windows\cleanup-storageclass.ps1
```

The nginx ingress test creates an internet-facing ALB. Keep it short-lived.

## Verified Source Basis

- AWS EKS Best Practices Guide: private-only endpoints require management access from inside the VPC or connected networks, private subnets need AWS PrivateLink/gateway endpoints for AWS service access, and private subnets used by internal load balancers need Kubernetes subnet tags.
- AWS EKS add-ons documentation: AWS add-ons are validated and supported by AWS for EKS.
- AWS EFS CSI documentation: AWS recommends installing the EFS CSI driver through the Amazon EKS add-on and using IAM permissions through Pod Identity or IRSA/OIDC.
- AWS Load Balancer Controller documentation: AWS recommends installing the controller and avoiding the legacy in-tree cloud provider for load balancers; Helm is recommended for new EKS users.
- Amazon CloudWatch Container Insights documentation: the Amazon CloudWatch Observability EKS add-on enables Container Insights with enhanced observability and collects infrastructure telemetry plus container logs for EKS.
- AWS EKS Reliability guidance: EKS control planes run across multiple AZs, and managed node groups span the AZs represented by the subnets supplied.
- AWS EKS Cost Optimization guidance: right-size workloads, reduce unused capacity, use autoscaling, and consider lower-cost capacity types such as Spot for interruption-tolerant workloads.
- HashiCorp Terraform module guidance: non-trivial Terraform should be organized with modules, and root modules should call child modules.
- HashiCorp Terraform S3 backend guidance: use S3 native lock files with `use_lockfile = true`; DynamoDB-based locking is deprecated and is not created by this project.
