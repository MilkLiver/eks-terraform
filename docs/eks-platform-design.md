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
environments/dev/core
  AWS-only core stack. Creates VPC, subnets, route tables, NAT, endpoints,
  bastion, IAM, EKS, node groups, EFS, CloudWatch Observability, and optional budget.

environments/dev/addons
  Kubernetes/Helm stack. Must run from inside the VPC or a connected network
  because the EKS API endpoint is private-only.

modules/network
  VPC, public/private subnets, route tables, NAT, VPC endpoints, SSM bastion.

modules/eks
  EKS cluster, KMS encryption, control plane logs, access entries, managed node groups,
  and AWS core EKS add-ons.

modules/storage
  EFS, mount targets, EFS CSI IAM/add-on, EBS CSI IAM/add-on.

modules/observability
  Amazon CloudWatch Observability EKS add-on using IRSA, plus CloudWatch
  dashboard and Container Insights metric alarms.

modules/ingress
  AWS Load Balancer Controller using Helm and IRSA.

modules/kubernetes-storage
  Kubernetes StorageClasses for EFS and gp3.

modules/finops
  Optional AWS Budgets monthly cost guardrail.

environments/state-backend
  Optional bootstrap stack for S3 remote state, S3 native lock files, and KMS encryption.

tests/dev/smoke
  Dev manifests plus Linux shell and Windows PowerShell helpers for nginx ingress
  and StorageClass validation.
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

## Security

- EKS secrets are encrypted with a dedicated KMS key.
- EKS control plane logs are sent to CloudWatch.
- EC2 instances require IMDSv2.
- Nodes and bastion use encrypted gp3 root volumes.
- The bastion has no inbound security group rules and is accessed through SSM Session Manager.
- The bastion can reach the private EKS API endpoint through a security-group-to-security-group rule on TCP 443. This is private VPC traffic only and does not expose EC2 to inbound internet access.
- IAM roles are scoped by purpose: EKS cluster role, node role, CSI roles, CloudWatch Observability role, and AWS Load Balancer Controller role.
- Kubernetes access uses EKS access entries instead of granting bootstrap cluster creator admin access.
- Cluster admin and read-only viewer IAM principals are configured separately through `cluster_admin_principal_arns` and `cluster_viewer_principal_arns`.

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

Local state is supported for isolated development and validation. For team collaboration, use the optional `environments/state-backend` stack to create:

- S3 state bucket
- S3 native lockfile support with `use_lockfile = true`
- KMS encryption key

Terraform does not allow backend configuration to be controlled by normal variables, so enabling remote state is an explicit operational step using `backend.hcl`. See [Terraform state and team collaboration](terraform-state.md).

## Smoke Tests

Smoke test manifests and scripts are kept under environment-specific directories such as `tests/dev/smoke`:

- `nginx-ingress.yaml` validates AWS Load Balancer Controller by creating a short-lived internet-facing ALB.
- `storageclass.yaml` validates `gp3` and `efs-sc` by binding PVCs and writing test files from pods.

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
