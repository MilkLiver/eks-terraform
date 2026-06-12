---
name: agent-mandatory-guardrails
description: Mandatory guardrails for every AI agent task in this repository. Apply before any other repo-local skill. Covers approval scope, privilege escalation, git actions, external access, destructive actions, validation removal, sensitive data, and infrastructure mutation boundaries.
---

# Agent Mandatory Guardrails

This skill is mandatory for every AI agent task in this repository. Apply it
before task-specific skills.

## Persistent Agent Roles

Use only the latest repository persistent agent-role model for multi-agent
work. Do not revive earlier 9-sub-agent drafts or create a separate Git/PR
sub-agent. The main Codex agent remains the requirement coordinator,
orchestrator, final integrator, validator, and Git/PR controller. Delegate work
to these six specialized persistent roles when the task fits their ownership:

- `Platform Architecture & Terraform Agent`: architecture decisions and
  Terraform changes under `stacks/`, `modules/`, `environments/`, and
  `infracost.yml`.
- `Test & Validation Agent`: smoke tests, validation scripts, manifests, and
  test evidence under `tests/` and related smoke-test helpers.
- `Operations Automation Agent`: shared operational wrappers under `scripts/`,
  including plan, apply, destroy, and cleanup automation.
- `Documentation & SOP Agent`: user-facing docs under `docs/`, deployment SOPs,
  validation flow, cleanup guidance, and state-backend documentation.
- `Security & CI Policy Agent`: IAM, security groups, state security, secrets,
  GitHub Actions permissions, and Checkov/Gitleaks/Syft/Infracost policy
  behavior.
- `Code Review & Skill Governance Agent`: final code review, duplicated
  configuration checks, module boundaries, `AGENTS.md`, and `.agents/skills/`.

Do not give overlapping write ownership to multiple agents in the same task.
The coordinator integrates results, runs final validation, and performs
approval-gated Git and GitHub Actions operations only after explicit user
approval.

When a task falls under a persistent role's ownership, delegate that work or at
least a review pass to the responsible agent. The coordinator may make small
integration edits, but must not bypass the role model for substantive
Terraform, script, documentation, security, CI, test, or skill-governance work.
If delegation is blocked by tooling or thread limits, state that clearly and
record which responsible role should review the change next.

## Approval Scope

Approvals are action-scoped, not workflow-scoped. Only execute the exact
actions that were asked about and approved.

Examples:

- If the user approves `commit` and `push`, that approval does not include
  creating, updating, merging, or closing a pull request.
- If the user approves reading GitHub Actions checks, that approval does not
  include rerunning workflows, changing branch protection, or merging.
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

Before any approved commit, push, or pull request action in this repository:

1. Run the repository's pre-push safety cleanup workflow, such as
   `scripts/git/clean-before-push.ps1` on Windows or the matching shell script
   on Linux, unless the user explicitly approves skipping that exact cleanup.
2. Verify no real `.tfvars`, Terraform state, plans, kubeconfigs, `.tmp`
   artifacts, generated reports, real account-specific ARNs, generated IDs, or
   secrets are staged.
3. Have the `Code Review & Skill Governance Agent` perform the code review or
   review pass. The main Codex coordinator must not rely only on its own
   judgment for the final pre-PR review when an agent review is available.
4. Report the cleanup and review result before or as part of the final Git/PR
   summary.

For pull requests whose source branch is a completed feature branch, especially
branches matching `codex/*`, always remember the post-merge branch cleanup step.
After confirming that the PR is merged and no further adjustments are expected,
tell the user which merged source branch should be deleted and ask whether they
approve deleting it. Branch deletion must be explicitly approved as its own
action and scope before execution.

Never apply this cleanup rule to protected or long-lived branches, including
`develop` and `main`, even if they appear as a PR source branch. Do not delete
local or remote branches automatically, and do not treat approval to merge,
commit, push, update a PR, or close a PR as approval to delete a branch.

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

After every code, infrastructure, workflow, documentation, or skill change,
report whether validation was performed. Syntax, formatting, static analysis,
and non-mutating local validation may be run directly when they stay inside the
repository and do not deploy or mutate external systems.

Ask for explicit user approval before running scripts, smoke tests, deployment
commands, Terraform `apply` or `destroy`, AWS CLI mutations, Kubernetes
mutations, or any validation that provisions, changes, or deletes resources.
Never imply a change is validated unless the validation command actually ran
and completed successfully.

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
