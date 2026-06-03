---
name: eks-best-practices
description: Apply this skill for any Amazon EKS cluster, Kubernetes workload on EKS, EKS add-on, node group, cluster architecture, or operational design task. This is the umbrella EKS skill; combine it with security, networking, autoscaling, reliability, and cost skills when relevant.
---

# EKS Best Practices Skill

## Source References

- Amazon EKS Best Practices Guide: https://docs.aws.amazon.com/eks/latest/best-practices/introduction.html
- EKS User Guide: https://docs.aws.amazon.com/eks/latest/userguide/what-is-eks.html
- EKS Blueprints for Terraform: https://aws-ia.github.io/terraform-aws-eks-blueprints/

## Design Baseline

For EKS work, evaluate the full system:

1. Cluster version and upgrade path.
2. VPC, subnet, routing, DNS, and endpoint access.
3. Managed add-ons and their versions.
4. Node provisioning model: Managed Node Groups, Karpenter, EKS Auto Mode, Fargate, or Cluster Autoscaler.
5. Workload identity: IRSA or EKS Pod Identity.
6. RBAC and access entries.
7. Logging, metrics, tracing, and auditability.
8. Workload scheduling, disruption, and rollout safety.
9. Cost and capacity model.
10. Backup, disaster recovery, and stateful workload handling.

## Default Production Position

Unless the user explicitly requests otherwise:

- Use private subnets for worker nodes.
- Restrict cluster API public access or limit it to trusted CIDRs.
- Enable relevant control plane logs.
- Use managed add-ons where appropriate.
- Use separate node groups or node pools for system/infra workloads and application workloads.
- Use labels, taints, tolerations, affinity, and topology spread constraints to control placement.
- Use Pod Disruption Budgets for production workloads.
- Use readiness, liveness, and startup probes appropriately.
- Prefer least-privilege workload AWS permissions via IRSA or EKS Pod Identity.
- Keep cluster, add-ons, and node AMIs patched.

## Infra vs Worker Node Pattern

When the user asks for separated infra and worker nodes:

- Create a dedicated infra node group or node pool for system components.
- Label infra nodes, for example: `node-role.kubernetes.io/infra=true`.
- Taint infra nodes, for example: `dedicated=infra:NoSchedule`.
- Add tolerations and node selectors/affinity to system workloads.
- Keep application workloads off infra nodes unless explicitly tolerated.
- Size infra nodes for DNS, ingress, observability, controllers, and autoscaling components.

## Add-on Considerations

Review these add-ons/components when relevant:

- VPC CNI.
- CoreDNS.
- kube-proxy.
- EBS CSI Driver.
- EFS CSI Driver when needed.
- AWS Load Balancer Controller.
- ExternalDNS when needed.
- cert-manager when needed.
- Metrics Server.
- Cluster Autoscaler, Karpenter, or EKS Auto Mode.
- Observability agents.

## Output Expectations

When producing an EKS design or Terraform implementation, include:

- Architecture choices and rationale.
- Security assumptions.
- Network assumptions.
- Autoscaling approach.
- Upgrade approach.
- Validation commands.
- Known limitations.
