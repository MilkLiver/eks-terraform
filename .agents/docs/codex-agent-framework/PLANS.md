# PLANS.md

Use this file for non-trivial Codex tasks that require planning before implementation.

## Plan Template

### Goal

Describe the target outcome.

### Context

List relevant files, directories, commands, documentation, tickets, PRs, or logs.

### Constraints

Document security, compatibility, architecture, operational, style, and migration constraints.

### Applicable Skills

List all matching skills under `skills/*/SKILL.md`.

### Proposed Approach

Break the task into small, reviewable phases.

### Validation Plan

List commands to run before and after implementation.

Examples:

```bash
terraform fmt -recursive
terraform validate
tflint
trivy config .
checkov -d .
kubectl apply --dry-run=server -f <file>
```

### Rollback / Blast Radius

Explain what can fail, how to detect it, and how to roll back.

### Progress Log

Record meaningful changes and validation results.

### Completion Criteria

Define what must be true before the task is done.
