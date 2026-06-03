# Code Review Instructions for Codex

Use this checklist for PR review or self-review before finalizing changes.

## General

- Confirm the change satisfies the stated goal.
- Prefer small, coherent, reviewable diffs.
- Check that unrelated formatting or refactors were not introduced.
- Confirm documentation is updated when behavior, operation, or usage changes.

## Security

- No hardcoded secrets, tokens, credentials, private keys, or sensitive account values.
- No unnecessary public exposure.
- IAM and Kubernetes RBAC use least privilege.
- Encryption, logging, and audit controls are not weakened.
- Dependency sources and module sources are trustworthy and pinned where appropriate.

## Terraform / AWS

- `terraform fmt -recursive` is applied.
- Provider and module versions are intentional.
- State impact is understood.
- Resource names, tags, and environment boundaries are consistent.
- Variables have types and descriptions.
- Outputs do not leak sensitive information.
- Remote state and locking are preserved for shared environments.

## EKS / Kubernetes

- Workloads use safe rollout settings, health checks, resource requests/limits, and disruption controls.
- Infra/system and application workloads are separated when required.
- Node placement, autoscaling, networking, and IAM boundaries are explicit.
- Add-on versions and Kubernetes APIs are supported.
- Privileged pods, host networking, broad RBAC, and broad security groups are avoided unless justified.

## Validation

- Run the strongest feasible checks.
- Report commands that actually ran.
- If a check cannot run, explain why and provide the exact command for the user.
