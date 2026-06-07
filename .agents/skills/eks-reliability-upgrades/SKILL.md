---
name: eks-reliability-upgrades
description: Apply this skill for EKS reliability, availability, cluster upgrades, node upgrades, add-on upgrades, disruption management, workload rollout safety, disaster recovery, and production readiness.
---

# EKS Reliability and Upgrades Skill

## Source References

- EKS Best Practices for Reliability: https://docs.aws.amazon.com/eks/latest/best-practices/reliability.html
- EKS Best Practices for Cluster Upgrades: https://docs.aws.amazon.com/eks/latest/best-practices/cluster-upgrades.html
- EKS Best Practices Guide: https://docs.aws.amazon.com/eks/latest/best-practices/introduction.html

## Reliability Baseline

For production EKS designs:

1. Use multiple Availability Zones.
2. Use private worker subnets in multiple AZs.
3. Spread critical workloads with topology spread constraints or anti-affinity.
4. Use Pod Disruption Budgets.
5. Define readiness, liveness, and startup probes.
6. Use safe rolling update settings.
7. Reserve capacity for system workloads.
8. Monitor control plane, nodes, pods, and workload SLOs.
9. Back up critical state and test restoration.
10. Plan rollback before upgrades.

## Upgrade Workflow

Before changing EKS/Kubernetes/add-on/node versions:

1. Check current version, target version, and supported upgrade path.
2. Review API deprecations for workloads and manifests.
3. Upgrade or validate add-ons compatibility.
4. Upgrade control plane first when required.
5. Upgrade managed add-ons.
6. Upgrade node groups or node pools gradually.
7. Drain nodes safely respecting PDBs.
8. Validate workloads after each stage.
9. Keep rollback or remediation plan explicit.

## Workload Disruption Controls

For production workload manifests, prefer:

- `PodDisruptionBudget`.
- `topologySpreadConstraints`.
- `readinessProbe`.
- `livenessProbe`.
- `startupProbe` for slow-starting applications.
- RollingUpdate with `maxUnavailable` and `maxSurge` tuned for availability.
- Graceful termination period and preStop hook where needed.

## Upgrade Red Flags

- Jumping multiple Kubernetes minor versions without staged planning.
- No API deprecation check.
- No PDBs for critical workloads.
- Single-AZ cluster for production.
- Autoscaler or ingress controller placed on nodes being removed.
- No plan to rotate or update node AMIs.
- No validation after add-on changes.
