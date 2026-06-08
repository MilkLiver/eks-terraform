# Duplicate Skill Analysis Guide

## Classification

### Exact duplicate

Use this classification only when skills have:

- same domain
- same trigger intent
- same workflow
- same expected output
- no meaningful unique constraints

Recommended action:

- merge
- preserve strongest constraints
- keep clearer description
- deprecate duplicate only after approval

### Functional duplicate

Use this classification when skills have different wording but cause
effectively the same behavior.

Recommended action:

- consolidate
- preserve unique details
- remove repeated rules
- move long details into references

### Partial overlap

Use this classification when skills share guidance but serve different scopes.

Recommended action:

- do not merge by default
- clarify boundaries
- extract shared reference if useful

### Same domain, different purpose

Use this classification when skills share a domain but target different phases,
layers, responsibilities, or outputs.

Recommended action:

- do not merge
- clarify descriptions if needed
- add cross-reference only if helpful

### Not duplicate

Use this classification when overlap is generic, superficial, or limited to
common safety rules.

Recommended action:

- no merge

## Merge Eligibility

Merge may be proposed only when all are true:

- [ ] Same domain.
- [ ] Same or highly similar user intent.
- [ ] Same or nearly same expected output.
- [ ] Mostly redundant workflow.
- [ ] Unique constraints can be preserved.
- [ ] Merge reduces ambiguity or token cost.
- [ ] Merged skill remains focused.
- [ ] User can review before changes.

## Do Not Merge When

- [ ] Similarity is only name-level.
- [ ] Similarity is only tool-level.
- [ ] Similarity is only platform-level.
- [ ] Skills cover different lifecycle phases.
- [ ] Skills cover different responsibilities.
- [ ] Merge would create an over-broad skill.
- [ ] Merge would weaken trigger clarity.
- [ ] Merge would hide important safety rules.
- [ ] Evidence is uncertain.

## Analysis Method

Compare candidate skills by:

- names and descriptions
- trigger conditions
- domains
- workflows
- expected outputs
- references
- scripts
- validation steps
- approval gates
- prohibited actions
- examples
- checklists

Name similarity is not enough. Generic safety rules, common validation steps,
or shared platform terminology do not prove duplication.

## Required Output Template

```markdown
## Duplicate Skill Analysis

### Candidate Skills

| Skill | Path | Current Purpose |
|---|---|---|
| `<skill-a>` | `<path>` | `<purpose>` |
| `<skill-b>` | `<path>` | `<purpose>` |

### Classification

<Exact duplicate | Functional duplicate | Partial overlap |
Same domain, different purpose | Not duplicate>

### Evidence

#### Similarities

- <similar trigger>
- <similar workflow>
- <similar output>
- <similar references>

#### Differences

- <different trigger>
- <different scope>
- <different output>
- <different constraints>

### Merge Safety Assessment

- Same domain: <yes/no/uncertain>
- Same trigger intent: <yes/no/uncertain>
- Same output expectation: <yes/no/uncertain>
- Unique rules preserved: <yes/no/uncertain>
- Risk of over-broad skill: <low/medium/high>
- Recommendation confidence: <low/medium/high>

### Recommendation

<Do not merge | Merge | Clarify boundaries | Extract shared reference |
Deprecate one skill>

### Approval Required

I will not modify anything until you approve.
```
