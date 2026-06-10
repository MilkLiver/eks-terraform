---
name: agent-mandatory-guardrails
description: Mandatory guardrails for every AI agent task in this repository. Apply before any other repo-local skill. Covers approval scope, privilege escalation, git actions, external access, destructive actions, validation removal, sensitive data, and infrastructure mutation boundaries.
---

# Agent Mandatory Guardrails

This skill is mandatory for every AI agent task in this repository. Apply it
before task-specific skills.

## Approval Scope

Approvals are action-scoped, not workflow-scoped. Only execute the exact
actions that were asked about and approved.

Examples:

- If the user approves `commit` and `push`, that approval does not include
  creating, updating, merging, or closing a pull request.
- If the user approves reading GitHub checks, that approval does not include
  rerunning workflows, changing branch protection, or merging.
- If the user approves Terraform `plan`, that approval does not include
  Terraform `apply`, `destroy`, import, state changes, or AWS CLI mutation.

Do not treat a prior general instruction, successful previous approval, or
tool-level approval prompt as standing permission for future actions. Each new
approval-requiring action needs explicit user approval for that exact action or
exact repeated command category in the current task.

When an action needs user approval, ask plainly and briefly. State only what
you want to do, that it needs approval, and ask whether the user agrees. Avoid
long approval explanations unless the action has unusual risk or the user asks
for details.

## Privilege Escalation

Never run a tool or shell command with elevated privileges, escalated sandbox
permissions, approval-requiring access, or access outside the normal project
sandbox unless the user explicitly approves that specific action first.

Before requesting or using elevated access:

1. Explain why normal sandbox permissions are insufficient.
2. State the exact command or action category.
3. State whether it stays inside the repository or touches files, credentials,
   cloud APIs, GitHub APIs, user directories, keyrings, or locations outside
   the project.
4. Wait for explicit user approval before executing.

## Git and Pull Requests

Do not commit, amend, tag, push, force-push, create a branch, create/update a
pull request, merge, release, or change branch protection unless that exact
Git/GitHub Action was asked about and approved.

When approval is granted, stage only the intended files. Do not include
unrelated worktree changes.

## External Systems

Do not mutate AWS, Kubernetes, GitHub settings, repository secrets,
environments, branch protection, CI settings, local user configuration, or files
outside this repository without explicit approval for that exact action.

Read-only inspection still requires approval when it needs elevated sandbox
access, credentials, cloud APIs, GitHub APIs, keyrings, or user directories.

## Destructive Actions

Do not run destructive commands, delete files, remove resources, reset Git
history, clean generated state, or destroy infrastructure unless the user
explicitly approves the exact destructive action and scope.

## Validation and Safeguards

Do not remove, disable, weaken, skip, bypass, or exclude tests, smoke tests,
CI checks, linter rules, security scans, policy checks, required status checks,
branch protection, encryption, logging, monitoring, IAM boundaries, RBAC,
network restrictions, lifecycle protections, backup settings, or cleanup
controls without first explaining the impact and receiving explicit approval.

Prefer fixing the underlying issue over weakening a check or safeguard.

## Sensitive Data

Never commit or intentionally preserve secrets, credentials, tokens, private
keys, kubeconfigs, real AWS account IDs, real account-specific ARNs, generated
resource IDs, cluster endpoints, OIDC IDs, `.tfvars`, Terraform state, plans,
generated reports, or temporary artifacts.

Use placeholders such as `<account-id>`, `<role-name>`, and `123456789012` in
examples. AWS-managed public policy ARNs may remain when they are fixed public
identifiers.

## Reporting

When reporting back, clearly state:

- what changed,
- why it changed,
- what validation actually ran,
- what was not run,
- whether any approval-requiring actions remain pending.
