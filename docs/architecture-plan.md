# EKS Terraform Architecture Plan

## Verified References

- AWS EKS Best Practices Guide: https://docs.aws.amazon.com/eks/latest/best-practices/introduction.html
- EKS VPC and subnet considerations: https://docs.aws.amazon.com/eks/latest/best-practices/subnets.html
- EKS add-ons: https://docs.aws.amazon.com/eks/latest/userguide/eks-add-ons.html
- AWS Load Balancer Controller on EKS: https://docs.aws.amazon.com/eks/latest/userguide/aws-load-balancer-controller.html
- Amazon EFS CSI driver on EKS: https://docs.aws.amazon.com/eks/latest/userguide/efs-csi.html
- Monitor cluster data with Amazon CloudWatch: https://docs.aws.amazon.com/eks/latest/userguide/cloudwatch.html
- Container Insights with enhanced observability for Amazon EKS: https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/container-insights-detailed-metrics.html
- EKS reliability best practices: https://docs.aws.amazon.com/eks/latest/best-practices/reliability.html
- EKS cost optimization for compute and autoscaling: https://docs.aws.amazon.com/eks/latest/best-practices/cost-opt-compute.html
- EKS managed node groups: https://docs.aws.amazon.com/eks/latest/userguide/managed-node-groups.html
- Terraform modules guidance: https://developer.hashicorp.com/terraform/tutorials/modules/module
- Terraform S3 backend: https://developer.hashicorp.com/terraform/language/backend/s3

## Plan

1. Build a dedicated VPC for EKS with DNS support, three public subnets, and three private subnets across AZs.
2. Place EKS nodes in private subnets only.
3. Configure the EKS Kubernetes API endpoint as private-only.
4. Provide VPC endpoints for AWS service access from private subnets, including EKS, EKS Auth, STS, EC2, ECR, ELB, CloudWatch Logs, SSM, KMS, Auto Scaling, and S3 gateway endpoint.
5. Provide an optional private SSM bastion for operators or Terraform runners that need private endpoint access.
6. Create EKS managed node groups:
   - `infra`: minimum one node, tainted for platform add-ons, labeled `nodepool=infra`.
   - `worker`: minimum one node by default, labeled `nodepool=worker`.
7. Deploy AWS-supported EKS add-ons through `aws_eks_addon` where available:
   - VPC CNI
   - kube-proxy
   - CoreDNS pinned to infra nodes
   - EKS Pod Identity Agent
   - EFS CSI driver
   - EBS CSI driver
8. Create encrypted EFS with mount targets in private subnets and a dynamic EFS StorageClass for NFS-style ReadWriteMany PVs.
9. Install the Amazon CloudWatch Observability EKS add-on with IRSA permissions so EKS logs, metrics, Container Insights enhanced observability data, and supported trace data can be sent to CloudWatch and AWS X-Ray.
10. Create CloudWatch dashboard and Container Insights metric alarms for node CPU, node memory, and low cluster node count.
11. Install AWS Load Balancer Controller by Helm in the second Terraform phase from a host that can reach the private Kubernetes API endpoint.
12. Keep Terraform code modular with environment root modules calling local child modules.
12. Enforce at least two AZs and expose network, subnet, node, logging, capacity, and budget values as variables for reuse across accounts and environments.
13. Include FinOps controls: consistent cost allocation tags, configurable log retention, configurable NAT gateway strategy, optional Spot capacity for workers, EFS lifecycle policy, autoscaler-friendly node group tags, and an optional AWS monthly budget.
14. Maintain Markdown design documents with architecture diagrams, deployment flow, and operating notes.
15. Support optional remote Terraform state for team collaboration using S3 native lock files and KMS encryption. Do not create DynamoDB lock tables because Terraform S3 backend DynamoDB locking is deprecated.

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
