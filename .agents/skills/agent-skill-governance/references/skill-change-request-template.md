# Skill Change Request Template

Use this file when proposing any persistent change to skills, references,
agent docs, or agent config.

## Decision

- [ ] No change
- [ ] Add new skill
- [ ] Update existing skill
- [ ] Split skill
- [ ] Merge skills
- [ ] Move guidance to global agent guidance
- [ ] Move long-form documentation to docs
- [ ] Add reference only
- [ ] Optimize token usage

## Target

Path:

```text
<path>
```

## Reason

Explain why this should become persistent agent guidance.

## Evidence

List concrete evidence:

- repeated task:
- repeated mistake:
- missing rule:
- stale instruction:
- duplicated workflow:
- unclear skill boundary:
- excessive token cost:
- official or repository-specific best practice:

## Existing Coverage Checked

- `<path>`:
- `<path>`:
- `<path>`:

## Proposed Files

| File     | Action                           | Reason     |
| -------- | -------------------------------- | ---------- |
| `<path>` | create/update/delete/move/rename | `<reason>` |

## Proposed Patch Summary

Describe the change in plain language.

## Risk Assessment

### Risk if changed

-

### Risk if not changed

-

## Token Cost Consideration

- Current issue:
- Proposed reduction:
- Behavior preserved:

## Approval Gate

No changes may be applied until the user explicitly approves this exact
proposal.

## Approval Wording

Use a clear yes/no approval request:

```text
I found a possible agent-skill governance change.

Proposed action:
- <create/update/delete/split/merge/rename/move/optimize/minimize>
- Target path: <path>
- Reason: <why this is needed>
- Files that would change:
  - <file 1>
  - <file 2>

I will not modify anything until you approve.

Please reply with one of:
- approve: apply exactly this proposed change
- revise: adjust the proposal first
- reject: do not make this change
```

Valid approval examples:

- `approve`
- `approved`
- `同意，執行`
- `可以，照這個改`
- `確認，執行`
- `apply this patch`
- `yes, apply it`

Not approval:

- `看起來不錯`
- `應該可以`
- `你覺得呢`
- `先幫我想想`
- `再確認一下`
- `這樣合理嗎`
- `looks good`

If the response is ambiguous, ask again instead of proceeding.

## Skill Gap Analysis Template

```markdown
## Skill Gap Analysis

### Trigger

Current task appears to touch a domain or workflow not fully covered by
existing skills.

### Domain

<domain/tool/platform/workflow>

### Existing Coverage Checked

- `<path>`: <checked / not found / relevant files listed>
- `<path>`: <checked / not found / relevant files listed>
- `<path>`: <checked / not found / relevant files listed>

### Coverage Assessment

<covered | partially covered | not covered | uncertain>

### Best-Practice Availability

- Existing best practices found: <yes/no/uncertain>
- Source:
  - `<path>`: <summary>
- Missing best practices:
  - <gap>

### Recommendation

<No change | Add new skill | Update existing skill | Add reference |
Optimize existing guidance | Move guidance | Merge duplicate skills>

### Proposed Location

- Skill path: `<path>`
- Reference path: `<path>`
- Script path: `<path or not applicable>`
- Global guidance update: <yes/no>

### Structure Compatibility

- Existing structure followed: <yes/no>
- Pattern used:
  - <observed structure>

### Approval Required

I will not modify anything until you approve.

Please reply with:
- `approve` to apply this exact proposal
- `revise` to adjust it first
- `reject` to skip it
```

## Proposed New Skill Template

````markdown
## Proposed New Skill

### Name

`<proposed-skill-name>`

### Reason

<why this skill is needed>

### Existing Coverage

<what existing skills and guidance were checked>

### Best Practices Used

- `<source or file>`: <summary>

### Proposed Structure

```text
.agents/
└── skills/
    └── <proposed-skill-name>/
        ├── SKILL.md
        └── references/
            └── <optional-reference-files>
```

### Files To Create

- `<path>`

### Files To Modify

- `<path>`

### Behavior Preserved

- approval rules:
- safety rules:
- validation rules:
- repository conventions:

### Token Cost Consideration

- primary skill file kept concise: <yes/no>
- long content moved to references: <yes/no/not needed>
- scripts separated into scripts directory: <yes/no/not needed>

### Approval Required

I will not create or modify anything until you approve.

Please reply with:
- `approve` to create this skill exactly as proposed
- `revise` to change the proposal first
- `reject` to skip this skill
````

## Patch Preview Requirement

If file changes are proposed, provide a patch preview or precise patch summary.
If the patch is large, summarize it, but still list every file that would be
created, modified, moved, renamed, or deleted.
