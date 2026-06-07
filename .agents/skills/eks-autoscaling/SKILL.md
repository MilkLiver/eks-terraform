---
name: eks-autoscaling
description: Apply this skill for EKS autoscaling, Karpenter, Cluster Autoscaler, EKS Auto Mode, managed node group scaling, HPA, VPA, capacity types, spot usage, node consolidation, or scheduling-based capacity design.
---

# EKS Autoscaling Skill

## Source References

- EKS Best Practices for Karpenter: https://docs.aws.amazon.com/eks/latest/best-practices/karpenter.html
- EKS Best Practices for Cluster Autoscaler: https://docs.aws.amazon.com/eks/latest/best-practices/cas.html
- EKS Best Practices for EKS Auto Mode: https://docs.aws.amazon.com/eks/latest/best-practices/automode.html
- EKS Best Practices Guide: https://docs.aws.amazon.com/eks/latest/best-practices/introduction.html

## Choose One Primary Node Autoscaling Strategy

Do not combine node autoscalers casually. Define clear ownership:

- Managed Node Group desired/min/max only: simple, manual or basic autoscaling.
- Cluster Autoscaler: scales managed/self-managed node groups based on pending pods.
- Karpenter: flexible node provisioning, consolidation, and instance diversity.
- EKS Auto Mode: AWS-managed operational model where suitable.

If mixing strategies, isolate node pools and document which autoscaler owns which capacity.

## Baseline Capacity Requirement

If the user requires at least one node always running:

- Keep a stable baseline managed node group with `min_size >= 1`.
- Place critical system components on the baseline/infra node group.
- Allow additional worker capacity to scale manually or automatically.
- Ensure CoreDNS, CNI, ingress controller, metrics, and autoscaler components have schedulable capacity.

## Karpenter Guidance

When using Karpenter:

- Use NodePools and EC2NodeClasses intentionally.
- Restrict allowed instance families/types only as much as needed.
- Use capacity type requirements for on-demand vs spot.
- Protect critical workloads from inappropriate spot placement.
- Configure consolidation and disruption policies carefully.
- Keep a baseline for system workloads if zero-to-one availability risk is unacceptable.

## HPA/VPA Guidance

- Use HPA for stateless workload replica scaling based on CPU, memory, or custom metrics.
- Use VPA cautiously; avoid conflicting with HPA on the same resource metrics.
- Ensure resource requests and limits are defined, otherwise autoscaling decisions are unreliable.

## Red Flags

- Autoscaler running on nodes it may scale to zero.
- No baseline capacity for DNS/CNI/ingress/autoscaler.
- No PodDisruptionBudget for critical workloads.
- Spot-only design for critical workloads.
- Missing resource requests.
- Overly constrained instance types causing pending pods.
