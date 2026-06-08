---
name: agent-skill-governance
description: >-
  Use when inspecting `.agents`, evaluating skill coverage, detecting duplicate
  or overlapping skills, proposing skill additions or changes, optimizing skill
  content, reducing skill token cost, or placing best-practice guidance into
  the repository's agent skill structure. Never create, modify, move, delete,
  merge, split, or optimize agent files without explicit user approval.
---

# Agent Skill Governance

Use this skill to analyze and govern repository-local agent skills. It is for
skill/guidance work only; pair it with domain skills when the guidance concerns
AWS, EKS, Terraform, security, or another technical area.

## Non-Negotiable Approval Gate

File-system changes require explicit user approval before execution.

Approval is required before:

- creating, modifying, deleting, moving, renaming, merging, splitting, or
  optimizing files under `.agents/`
- changing skill triggers, approval behavior, sandbox behavior, tool behavior,
  MCP behavior, agent config, or durable guidance
- moving guidance between `SKILL.md`, `references/`, `.agents/docs/`, scripts,
  config, or global agent instructions

Allowed without approval:

- read files
- inspect folder structure
- detect gaps, overlap, duplication, stale content, or token-cost issues
- draft recommendations, patch summaries, and proposed file lists

If approval is ambiguous, ask again. Do not treat "looks good" or "seems fine"
as approval.

## Required Inspection Scope

Before proposing skill changes, inspect the current structure rather than
assuming one. Check the relevant subset of:

- `.agents/`
- `.agents/config/`
- `.agents/docs/`
- `.agents/skills/`
- `.agents/skills/*/SKILL.md`
- `.agents/skills/*/references/`
- `.codex/`
- `AGENTS.md`
- `AGENTS.override.md`
- `.cursor/`
- `.github/copilot-instructions.md`
- workflow or best-practice docs under `docs/`, `references/`, or readme files

For this repository, the default skill structure is:

```text
.agents/
`-- skills/
    `-- <skill-name>/
        |-- SKILL.md
        `-- references/
            `-- <optional-reference-files>
```

## Core Workflow

1. Inspect existing agent-related files and conventions.
2. Identify the goal: gap analysis, duplicate analysis, new skill proposal,
   optimization, placement decision, or review.
3. Compare against current skills, references, docs, config, and AGENTS.md.
4. Classify coverage and overlap.
5. Recommend the least invasive change.
6. List every file that would be created, modified, moved, renamed, or deleted.
7. Provide a patch summary or patch preview.
8. Wait for explicit approval.
9. Apply only the approved scope.
10. Validate and summarize.

## Placement Rules

Prefer `.agents/README.md` as the repo-wide agent framework readme.

Prefer `.agents/docs/` for long-form framework documentation, onboarding,
operating model, or content broader than one skill.

Prefer `.agents/config/` for agent runtime/tool/model configuration examples.

Prefer `.agents/skills/<skill-name>/SKILL.md` for concise, reusable,
task-specific workflow rules that should load when the skill is selected.

Prefer `.agents/skills/<skill-name>/references/` for long examples,
checklists, templates, command-heavy details, or low-frequency material.

Prefer scripts only when the repository already supports scripts or the user
approves adding script support.

## Duplicate Classification

Use the detailed guide in `references/duplicate-skill-analysis.md`.

Classify possible duplication as:

- exact duplicate
- functional duplicate
- partial overlap
- same domain, different purpose
- not duplicate

Do not merge skills when similarity is only naming-level, tool-level,
platform-level, or based on generic safety rules. If evidence is uncertain,
classify as partial overlap or same domain, different purpose.

## Optimization Rules

Use `references/skill-token-optimization.md` for detailed guidance.

Optimize only when behavior can be preserved. Preserve:

- trigger clarity
- approval gates
- safety restrictions
- validation steps
- domain-specific constraints
- repository-specific conventions
- known failure protections

Prefer reducing token cost by moving low-frequency details from `SKILL.md` to
`references/`, not by deleting critical behavior.

## New Skill Rules

Before proposing a new skill, verify:

- no existing skill already covers the same domain, intent, workflow, and output
- the guidance is reusable and not one-off
- a skill is a better home than AGENTS.md, `.agents/docs/`, or a reference file
- the proposed scope is narrow and not a catch-all
- no secrets or sensitive data are included
- approval, validation, and safety rules are included where relevant

## Safety Rules

Never persist:

- passwords, API keys, access tokens, refresh tokens, or credentials
- private keys, certificates, or production secrets
- customer secrets or sensitive personal data
- temporary conversation-only details

Do not turn assumptions into permanent rules. If evidence is weak, mark the
recommendation as uncertain.

## Required Outputs

Use the templates in `references/skill-change-request-template.md` for proposed
changes and approval wording.

When duplicate skills are suspected, use
`references/duplicate-skill-analysis.md`.

When optimizing a skill, use `references/skill-token-optimization.md`.

Before applying an approved change, run the checklist in
`references/skill-review-checklist.md`.

## Validation

After approved changes:

- verify expected files exist
- inspect `git diff`
- scan changed files for obvious secrets or sensitive data
- confirm approval gates and safety rules were not weakened
- report validation actually performed

## References

Load only when needed:

- `references/duplicate-skill-analysis.md`
- `references/skill-change-request-template.md`
- `references/skill-review-checklist.md`
- `references/skill-token-optimization.md`
