---
name: eks-cost-optimization
description: Apply this skill for EKS cost optimization, node sizing, spot/on-demand mix, Karpenter consolidation, overprovisioning, resource requests, rightsizing, storage cost, load balancer cost, and idle resource reviews.
---

# EKS Cost Optimization Skill

## Source References

- EKS Best Practices for Cost Optimization: https://docs.aws.amazon.com/eks/latest/best-practices/cost-opt.html
- EKS Best Practices Guide: https://docs.aws.amazon.com/eks/latest/best-practices/introduction.html

## Cost Principles

1. Cost optimization must not break reliability or security requirements.
2. Right-size requests and limits before relying only on node autoscaling.
3. Use autoscaling to reduce idle capacity.
4. Use spot capacity for interruption-tolerant workloads.
5. Keep critical system and stateful workloads on stable capacity unless explicitly designed otherwise.
6. Remove orphaned load balancers, EBS volumes, snapshots, and unused node groups.
7. Monitor namespace, workload, and team-level cost where tooling exists.

## Node Capacity Review

Check:

- Baseline node group minimums.
- Requested CPU/memory vs actual usage.
- Instance family suitability.
- On-demand vs spot split.
- Overly constrained scheduling rules.
- DaemonSet overhead per node.
- Pod density and IP capacity.
- Karpenter consolidation or Cluster Autoscaler scale-down behavior.

## Workload Cost Review

Flag:

- Missing resource requests.
- Requests far above observed usage.
- Limits causing throttling or OOM without reason.
- Over-replicated non-critical workloads.
- LoadBalancer services created where Ingress/shared ALB would be sufficient.
- Persistent volumes oversized or using excessive performance tiers.

## Safe Cost Optimization Pattern

1. Measure current usage.
2. Identify idle or oversized resources.
3. Apply requests/limits and autoscaling changes gradually.
4. Protect critical workloads with PDBs and stable capacity.
5. Validate latency, error rate, saturation, and availability after changes.
