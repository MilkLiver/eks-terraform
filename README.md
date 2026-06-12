# AWS EKS Terraform

This repository provisions a private-endpoint Amazon EKS platform with Terraform.

The design follows the AWS EKS best-practice guidance for private endpoint access, managed node groups, AWS-supported EKS add-ons, subnet tagging for load balancers, and EFS CSI storage. Terraform root modules live once under `stacks/`; environments only provide `*.tfvars` input files.

## Layout

```text
stacks/core               # AWS-only resources: VPC, endpoints, EKS, node groups, EFS, EKS/CloudWatch add-ons
stacks/addons             # Kubernetes/Helm resources plus addon IAM, ingress controller, StorageClass
stacks/state-backend      # Optional S3/KMS remote state bootstrap using S3 native lockfiles
environments/<env>/common.tfvars.example # Shared env values: region, project, environment, common tags
environments/<env>/*.tfvars.example # Stack input values only; copy to ignored .tfvars for local use
scripts/terraform         # Shared Terraform runners, separated from environment config
scripts/platform          # One-command platform apply/destroy orchestration
scripts/aws               # Shared AWS helper scripts, including SSM tunnel setup
scripts/smoke             # Shared smoke-test runner
modules/network           # VPC, private/public subnets, NAT, VPC endpoints, SSM bastion
modules/eks               # EKS cluster, managed infra/worker node groups, IAM, core add-ons
modules/security          # Cross-module security groups and least-privilege SG rules
modules/storage           # EFS and EFS CSI IAM/add-on
modules/observability     # CloudWatch Observability add-on, dashboard, and metric alarms
modules/ingress           # AWS Load Balancer Controller via Helm
modules/kubernetes-storage # EFS StorageClass
modules/finops            # Optional monthly AWS Budget
examples/workload-iam/pod-identity-parameter-store # Per-service Parameter Store access with EKS Pod Identity
examples/workload-iam/pod-identity-service-role # Generic per-service AWS role binding with EKS Pod Identity
tests/smoke               # Smoke tests grouped by capability, with manifests/scripts separated
tests/smoke/pod-identity-fixtures # Test-only IAM, SSM Parameter, and Pod Identity fixture Terraform
docs                      # Human-readable design, deployment, and operation documents
.agents/skills            # Repo-local AI agent skills from the Codex Agent Framework
.agents/docs              # Agent-only project notes and framework templates
.agents/config            # Agent tool configuration examples
```

## Design Documents

- [Architecture plan](docs/architecture-plan.md)
- [EKS platform design](docs/eks-platform-design.md)
- [Terraform state and team collaboration](docs/terraform-state.md)
- [Deployment guide](docs/deployment.md)
- [Workload IAM and Pod Identity](docs/workload-iam.md)
- [Bastion access modes](docs/bastion-access.md)
- [Smoke test guide](docs/smoke-tests.md)
- [CI security checks](docs/ci-security.md)
- [Codex Agent Framework](.agents/docs/codex-agent-framework/README.md)

## Important Private Endpoint Note

The EKS cluster API endpoint is private-only. Run `stacks/addons` from one of these locations:

- an SSM Session Manager bastion in the VPC,
- a CI/CD runner in the VPC,
- a connected network such as VPN, Direct Connect, or a peered/transit VPC with DNS resolution.

When `enable_bastion_cluster_admin_access = true`, the bastion is also prepared for direct operations: user data installs `awscli` and `kubectl`, grants the bastion role EKS access through Terraform, and writes `/etc/eks-platform/kubeconfig` when the cluster is reachable.

## AWS Tags

AWS labels are implemented as AWS resource tags. Set shared tags in
`environments/<env>/common.tfvars`; stack-specific values stay in the stack
tfvars file, such as `environments/dev/core.tfvars`.

Standard tags:

- `Project`: from `project`
- `ProjectId`: from `project_id` when set
- `Environment`: from `environment`
- `ManagedBy`: always `terraform`
- `Purpose`: used by the optional state backend as `terraform-state`

Add more tags with the `tags` map in `common.tfvars`. Do not set reserved keys
there: `Project`, `ProjectId`, `Environment`, or `ManagedBy`.

```hcl
project    = "eks-platform"
environment = "dev"

tags = {
  Owner      = "platform-team"
  CostCenter = "engineering"
  Service    = "eks-platform"
}
```

The AWS provider `default_tags` applies these to taggable AWS resources, and
modules also receive the same tag map explicitly. Service-created or attachment
resources that do not support tags will not show tags in AWS; the EKS-managed
cluster primary security group is explicitly tagged by Terraform.

## Recommended Apply

1. Configure AWS credentials and choose a region.
2. Copy `environments/<env>/common.tfvars.example` and the relevant stack example
   files to local ignored `.tfvars` files.
3. Set at least one trusted cluster admin path in `environments/dev/core.tfvars`. This is required because bootstrap cluster creator admin is disabled.
4. Run the platform wrapper. It applies `core`, opens an SSM tunnel through the private bastion, generates ignored addons input values from core outputs, then applies `addons`.

PowerShell:

```powershell
.\scripts\platform\apply.ps1 -Environment dev -Profile <aws-profile>
```

Linux:

```bash
./scripts/platform/apply.sh --environment dev --profile <aws-profile>
```

Manual stack-by-stack operations are still supported:

```powershell
.\scripts\terraform\run.ps1 -Environment dev -Stack core -Action init
.\scripts\terraform\run.ps1 -Environment dev -Stack core -Action validate
.\scripts\terraform\run.ps1 -Environment dev -Stack core -Action plan -PlanFile tfplan
.\scripts\terraform\run.ps1 -Environment dev -Stack core -Action apply -PlanFile tfplan

.\scripts\terraform\run.ps1 -Environment dev -Stack addons -Action init
.\scripts\terraform\run.ps1 -Environment dev -Stack addons -Action validate
.\scripts\terraform\run.ps1 -Environment dev -Stack addons -Action plan -PlanFile tfplan
.\scripts\terraform\run.ps1 -Environment dev -Stack addons -Action apply -PlanFile tfplan
```

For a private endpoint workstation workflow, start an SSM tunnel through the private bastion first:

```powershell
.\scripts\aws\start-eks-ssm-tunnel.ps1 `
  -BastionInstanceId <bastion-instance-id> `
  -EksEndpointHost <private-eks-endpoint-host> `
  -Profile <aws-profile>
```

## Recommended Destroy

The platform destroy wrapper destroys addons through the private endpoint path, stops the SSM tunnel, then destroys core. Smoke test resources are managed separately under `tests/smoke`.

PowerShell:

```powershell
.\scripts\platform\destroy.ps1 -Environment dev -Profile <aws-profile>
```

Linux:

```bash
./scripts/platform/destroy.sh --environment dev --profile <aws-profile>
```

If you ran the smoke tests, delete their namespaces first. The EFS smoke test uses a Retain policy, so remove any released test PV and matching EFS access point before destroying EFS.

## Smoke Tests

Reusable smoke test manifests live in `tests/smoke`. Use the shared
runner in `scripts/smoke` so the command shape does not need to be duplicated
for each environment.

Linux:

```bash
./scripts/smoke/run.sh --environment dev --test ingress --action run
./scripts/smoke/run.sh --environment dev --test ingress --action cleanup

./scripts/smoke/run.sh --environment dev --test shared-alb-ingress --action run
./scripts/smoke/run.sh --environment dev --test shared-alb-ingress --action cleanup

./scripts/smoke/run.sh --environment dev --test precreated-alb-targetgroup-binding --action run
./scripts/smoke/run.sh --environment dev --test precreated-alb-targetgroup-binding --action cleanup

./scripts/smoke/run.sh --environment dev --test storageclass --action run
./scripts/smoke/run.sh --environment dev --test storageclass --action cleanup

./scripts/smoke/run.sh --environment dev --test parameter-store --action run
./scripts/smoke/run.sh --environment dev --test parameter-store --action cleanup

./scripts/smoke/run.sh --environment dev --test pod-identity-role --action run
./scripts/smoke/run.sh --environment dev --test pod-identity-role --action cleanup
```

Windows PowerShell:

```powershell
.\scripts\smoke\run.ps1 -Environment dev -Test ingress -Action run
.\scripts\smoke\run.ps1 -Environment dev -Test ingress -Action cleanup

.\scripts\smoke\run.ps1 -Environment dev -Test shared-alb-ingress -Action run
.\scripts\smoke\run.ps1 -Environment dev -Test shared-alb-ingress -Action cleanup

.\scripts\smoke\run.ps1 -Environment dev -Test precreated-alb-targetgroup-binding -Action run
.\scripts\smoke\run.ps1 -Environment dev -Test precreated-alb-targetgroup-binding -Action cleanup

.\scripts\smoke\run.ps1 -Environment dev -Test storageclass -Action run
.\scripts\smoke\run.ps1 -Environment dev -Test storageclass -Action cleanup

.\scripts\smoke\run.ps1 -Environment dev -Test parameter-store -Action run
.\scripts\smoke\run.ps1 -Environment dev -Test parameter-store -Action cleanup

.\scripts\smoke\run.ps1 -Environment dev -Test pod-identity-role -Action run
.\scripts\smoke\run.ps1 -Environment dev -Test pod-identity-role -Action cleanup
```

The nginx ingress test creates an internet-facing ALB. Keep it short-lived.
The Parameter Store test requires an EKS Pod Identity association for the test
service account; see `examples/workload-iam/pod-identity-parameter-store`.
The generic Pod Identity role test confirms a service account can assume its
associated role and call AWS APIs; see `examples/workload-iam/pod-identity-service-role`.

## Verified Source Basis

- AWS EKS Best Practices Guide: private-only endpoints require management access from inside the VPC or connected networks, private subnets need AWS PrivateLink/gateway endpoints for AWS service access, and private subnets used by internal load balancers need Kubernetes subnet tags.
- AWS EKS add-ons documentation: AWS add-ons are validated and supported by AWS for EKS.
- AWS EFS CSI documentation: AWS recommends installing the EFS CSI driver through the Amazon EKS add-on and using IAM permissions through Pod Identity or IRSA/OIDC.
- AWS Load Balancer Controller documentation: AWS recommends installing the controller and avoiding the legacy in-tree cloud provider for load balancers; Helm is recommended for new EKS users.
- Amazon CloudWatch Container Insights documentation: the Amazon CloudWatch Observability EKS add-on enables Container Insights with enhanced observability and collects infrastructure telemetry plus container logs for EKS.
- AWS EKS Reliability guidance: EKS control planes run across multiple AZs, and managed node groups span the AZs represented by the subnets supplied.
- AWS EKS Cost Optimization guidance: right-size workloads, reduce unused capacity, use autoscaling, and consider lower-cost capacity types such as Spot for interruption-tolerant workloads.
- HashiCorp Terraform module guidance: non-trivial Terraform should be organized with modules, and root modules should call child modules.
- HashiCorp Terraform S3 backend guidance: use S3 native lockfiles with `use_lockfile = true`; DynamoDB-based locking is deprecated and is not created by this project.
