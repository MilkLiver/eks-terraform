# Skill Token Optimization Guide

## Goal

Reduce token usage while preserving:

- behavior
- trigger clarity
- approval gates
- safety rules
- validation steps
- domain-specific constraints
- known failure protections

## Prefer This Order

1. Remove exact duplicate sentences.
2. Replace verbose prose with concise rules.
3. Convert long paragraphs into checklists.
4. Move long examples into references.
5. Move command-heavy content into references.
6. Move long-form documentation into docs.
7. Keep only trigger, scope, workflow, constraints, approval gates, and
   validation in the primary skill file.
8. Add short references to supporting files.
9. Preserve all critical behavior.

## Good Candidates for References

Move content to references when it is:

- example-heavy
- checklist-heavy
- command-heavy
- rarely needed
- too long for initial skill loading
- useful only after the skill is selected

## Good Candidates for Docs

Move content to docs when it is:

- framework-level documentation
- onboarding guidance
- long-form explanation
- architecture or operating model guidance
- broader than a single skill

## Do Not Remove

- approval gates
- safety restrictions
- validation steps
- trigger boundaries
- "do not use when" rules
- critical commands
- source-of-truth references
- known failure cases
- repository-specific constraints

## Optimization Output

Before optimization, report:

- current approximate size
- proposed approximate size
- expected reduction
- confidence
- behavior preservation risk
- files to modify
- files to create
- files to move
- approval requirement

## Optimization Analysis Template

```markdown
## Skill Optimization Analysis

### Target Skill

- Name:
- Path:
- Current role:

### Optimization Type

- [ ] remove duplicate content
- [ ] compress wording
- [ ] move examples to references
- [ ] move commands to references
- [ ] split skill
- [ ] merge duplicate skills
- [ ] clarify trigger
- [ ] move global guidance to `.agents/README.md`
- [ ] move long-form documentation to `.agents/docs/`

### What Will Be Preserved

- trigger behavior:
- safety rules:
- approval gates:
- validation steps:
- domain-specific constraints:

### What Will Change

- content removed:
- content moved:
- content rewritten:
- content added:

### Token Reduction Estimate

- Current approximate size:
- Proposed approximate size:
- Expected reduction:
- Confidence:

### Risk

- Risk of losing behavior:
- Risk of over-compression:
- Risk of worse skill selection:

### Recommendation

<optimize | do not optimize | split first | merge first |
move to global guidance | move to docs>

### Approval Required

I will not modify anything until you approve.
```
