---
name: codex-task-planning-and-validation
description: Use for complex implementation, debugging, migrations, architecture work, infrastructure changes, PR review, or any task that needs a plan-first, validation-first, eval-driven, or multi-step workflow.
---

# Codex Task Planning and Validation

Use this skill when the task is complex enough that an unplanned edit would be risky.

## Trigger conditions

Apply this skill when any condition is true:

- multi-file change
- production infrastructure change
- Terraform state or provider impact
- EKS/Kubernetes architecture change
- security-sensitive change
- migration, upgrade, refactor, or rollback
- failing tests or debugging loop
- unclear acceptance criteria
- PR review or code review

## Plan-first workflow

Before editing:

1. Read `AGENTS.md`.
2. Identify applicable domain skills.
3. Inspect relevant files, not just filenames.
4. Write a short plan with phases.
5. Define validation commands before implementation.
6. Identify rollback or blast-radius concerns.

For long-running tasks, maintain a plan log under `docs/PLANS.md` or `docs/plans/<task>.md`.

## Implementation loop

Work in small, reviewable increments:

1. Make one focused change.
2. Run the cheapest relevant validation.
3. Fix issues before expanding scope.
4. Re-run stronger validation when the implementation stabilizes.
5. Keep notes on commands run and results.

For difficult tasks with measurable output, use an eval-driven loop:

- Find or create the scoring command.
- Record baseline.
- Improve one thing at a time.
- Re-run the eval after meaningful changes.
- Keep the best-scoring version unless the new version is clearly better.

## Removal and Validation Guardrail

Before removing, disabling, excluding, skipping, weakening, or bypassing
anything, first explain the proposed change, impact, and safer alternatives to
the user and wait for explicit approval.

This approval gate is required especially for:

- tests, smoke tests, validation commands, CI checks, linter rules, security scans,
  policy checks, branch protection, or required status checks
- safeguards, encryption, logging, monitoring, IAM boundaries, RBAC, network
  restrictions, lifecycle protections, backup settings, or cleanup controls
- scripts, workflows, docs, skills, config, examples, or fixtures that support
  verification or safe operation

Prefer fixing the underlying issue over removing a check. If a check is noisy
or mismatched to the repository, propose a scoped configuration, resource-level
exception with rationale, or replacement validation before disabling it. Do not
apply the removal or bypass until the user explicitly approves that exact
scope.

## Privilege Escalation Guardrail

Never run a tool or shell command with elevated privileges, escalated sandbox
permissions, or approval-requiring access unless the user explicitly approves
that specific action first.

Before requesting or using elevated access:

1. Explain why normal sandbox permissions are insufficient.
2. State the exact command or action category.
3. State the scope of access, including whether it stays inside the repository
   or touches files, credentials, cloud APIs, GitHub APIs, or user directories
   outside the project.
4. Wait for the user's explicit approval before executing.

Do not treat a prior general instruction, successful previous escalation, or
tool-level approval prompt as standing permission for future escalated actions.
Each new elevated action requires explicit user approval unless the user has
clearly approved that exact repeated command category for the current task.

## Validation hierarchy

Prefer the strongest feasible validation, in this order:

1. Unit or integration tests specific to changed code.
2. Build, compile, or type check.
3. Formatting and linting.
4. Terraform `fmt`, `validate`, `plan` where safe.
5. Kubernetes dry-run, schema validation, policy checks.
6. Security/IaC scanning such as Trivy, Checkov, tfsec, kube-score, or conftest when available.
7. Manual diff review when tools are unavailable.

Never fabricate validation results.

## Review checklist

Before completion, inspect the diff for:

- accidental unrelated edits
- secrets or sensitive values
- public exposure
- overly broad IAM/RBAC
- missing tests or docs
- version drift
- migration/state risks
- operational gaps: logging, metrics, alerts, rollback

## Final output

Return:

- summary of changes
- files changed
- validation commands and results
- known risks and assumptions
- recommended next action

If validation was not possible, include exact commands for the user to run.

## References

- [OpenAI Codex Best Practices](https://developers.openai.com/codex/learn/best-practices)
- [OpenAI Iterate on difficult problems with Codex](https://developers.openai.com/codex/use-cases/iterate-on-difficult-problems)
- [OpenAI AGENTS.md Guide](https://developers.openai.com/codex/guides/agents-md)
