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

## Removal and Check-Weakening Review Gate

Treat removal, disabling, exclusion, skip rules, soft-fail changes, or weakening
of validation as review-sensitive changes. This includes Terraform validation,
plans, smoke tests, CI workflows, linters, Checkov/tfsec/Trivy scans, policy
checks, required status checks, branch protection, and runtime safety controls.

Before making such a change, explain:

- what is being removed, disabled, skipped, or weakened
- why fixing the underlying issue is not enough
- what risk or coverage is lost
- what narrower alternative or trade-off exists
- whether the user explicitly approved that exact scope

Do not proceed with the removal or bypass until the user explicitly approves it.
During review, flag unapproved weakening of checks or safeguards as at least
`HIGH`, and `BLOCKER` when it affects merge gates, security scans, production
safety controls, or infrastructure destruction protection.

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
- [ ] No tests, CI checks, security scans, required checks, or safeguards were
      removed, disabled, excluded, skipped, or weakened without explicit user
      approval and documented rationale.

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
- `MEDIUM`: should fix or document trade-off.
- `LOW`: cleanup or maintainability improvement.
- `QUESTION`: clarify requirement or assumption.

Each finding should include:

- File/path and approximate location.
- What is wrong.
- Why it matters.
- Suggested fix.

Avoid vague comments such as "improve security" without concrete action.
