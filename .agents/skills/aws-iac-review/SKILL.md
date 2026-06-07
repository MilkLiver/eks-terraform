---
name: aws-iac-review
description: Apply this skill when reviewing AWS Terraform, EKS Terraform, Kubernetes YAML, Helm values, or infrastructure pull requests for correctness, security, reliability, maintainability, and operational risk.
---

# AWS IaC Review Skill

## Review Method

Review changes in this order:

1. User requirement fit.
2. Security and least privilege.
3. State and migration impact.
4. Reliability and availability.
5. Networking exposure.
6. Cost and capacity.
7. Maintainability and module design.
8. Testability and validation.
9. Documentation impact.

## Terraform PR Checklist

- [ ] `terraform fmt` compatible.
- [ ] Provider versions declared.
- [ ] Module sources pinned.
- [ ] No secrets committed.
- [ ] Remote state impact understood.
- [ ] IAM policies least privilege.
- [ ] Public access intentional and documented.
- [ ] Encryption enabled for stateful services.
- [ ] Variables have explicit types and descriptions.
- [ ] Outputs do not leak secrets.
- [ ] Tags applied consistently.
- [ ] Plan reviewed for replacements/destruction.

## EKS PR Checklist

- [ ] Cluster endpoint exposure reviewed.
- [ ] Worker nodes private by default.
- [ ] Infra/system workload placement controlled.
- [ ] IRSA or EKS Pod Identity used for AWS access.
- [ ] RBAC not overly broad.
- [ ] Control-plane logs considered.
- [ ] Add-on versions compatible.
- [ ] Autoscaler ownership clear.
- [ ] PDBs and probes present for production workloads.
- [ ] Network exposure, ingress, TLS, and DNS reviewed.
- [ ] Pod security and privileged settings reviewed.

## Comment Style

When reviewing, classify findings:

- `BLOCKER`: must fix before merge.
- `HIGH`: strong production risk; fix unless explicitly accepted.
- `MEDIUM`: should fix or document tradeoff.
- `LOW`: cleanup or maintainability improvement.
- `QUESTION`: clarify requirement or assumption.

Each finding should include:

- File/path and approximate location.
- What is wrong.
- Why it matters.
- Suggested fix.

Avoid vague comments such as "improve security" without concrete action.
