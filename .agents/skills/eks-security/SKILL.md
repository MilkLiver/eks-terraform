---
name: eks-security
description: Apply this skill for EKS security, IAM, RBAC, Pod Security, workload identity, network policy, secrets, audit logging, image security, admission control, or hardening reviews.
---

# EKS Security Skill

## Source References

- EKS Best Practices for Security: https://docs.aws.amazon.com/eks/latest/best-practices/security.html
- EKS Best Practices Guide: https://docs.aws.amazon.com/eks/latest/best-practices/introduction.html

## Security Baseline

1. Use least privilege for AWS IAM and Kubernetes RBAC.
2. Prefer IRSA or EKS Pod Identity for pod-level AWS access.
3. Do not rely on node instance role permissions for application AWS access.
4. Avoid broad `cluster-admin` bindings.
5. Avoid privileged containers, hostNetwork, hostPID, hostIPC, hostPath, and broad Linux capabilities unless justified.
6. Use Pod Security Standards or an admission controller to enforce restricted defaults where feasible.
7. Use network policy when workload isolation is required.
8. Keep secrets out of manifests, Terraform state outputs, Helm values committed to git, and CI logs.
9. Enable control-plane audit logs for production clusters.
10. Scan images and IaC when tooling exists.

## EKS Access Control

When managing cluster access:

- Prefer modern EKS access entries where appropriate.
- Keep AWS IAM role to Kubernetes RBAC mappings explicit and minimal.
- Separate human admin, CI/CD deployment, break-glass, and workload roles.
- Document who can administer the cluster and how emergency access works.

## Workload Identity

For AWS API permissions from pods:

- Prefer EKS Pod Identity or IRSA.
- One service account should map to one clearly scoped IAM role for a workload boundary.
- IAM policy should restrict actions and resources.
- Avoid sharing a powerful service account across namespaces.

## Secret Handling

Prefer:

- AWS Secrets Manager or SSM Parameter Store references.
- External Secrets Operator or CSI Secret Store Driver where appropriate.
- Kubernetes Secrets only for non-source-controlled rendered runtime values.
- Encryption at rest for Kubernetes secrets where supported.

## Security Review Red Flags

Flag:

- `0.0.0.0/0` API access without justification.
- Public worker nodes without a clear reason.
- Wildcard IAM actions/resources.
- Privileged pods.
- Default service account usage for workloads needing cloud permissions.
- `cluster-admin` for CI/CD.
- Secrets in Terraform variables, outputs, Helm values, or manifests.
- Missing audit logs on production clusters.
