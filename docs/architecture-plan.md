# EKS Terraform Architecture Plan

## Verified References

- AWS EKS Best Practices Guide: https://docs.aws.amazon.com/eks/latest/best-practices/introduction.html
- Amazon EKS Kubernetes version lifecycle and currently available standard-support versions: https://docs.aws.amazon.com/eks/latest/userguide/kubernetes-versions.html
- Amazon EKS platform versions and patch versions: https://docs.aws.amazon.com/eks/latest/userguide/platform-versions.html
- EKS VPC and subnet considerations: https://docs.aws.amazon.com/eks/latest/best-practices/subnets.html
- EKS add-ons: https://docs.aws.amazon.com/eks/latest/userguide/eks-add-ons.html
- AWS Load Balancer Controller on EKS: https://docs.aws.amazon.com/eks/latest/userguide/aws-load-balancer-controller.html
- Amazon EFS CSI driver on EKS: https://docs.aws.amazon.com/eks/latest/userguide/efs-csi.html
- Monitor cluster data with Amazon CloudWatch: https://docs.aws.amazon.com/eks/latest/userguide/cloudwatch.html
- Container Insights with enhanced observability for Amazon EKS: https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/container-insights-detailed-metrics.html
- EKS Pod Identity: https://docs.aws.amazon.com/eks/latest/userguide/pod-identities.html
- EKS Pod Identity associations: https://docs.aws.amazon.com/eks/latest/userguide/pod-id-association.html
- EKS managed node group launch templates and custom security groups: https://docs.aws.amazon.com/eks/latest/userguide/launch-templates.html
- EKS cluster security group requirements: https://docs.aws.amazon.com/eks/latest/userguide/sec-group-reqs.html
- Systems Manager Parameter Store access control: https://docs.aws.amazon.com/systems-manager/latest/userguide/sysman-paramstore-access.html
- EKS reliability best practices: https://docs.aws.amazon.com/eks/latest/best-practices/reliability.html
- EKS cost optimization for compute and autoscaling: https://docs.aws.amazon.com/eks/latest/best-practices/cost-opt-compute.html
- EKS managed node groups: https://docs.aws.amazon.com/eks/latest/userguide/managed-node-groups.html
- Terraform modules guidance: https://developer.hashicorp.com/terraform/tutorials/modules/module
- Terraform S3 backend: https://developer.hashicorp.com/terraform/language/backend/s3

## Plan

1. Use the latest Amazon EKS standard-support Kubernetes minor version for new clusters. As of 2026-05-31, AWS lists `1.35` as the newest EKS standard-support minor version, with platform patch `1.35.2` shown in the platform version table; dev therefore pins `kubernetes_version = "1.35"` and bastion `kubectl` to `1.35.2`.
2. Build a dedicated VPC for EKS with DNS support, three public subnets, and three private subnets across AZs.
3. Place EKS nodes in private subnets only.
4. Configure the EKS Kubernetes API endpoint as private-only.
5. Provide VPC endpoints for AWS service access from private subnets, including EKS, EKS Auth, STS, EC2, ECR, ELB, CloudWatch Logs, SSM, KMS, Auto Scaling, and S3 gateway endpoint.
6. Provide an optional private SSM bastion for operators or Terraform runners that need private endpoint access. The bastion bootstrap installs SSM Agent, AWS CLI, and kubectl; when explicitly enabled, the bastion role receives `eks:DescribeCluster` and an EKS access entry so operators can run kubectl directly on the bastion.
7. Create EKS managed node groups:
   - `infra`: minimum one node, tainted for platform add-ons, labeled `nodepool=infra`.
   - `worker`: minimum one node by default, labeled `nodepool=worker`.
   - Attach a named custom node security group and the EKS cluster primary security group through launch templates.
7. Deploy AWS-supported EKS add-ons through `aws_eks_addon` where available:
   - VPC CNI
   - kube-proxy
   - CoreDNS pinned to infra nodes
   - EKS Pod Identity Agent
   - EFS CSI driver
   - EBS CSI driver
8. Create encrypted EFS with mount targets in private subnets and a dynamic EFS StorageClass for NFS-style ReadWriteMany PVs.
9. Keep security group ownership separated by responsibility:
   - `network`: VPC endpoint and SSM bastion security groups.
   - `eks`: the custom node security group attached to managed node groups, plus explicit Terraform tags on the EKS-managed cluster primary security group for consistent cost allocation and ownership metadata.
   - `security`: cross-module security groups and least-privilege rules, including custom EKS node SG access to EFS and optional bastion access to the private EKS API.
   - `storage`: EFS and CSI resources only, consuming security group IDs from the security module.
10. Create or accept IAM role principals for EKS access entries. Prefer a dedicated cluster admin role trusted by SSO/deployer roles; use IAM or Identity Center groups only to grant `sts:AssumeRole`, because EKS access entries do not directly grant access to groups. Grant the bastion role cluster-admin only for environments where direct kubectl execution from the bastion is required.
11. Keep workload AWS IAM least-privilege by assigning IAM roles to Kubernetes service accounts through EKS Pod Identity or IRSA. Do not put application AWS permissions on the node role. Provide examples for Parameter Store and generic service roles.
12. Install the Amazon CloudWatch Observability EKS add-on with IRSA permissions so EKS logs, metrics, Container Insights enhanced observability data, and supported trace data can be sent to CloudWatch and AWS X-Ray.
13. Create CloudWatch dashboard and Container Insights metric alarms for node CPU, node memory, and low cluster node count.
14. Install AWS Load Balancer Controller by Helm in the second Terraform phase from a host that can reach the private Kubernetes API endpoint.
15. Keep Terraform code modular with environment root modules calling local child modules.
16. Enforce at least two AZs and expose network, subnet, node, logging, capacity, and budget values as variables for reuse across accounts and environments.
17. Include FinOps controls: consistent cost allocation tags, configurable log retention, configurable NAT gateway strategy, optional Spot capacity for workers, EFS lifecycle policy, autoscaler-friendly node group tags, and an optional AWS monthly budget.
18. Maintain Markdown design documents with architecture diagrams, deployment flow, and operating notes.
19. Support optional remote Terraform state for team collaboration using S3 native lock files and KMS encryption. Do not create DynamoDB lock tables because Terraform S3 backend DynamoDB locking is deprecated.
20. Keep deployment and validation command flow outside environment directories. Use shared scripts under `scripts/terraform`, `scripts/aws`, and `scripts/smoke`; environment directories should hold Terraform root modules, backend examples, and variable files.

## Operational Notes

- The `core` stack can run anywhere with AWS API access.
- The `addons` stack must run from inside the VPC or a connected network because the Kubernetes API endpoint is private-only.
- Managed node group `desired_size` is ignored after creation so manual scaling or an autoscaler can adjust capacity without Terraform constantly reverting it.
- Public subnets are tagged for internet-facing AWS load balancers; private subnets are tagged for internal load balancers.
- Application Ingress resources should choose public or internal ALB behavior through AWS Load Balancer Controller annotations.
- CloudWatch observability uses the AWS-supported `amazon-cloudwatch-observability` EKS add-on and the managed policies documented by AWS: `CloudWatchAgentServerPolicy` and `AWSXrayWriteOnlyAccess`.
- CloudWatch dashboard and metric alarms are managed by Terraform and use the `ContainerInsights` namespace.
- The default NAT strategy is `one_per_az` for availability. Non-production environments can set `nat_gateway_strategy = "single"` to reduce NAT gateway hourly cost.
- Worker nodes can use `worker_capacity_type = "SPOT"` for interruption-tolerant workloads after application disruption budgets and retry behavior are in place.
- Shared deployment entrypoints:
  - PowerShell: `scripts/terraform/run.ps1`
  - Linux shell: `scripts/terraform/run.sh`
  - Private EKS API tunnel: `scripts/aws/start-eks-ssm-tunnel.ps1` or `.sh`
  - Smoke test runner: `scripts/smoke/run.ps1` or `.sh`
