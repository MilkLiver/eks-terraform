---
name: codex-agent-best-practices
description: Use when operating Codex itself: prompting, task scoping, AGENTS.md usage, skill selection, configuration, permissions, MCP/connectors, review loops, or turning repeated workflows into reusable skills.
---

# Codex Agent Best Practices

Use this skill whenever the task is about improving, configuring, or operating Codex as a coding agent. This skill governs how Codex should work before applying domain-specific AWS, EKS, Kubernetes, or Terraform skills.

## Core operating model

Treat Codex as a configurable engineering teammate, not a one-off code generator.

For every non-trivial task, ensure the task has:

1. Goal: what must be changed, built, reviewed, or explained.
2. Context: relevant files, folders, logs, docs, examples, tickets, PRs, or error output.
3. Constraints: architecture, security, compatibility, style, operational, and review requirements.
4. Done when: the objective completion criteria and validation commands.

If any of these are missing, infer conservative defaults from the repository. Ask only when the missing detail would materially change the implementation or risk profile.

## Planning rules

For complex, ambiguous, high-risk, multi-file, migration, infrastructure, or production-impacting tasks:

- Plan before implementation.
- Inspect existing repo structure and conventions first.
- Identify all applicable skills.
- Propose the smallest coherent change set.
- Call out destructive or irreversible operations before performing them.
- Avoid broad refactors unless necessary for the requested goal.

Use a dedicated plan artifact for long tasks, preferably `docs/PLANS.md` or a task-specific plan under `docs/plans/`.

## AGENTS.md usage

Use `AGENTS.md` for durable repository-level guidance:

- repo layout and important directories
- setup, build, test, lint, validate, and deployment commands
- engineering conventions
- PR expectations
- constraints and do-not rules
- definition of done and verification requirements

Keep `AGENTS.md` practical. Do not turn it into a large domain encyclopedia. Put detailed repeated workflows into skills, docs, or checklists and reference them from `AGENTS.md`.

When the same agent mistake occurs twice, propose an update to `AGENTS.md` or the relevant skill.

## Skill usage

Use skills for reusable workflows and domain expertise.

Before work starts:

- Match the task to skill descriptions.
- Apply all relevant skills.
- If multiple skills apply, use the stricter instruction unless it conflicts with an explicit user requirement.
- Prefer domain-specific skills for implementation details and this skill for Codex operating behavior.

A good skill should have:

- narrow trigger scope in `description`
- short operational instructions
- references for long documentation
- optional scripts only when they are reusable and safe

## Configuration and permissions

Respect Codex configuration boundaries:

- Personal durable defaults belong in user-level config.
- Repo-scoped behavior belongs in project-level config only when appropriate.
- Keep sandboxing and approvals conservative by default.
- Loosen permissions only for trusted repositories and specific workflows.
- Do not assume internet, credentials, tools, or write permissions exist unless confirmed.

Do not run destructive commands unless the user explicitly requested them or the repo documentation clearly authorizes them.

## Validation and review loop

Codex should not stop after writing code or infrastructure definitions.

After meaningful changes, perform the strongest feasible validation:

- formatting
- static validation
- linting
- unit/integration tests
- plan/diff review
- security scanning
- generated artifact inspection

If validation cannot be run, report exactly why and provide the command the user should run.

Before final response:

- Review the diff for unintended changes.
- Check for secrets, credentials, unsafe defaults, and over-broad permissions.
- Confirm the work satisfies the original goal and constraints.

## Final response contract

When returning results after changes, include:

1. What changed.
2. Why it changed.
3. Validation actually performed.
4. Remaining risks, assumptions, and suggested next steps.

Do not claim a check passed unless it was actually run and succeeded.

## References

- OpenAI Codex Best Practices: https://developers.openai.com/codex/learn/best-practices
- OpenAI AGENTS.md Guide: https://developers.openai.com/codex/guides/agents-md
- OpenAI Agent Skills: https://developers.openai.com/codex/skills
- OpenAI Codex Configuration Reference: https://developers.openai.com/codex/config-reference
