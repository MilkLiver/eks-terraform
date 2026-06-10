# AGENTS.md - eks-terraform

Instructions for AI coding agents working in this repository.

## Repository

Terraform for a private-endpoint Amazon EKS platform.

- Human design docs: `docs/` - `eks-platform-design.md`, `architecture-plan.md`, `terraform-state.md`, `deployment.md`, `smoke-tests.md`, `workload-iam.md`
- Agent framework docs: `.agents/docs/codex-agent-framework/`
- Repo-local skills: `.agents/skills/`
- Agent config examples: `.agents/config/`

## Primary Objectives

When working in this repository, optimize for:

1. Correctness and maintainability over speed.
2. Security, least privilege, and safe defaults.
3. Production-grade AWS, EKS, Kubernetes, and Terraform design.
4. Small, reviewable changes with explicit rationale.
5. Verifiable results: format, validate, test, and document.
6. Preference for official AWS, HashiCorp, Kubernetes, and OpenAI documentation.

## Source Authority Order

When guidance conflicts, use this precedence order:

1. Explicit user instruction in the current task.
2. This repository's `AGENTS.md`.
3. Matching skills under `.agents/skills/*/SKILL.md`.
4. Official vendor documentation.
5. Existing repository conventions.
6. General industry practice.

If a best practice is ambiguous, stale, or conflicts with the actual codebase,
state the trade-off clearly before changing code.

## Skill Routing

Before starting work, inspect the task and apply all matching repo-local skills
when available:

| Task type | Required skills |
| --- | --- |
| All tasks | `agent-mandatory-guardrails` |
| Codex configuration, workflow, prompting, AGENTS.md, or skills | `codex-agent-best-practices`, `codex-task-planning-and-validation` |
| Complex, ambiguous, multi-step, migration, debugging, or PR review work | `codex-task-planning-and-validation` plus all domain-specific skills |
| Any Terraform work | `aws-terraform-best-practices`, `terraform-repository-structure`, `terraform-module-design`, `terraform-security-and-state`, `codex-task-planning-and-validation` |
| Terraform module creation or refactor | `terraform-module-design`, `terraform-repository-structure`, `aws-iac-review` |
| AWS infrastructure | `aws-terraform-best-practices`, `aws-iac-review` |
| EKS cluster design or implementation | `eks-best-practices`, `eks-security`, `eks-networking`, `eks-autoscaling`, `eks-reliability-upgrades`, `eks-cost-optimization`, `aws-iac-review` |
| Kubernetes workloads on EKS | `eks-best-practices`, `eks-security`, `eks-networking`, `eks-reliability-upgrades` |
| Autoscaling or node provisioning | `eks-autoscaling`, `eks-cost-optimization`, `eks-reliability-upgrades` |
| Security review | `eks-security`, `terraform-security-and-state`, `aws-iac-review` |
| Cost review | `eks-cost-optimization`, `aws-iac-review` |
| Pull request review | `aws-iac-review` plus all domain-specific skills |

If multiple skills apply, follow the stricter rule unless it creates an
explicit conflict with the user's requested outcome.

## Default Working Process

For every non-trivial task:

1. Identify the goal, context, constraints, and definition of done.
2. Inspect relevant files before editing.
3. Identify applicable skills and best-practice checklists.
4. Plan before implementing when the task is complex, ambiguous, high-risk, or multi-step.
5. Make the smallest coherent change.
6. Run available checks.
7. Review the diff for unrelated edits, risky defaults, secrets, and operational gaps.
8. Summarize what changed, validation performed, and remaining risk.

Use `.agents/docs/codex-agent-framework/PLANS.md` or `docs/plans/<task>.md` for
long-running work. Do not make broad refactors unless they are necessary for the
task or explicitly requested.

## Terraform Safety

- Do not run `terraform apply`, `destroy`, or other mutating AWS commands without explicit user approval.
- Do not run mutating AWS CLI or `kubectl` commands against real infrastructure without explicit user approval.
- `.terraform.lock.hcl` is committed on purpose for reproducible provider versions.
- Do not silently change state backend configuration, provider versions, Kubernetes cluster versions, or module sources without explaining migration impact.
- Do not remove existing safeguards, validation, encryption, logging, policy boundaries, or tests unless explicitly required and justified.
- Prefer idempotent infrastructure changes.

## Sensitive Data Rules

Do not commit or intentionally preserve:

- Credentials, secrets, tokens, private keys, or kubeconfigs.
- Real AWS account IDs, real account-specific ARNs, cluster endpoints, OIDC IDs, or generated AWS resource IDs in docs or examples.
- Real `.tfvars`, `*.auto.tfvars`, `terraform.tfstate`, `terraform.tfstate.backup`, `tfplan`, generated reports, or `.tmp` artifacts.
- Sensitive values in Terraform outputs, logs, reports, or test evidence.

Use placeholders such as `<account-id>`, `<role-name>`, `<bastion-instance-id>`,
and `123456789012` in examples. AWS-managed policy ARNs such as
`arn:aws:iam::aws:policy/AmazonEKSClusterPolicy` may remain because they are
public fixed identifiers.

## Terraform General Standards

Always apply these standards to Terraform code:

- Use `terraform fmt -recursive`.
- Use `terraform validate` where initialization is possible.
- Prefer `tflint`, `tfsec` or `trivy config`, and `checkov` when available.
- Pin providers with intentional version constraints.
- Pin external modules by version or immutable commit hash where appropriate.
- Use remote state with locking for shared environments.
- Keep secrets out of `.tfvars`, state outputs, logs, and repository files.
- Use descriptive variable and output descriptions.
- Use explicit variable types.
- Use `locals` for repeated derived expressions instead of exposing unnecessary variables.
- Keep environment-specific values in `environments/<env>/*.tfvars.example` for examples and ignored `.tfvars` for real local inputs.
- Avoid over-abstracting single resources into thin modules.

## AWS Standards

- Prefer least-privilege IAM policies.
- Prefer short-lived credentials and workload identity mechanisms over static credentials.
- Encrypt data at rest where the AWS service supports it.
- Restrict public access by default.
- Use default tags or a consistent tagging strategy.
- Design for multi-AZ production workloads unless single-AZ is explicitly justified.
- Make operational visibility explicit: logs, metrics, traces, alarms, dashboards, and audit events where applicable.

## EKS Standards

- Design the control plane, networking, node groups, add-ons, IAM, and workload placement as one system.
- Separate infrastructure/system workloads from application workloads using node groups, labels, taints, tolerations, affinity, and topology constraints where appropriate.
- Prefer EKS Pod Identity or IRSA for workload AWS permissions.
- Keep Kubernetes and EKS add-ons within supported versions.
- Enable and preserve relevant control-plane logs for production clusters.
- Use private subnets for worker nodes unless there is a clear requirement otherwise.
- Use managed node groups, Karpenter, EKS Auto Mode, or Cluster Autoscaler intentionally; do not mix autoscaling mechanisms without explaining boundaries.
- Use Pod Disruption Budgets, readiness/liveness/startup probes, topology spread constraints, and safe rolling update settings for production workloads.
- Avoid privileged pods, host networking, broad RBAC, and unrestricted security groups unless justified.

## Review Checklist for Infrastructure PRs

Before finalizing a change, check:

- Does the change satisfy the stated user requirement?
- Is the design secure by default?
- Are blast radius and rollback considered?
- Are provider, module, and tool versions controlled?
- Are resources named consistently?
- Is state impact understood?
- Are sensitive values protected?
- Are dependencies explicit?
- Are tests, validation, or plan outputs available?
- Is documentation updated when behavior or usage changes?

## Required Response Format for Agent Summaries

When reporting back after changes, include:

1. What changed.
2. Why it changed.
3. Validation performed.
4. Risks, assumptions, or follow-up items.

Do not claim validation was performed unless the command actually ran
successfully.
