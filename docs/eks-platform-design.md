# EKS Platform Design

## Purpose

This Terraform project builds a reusable Amazon EKS platform for a clean AWS account. It creates the required AWS networking, security, IAM, EKS, node groups, storage, ingress, observability, and optional FinOps guardrails.

Deployment to AWS must not be run automatically. Any command that can create, update, delete, or query live AWS deployment state for rollout purposes must wait for explicit approval.

## Architecture

```mermaid
flowchart TB
  user["Operator / CI runner"] --> ssm["SSM Session Manager"]
  ssm --> bastion["Private SSM Bastion"]
  bastion --> eksapi["Private EKS API Endpoint"]

  subgraph aws["AWS Account / Region"]
    subgraph vpc["Dedicated VPC"]
      subgraph pub["Public Subnets across 2+ AZs"]
        igw["Internet Gateway"]
        nat["NAT Gateway(s)"]
        albpub["Optional internet-facing ALB/NLB"]
      end

      subgraph priv["Private Subnets across 2+ AZs"]
        eksapi
        infra["Infra Managed Node Group"]
        worker["Worker Managed Node Group"]
        efsmt["EFS Mount Targets"]
        vpce["VPC Endpoints"]
        albinternal["Internal ALB/NLB"]
      end
    end

    eks["Amazon EKS Control Plane"]
    efs["Amazon EFS"]
    cw["Amazon CloudWatch / Container Insights"]
    xray["AWS X-Ray"]
    budget["Optional AWS Budget"]
  end

  eks --> eksapi
  infra --> vpce
  worker --> vpce
  infra --> efsmt
  worker --> efsmt
  efsmt --> efs
  vpce --> cw
  vpce --> xray
  vpce --> eks
  infra --> albinternal
  worker --> albinternal
  infra --> albpub
  worker --> albpub
  budget --> cw
```

## Terraform Layout

```text
stacks/core
  AWS-only core stack. Creates VPC, subnets, route tables, NAT, endpoints,
  bastion, IAM, EKS, node groups, EFS, CloudWatch Observability, and optional budget.

stacks/addons
  Kubernetes/Helm stack. Must run from inside the VPC or a connected network
  because the EKS API endpoint is private-only.

modules/network
  VPC, public/private subnets, route tables, NAT, VPC endpoints, SSM bastion.

modules/eks
  EKS cluster, KMS encryption, control plane logs, access entries, managed node groups,
  custom node security group, and AWS core EKS add-ons.

modules/security
  Cross-module security groups and least-privilege security group rules, including
  EKS node access to EFS and optional SSM bastion access to the private EKS API.

modules/storage
  EFS, mount targets, EFS CSI IAM/add-on, EBS CSI IAM/add-on. Storage consumes
  security group IDs from the security module instead of owning network policy.

modules/observability
  Amazon CloudWatch Observability EKS add-on using IRSA, plus CloudWatch
  dashboard and Container Insights metric alarms.

modules/ingress
  AWS Load Balancer Controller using Helm and IRSA.

modules/kubernetes-storage
  Kubernetes StorageClasses for EFS and gp3.

modules/finops
  Optional AWS Budgets monthly cost guardrail.

scripts/terraform
  Shared Terraform deployment runner for every environment and stack. The
  environment directories keep Terraform configuration and variables; deployment
  flow is not copied per environment.

scripts/aws
  Shared AWS helper scripts, including SSM port-forward setup for private EKS
  API access from an operator workstation.

scripts/smoke
  Shared smoke-test runner that dispatches to the selected environment and test
  item.

stacks/state-backend
  Optional bootstrap stack for S3 remote state, S3 native lock files, and KMS encryption.

tests/smoke
  Smoke tests grouped by capability. Each test keeps Kubernetes manifests under
  manifests/ and executable helpers under scripts/. Use scripts/smoke as the
  common command entrypoint.
```

## Deployment Flow

```mermaid
sequenceDiagram
  participant O as Operator
  participant T as Terraform core
  participant AWS as AWS APIs
  participant VPC as Private VPC
  participant K8S as Private EKS API
  participant A as Terraform addons

  O->>T: terraform init/validate locally
  Note over O,T: No AWS deployment without approval
  O->>T: Approve terraform plan/apply
  T->>AWS: Create AWS infrastructure
  AWS->>VPC: VPC, subnets, endpoints, EKS, nodes, EFS
  O->>VPC: Connect via SSM bastion or private runner
  O->>A: Approve addons apply
  A->>K8S: Install ingress controller and StorageClasses
```

## Networking

- The VPC is created by Terraform and is suitable for a clean AWS account.
- At least two Availability Zones are required; the default uses the first three available AZs in the selected region.
- Public subnets are tagged for internet-facing AWS load balancers.
- Private subnets are tagged for internal AWS load balancers and EKS/Karpenter discovery.
- EKS nodes run in private subnets.
- The EKS API endpoint is private-only.
- VPC endpoints are enabled by default for AWS service access from private subnets.
- NAT defaults to one gateway per AZ for high availability. Non-production environments can set `nat_gateway_strategy = "single"` to lower fixed NAT cost.

## AWS Tagging Strategy

AWS labels are represented by AWS resource tags and are configured from
environment variable files.

Core and addons resources inherit:

- `Project` from `project`
- `ProjectId` from `project_id` when set
- `Environment` from `environment`
- `ManagedBy = terraform`

The optional state backend inherits:

- `Project` from `project`
- `ProjectId` from `project_id` when set
- `Environment` from `environment` when set
- `ManagedBy = terraform`
- `Purpose = terraform-state`

Teams can add or override tags through the `tags` map in each environment
tfvars file:

```hcl
project    = "eks-platform"
project_id = "EKS-PLATFORM-DEV"

tags = {
  Owner      = "platform-team"
  CostCenter = "engineering"
}
```

The root modules configure AWS provider `default_tags`, and child modules also
receive the merged tag map. Most AWS resources created by this project are
taggable and inherit these values. Some service attachment resources do not
support tags; where AWS creates resources indirectly, this project tags what can
be addressed explicitly, including the EKS-managed cluster primary security
group.

## Security

- EKS secrets are encrypted with a dedicated KMS key.
- EKS control plane logs are sent to CloudWatch.
- EC2 instances require IMDSv2.
- Nodes and bastion use encrypted gp3 root volumes.
- The bastion has no inbound security group rules and is accessed through SSM Session Manager.
- The bastion can reach the private EKS API endpoint through a security-group-to-security-group rule on TCP 443. This is private VPC traffic only and does not expose EC2 to inbound internet access.
- The bastion bootstrap installs and enables `amazon-ssm-agent`, installs `awscli` and `kubectl`, writes `/usr/local/bin/eks-platform-kubeconfig`, and attempts to create `/etc/eks-platform/kubeconfig` for the private EKS endpoint.
- IAM roles are scoped by purpose: EKS cluster role, node role, CSI roles, CloudWatch Observability role, and AWS Load Balancer Controller role.
- Security group ownership is separated by responsibility: network-owned SGs for VPC endpoints and the SSM bastion, security-owned SGs/rules for cross-module traffic such as node-to-EFS and bastion-to-EKS-API, and storage-owned resources only consume the EFS SG ID.
- EKS managed node groups attach both the EKS cluster primary security group
  and a purpose-specific custom node security group named `${cluster_name}-node`.
- The EKS-managed cluster primary security group is tagged explicitly through Terraform with the shared cost allocation tags, because it is created by the EKS service instead of by an `aws_security_group` resource in this codebase.
- Kubernetes access uses EKS access entries instead of granting bootstrap cluster creator admin access.
- Cluster admin and read-only viewer IAM principals are configured separately through `cluster_admin_principal_arns` and `cluster_viewer_principal_arns`.
- For human or CI/CD access, prefer enabling `create_cluster_admin_role` and
  allowing a trusted SSO/deployer role to assume that dedicated EKS admin role.
  EKS access entries do not grant access to IAM groups directly; groups should
  grant `sts:AssumeRole` to a role, and the role should be the EKS principal.
- The SSM bastion remains a network path to the private EKS API by default. Set
  `enable_bastion_cluster_admin_access = true` only when operators intentionally
  run `kubectl` on the bastion host itself; this grants the bastion role an EKS
  access entry and `eks:DescribeCluster` for kubeconfig bootstrap.

### Workload Security Groups

- If another AWS service or VPC workload needs to allow traffic from Pods running
  on the EKS managed node groups, allow inbound from the custom node security
  group output by `module.eks.node_security_group_id`.
- The custom node security group is named `${cluster_name}-node` and is attached
  to infra and worker managed node groups through their launch templates.
- The launch templates also attach the EKS cluster primary security group,
  output by `module.eks.cluster_security_group_id`, because EKS does not
  automatically attach the cluster security group when custom security groups
  are specified in a managed node group's launch template.
- Use the custom node security group as the source SG for target services such
  as RDS, ElastiCache, OpenSearch, self-managed EC2 services, or private NLB
  targets when those services need to accept Pod-originated traffic.
- For stricter per-Pod network isolation in the future, enable and design for
  Amazon VPC CNI security groups for Pods, then allow the pod-specific security
  group on the target service instead of the node security group.
- Do not open target service security groups to broad VPC CIDRs unless the
  service explicitly needs subnet-wide access. Prefer SG-to-SG rules for
  traceable least privilege.

### Workload AWS IAM

- Do not add application AWS permissions to the EKS node IAM role.
- Give each application its own Kubernetes ServiceAccount and IAM role.
- Prefer EKS Pod Identity for new workloads because this cluster installs the
  `eks-pod-identity-agent` add-on. IRSA remains valid for controllers or
  workloads that require it.
- For Parameter Store, scope IAM to one service path, for example
  `/eks-platform/dev/orders-api/*`. If parameters are `SecureString` values
  encrypted with a customer managed KMS key, also grant `kms:Decrypt` on that key.

Minimal Terraform example:

```hcl
module "orders_api_parameter_access" {
  source = "../../../examples/workload-iam/pod-identity-parameter-store"

  cluster_name         = var.cluster_name
  namespace            = "orders"
  service_account_name = "orders-api"
  parameter_path       = "/eks-platform/dev/orders-api"
}
```

## Shared Deployment Scripts

Deployment commands are intentionally separated from environment directories:

- `stacks/<stack>` stores the single Terraform root module for each stack.
- `environments/<env>/<stack>.tfvars` stores environment inputs and is ignored by git.
- `environments/<env>/common.tfvars.example` stores shared environment values.
- `environments/<env>/<stack>.tfvars.example` stores reusable stack examples.
- `scripts/terraform/run.ps1` and `scripts/terraform/run.sh` provide the common `init`, `validate`, `plan`, `apply`, `destroy`, `output`, and `state-list` entrypoint.
- `scripts/aws/start-eks-ssm-tunnel.ps1` and `.sh` provide the common private endpoint tunnel helper.
- `scripts/smoke/run.ps1` and `.sh` provide the common smoke-test entrypoint.
- `scripts/platform/apply.ps1` and `.sh` orchestrate core + SSM tunnel + addons as a single operator command.
- `scripts/platform/destroy.ps1` and `.sh` destroy addons + core in order. Test-only Pod Identity fixtures live under `tests/smoke/pod-identity-fixtures` and should be destroyed with their own fixture scripts before platform destroy.

Example PowerShell flow:

```powershell
.\scripts\platform\apply.ps1 -Environment dev -Profile <aws-profile>
```

Manual PowerShell flow:

```powershell
.\scripts\terraform\run.ps1 -Environment dev -Stack core -Action init
.\scripts\terraform\run.ps1 -Environment dev -Stack core -Action validate
.\scripts\terraform\run.ps1 -Environment dev -Stack core -Action plan -PlanFile tfplan
.\scripts\terraform\run.ps1 -Environment dev -Stack core -Action apply -PlanFile tfplan

.\scripts\aws\start-eks-ssm-tunnel.ps1 `
  -BastionInstanceId <bastion-instance-id> `
  -EksEndpointHost <private-eks-endpoint-host> `
  -Profile <aws-profile>

.\scripts\terraform\run.ps1 -Environment dev -Stack addons -Action init
.\scripts\terraform\run.ps1 -Environment dev -Stack addons -Action validate
.\scripts\terraform\run.ps1 -Environment dev -Stack addons -Action plan -PlanFile tfplan
.\scripts\terraform\run.ps1 -Environment dev -Stack addons -Action apply -PlanFile tfplan
```

Example Linux flow:

```bash
./scripts/platform/apply.sh --environment dev --profile <aws-profile>
```

Manual Linux flow:

```bash
./scripts/terraform/run.sh --environment dev --stack core --action init
./scripts/terraform/run.sh --environment dev --stack core --action validate
./scripts/terraform/run.sh --environment dev --stack core --action plan --plan-file tfplan
./scripts/terraform/run.sh --environment dev --stack core --action apply --plan-file tfplan

./scripts/aws/start-eks-ssm-tunnel.sh \
  --bastion-instance-id <bastion-instance-id> \
  --eks-endpoint-host <private-eks-endpoint-host> \
  --profile <aws-profile>

./scripts/terraform/run.sh --environment dev --stack addons --action init
./scripts/terraform/run.sh --environment dev --stack addons --action validate
./scripts/terraform/run.sh --environment dev --stack addons --action plan --plan-file tfplan
./scripts/terraform/run.sh --environment dev --stack addons --action apply --plan-file tfplan
```

Destroy order after smoke testing:

```powershell
.\scripts\platform\destroy.ps1 -Environment dev -Profile <aws-profile>
```

Manual destroy order:

```powershell
.\scripts\smoke\run.ps1 -Environment dev -Test ingress -Action cleanup
.\scripts\smoke\run.ps1 -Environment dev -Test storageclass -Action cleanup
.\scripts\smoke\run.ps1 -Environment dev -Test parameter-store -Action cleanup
.\scripts\smoke\run.ps1 -Environment dev -Test pod-identity-role -Action cleanup

.\tests\smoke\pod-identity-fixtures\scripts\destroy-windows.ps1 -Environment dev -Profile <aws-profile>
.\scripts\terraform\run.ps1 -Environment dev -Stack addons -Action destroy -AutoApprove
.\scripts\terraform\run.ps1 -Environment dev -Stack core -Action destroy -AutoApprove
```

The workload then runs with service account `orders/orders-api` and can read
only parameters below `/eks-platform/dev/orders-api/*`.
Run this pattern from the addons phase or a workload Terraform root module that
has both AWS API access and Kubernetes API access to the private cluster.

For any other AWS service, bind the service account to a workload-specific IAM
role with the exact permissions needed:

```hcl
module "orders_api_aws_role" {
  source = "../../../examples/workload-iam/pod-identity-service-role"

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

If a centralized platform team creates IAM roles separately, set
`existing_role_arn` in `examples/workload-iam/pod-identity-service-role` and ensure that the
existing role trusts `pods.eks.amazonaws.com`.

## Node Groups

```mermaid
flowchart LR
  subgraph eks["EKS Data Plane"]
    infra["infra node group\nlabel: nodepool=infra\ntaint: CriticalAddonsOnly=true:NoSchedule"]
    worker["worker node group\nlabel: nodepool=worker"]
  end

  coredns["CoreDNS"] --> infra
  ebs["EBS CSI Controller"] --> infra
  lbc["AWS Load Balancer Controller"] --> infra
  apps["Application workloads"] --> worker
```

- Infra nodes host platform components.
- Worker nodes host application workloads.
- Infra node scaling requires at least one node.
- Worker node capacity can be On-Demand or Spot.
- Managed node groups use autoscaler-friendly tags.
- Managed node group launch templates attach a custom node security group for
  workload-source SG rules and the EKS cluster primary security group for
  required cluster-to-node communication.
- Terraform ignores node group `desired_size` after creation so manual or autoscaler changes are not immediately reverted.

## Ingress

- AWS Load Balancer Controller is installed by the `addons` stack.
- Public or internal load balancers are selected by Kubernetes annotations on Ingress or Service resources.
- Public subnets have `kubernetes.io/role/elb = 1`.
- Private subnets have `kubernetes.io/role/internal-elb = 1`.

## Storage

- EFS is created with encryption enabled.
- EFS mount targets are created across private subnets.
- EFS CSI driver is installed as an AWS EKS add-on.
- EBS CSI driver is installed as an AWS EKS add-on.
- `efs-sc` supports dynamic EFS access point provisioning for ReadWriteMany-style workloads.
- `gp3` is created as the default StorageClass for block volumes.
- EFS lifecycle transition to Infrequent Access is configurable for FinOps.

## Observability

- Amazon CloudWatch Observability EKS add-on is installed in the core stack.
- It enables Container Insights with enhanced observability.
- It sends infrastructure metrics, container logs, and supported tracing telemetry to CloudWatch and AWS X-Ray.
- Terraform creates an EKS metrics dashboard and alarms for average node CPU, average node memory, and low cluster node count.
- Alarm action ARNs are configurable through variables and default to an empty list so teams can attach SNS or incident-management actions per environment.
- Required AWS managed policies are attached to the IRSA role:
  - `CloudWatchAgentServerPolicy`
  - `AWSXrayWriteOnlyAccess`
- VPC endpoints include `logs`, `monitoring`, and `xray`.

## FinOps

- All resources inherit common cost allocation tags.
- NAT strategy is configurable.
- Worker node capacity type can be changed to Spot for interruption-tolerant workloads.
- EKS control plane log retention is configurable.
- EFS lifecycle transition and backup are configurable.
- Optional AWS Budgets monthly budget can send email notifications.
- Node group `min`, `desired`, and `max` values are variables for right-sizing and autoscaling.

## Reuse Guidance

To create another EKS cluster in the same or another AWS account, provide a different combination of:

- `project`
- `environment`
- `aws_region`
- `vpc_cidr`
- optional explicit `public_subnet_cidrs`
- optional explicit `private_subnet_cidrs`
- account-specific `cluster_admin_principal_arns`
- cost and capacity parameters

For team use, configure a remote S3 backend with `use_lockfile = true` per environment.

## Terraform State

Local state is supported for isolated development and validation. For team collaboration, use the optional `stacks/state-backend` stack to create:

- S3 state bucket
- S3 native lockfile support with `use_lockfile = true`
- KMS encryption key

Terraform does not allow backend configuration to be controlled by normal variables, so enabling remote state is an explicit operational step using `backend.hcl`. See [Terraform state and team collaboration](terraform-state.md).

## Smoke Tests

Smoke test assets are kept under `tests/smoke`, grouped by capability. Each
test separates Kubernetes manifests from executable helper scripts. Run them
through the shared `scripts/smoke` wrapper:

- `ingress/nginx-ingress.yaml` validates AWS Load Balancer Controller by creating a short-lived internet-facing ALB.
- `storageclass/storageclass.yaml` validates `gp3` and `efs-sc` by binding PVCs and writing test files from pods.
- `parameter-store/parameter-store-pod-identity.yaml` validates that one service account can
  read its assigned Parameter Store path through EKS Pod Identity. Apply the
  matching IAM role, policy, and `aws_eks_pod_identity_association` first; see
  `examples/workload-iam/pod-identity-parameter-store`.
- `pod-identity-role/pod-identity-role.yaml` validates that one service account can assume its
  associated workload IAM role and call AWS APIs. Apply the matching
  `aws_eks_pod_identity_association` first; see
  `examples/workload-iam/pod-identity-service-role`.

Delete smoke test namespaces after validation. Because `efs-sc` uses `Retain`, disposable EFS test PVs and access points can require explicit cleanup.

## Approval Rule

These local commands are allowed without AWS deployment approval:

- `terraform fmt`
- `terraform init -backend=false`
- `terraform validate`
- reading and editing local files

These commands require explicit approval before execution:

- `terraform plan` when it contacts AWS for deployment validation
- `terraform apply`
- `terraform destroy`
- AWS CLI commands that create, update, delete, or inspect live deployment state for rollout decisions
- any operation that can create resources, change resources, delete resources, or incur AWS cost
environments/dev
  Environment input files only, such as common.tfvars.example,
  core.tfvars.example, addons.tfvars.example, and
  state-backend.tfvars.example. Real .tfvars files are git ignored.
