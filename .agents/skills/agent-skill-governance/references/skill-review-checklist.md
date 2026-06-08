# Skill Review Checklist

Use this checklist before proposing or applying skill changes.

## Structure

- [ ] The current repository skill structure was inspected.
- [ ] The proposed structure follows existing conventions.
- [ ] The primary skill filename follows existing conventions.
- [ ] The reference layout follows existing conventions.
- [ ] No new structure is introduced without approval.

## Trigger Quality

- [ ] The skill has a narrow and clear use case.
- [ ] The description clearly states when the skill should be used.
- [ ] The skill states when it should not be used.
- [ ] The skill does not overlap unnecessarily with another skill.
- [ ] The skill is not a catch-all.

## Instruction Quality

- [ ] The workflow is actionable.
- [ ] The skill defines allowed actions.
- [ ] The skill defines prohibited actions.
- [ ] The skill includes validation or verification steps.
- [ ] The skill avoids vague preferences.
- [ ] The skill avoids stale assumptions.

## Duplicate Skill Review

- [ ] Existing skills were checked before proposing a new skill.
- [ ] Similar names were not treated as duplicates by themselves.
- [ ] Similar tools or platforms were not treated as duplicates by themselves.
- [ ] Candidate duplicates were classified correctly.
- [ ] Merge was proposed only when domain, trigger intent, workflow, and
  output are highly similar.
- [ ] Unique constraints from each skill are preserved.
- [ ] The merged skill would not become too broad.
- [ ] The merge would reduce ambiguity or token cost.

## Token Optimization Review

- [ ] The optimized skill preserves the same behavior.
- [ ] The optimized skill preserves approval gates.
- [ ] The optimized skill preserves safety rules.
- [ ] The optimized skill preserves validation steps.
- [ ] Repeated global rules were moved to global guidance where appropriate.
- [ ] Long examples were moved to references where appropriate.
- [ ] Command-heavy content was moved to references or scripts where
  appropriate.
- [ ] Long-form documentation was moved to docs where appropriate.
- [ ] The primary skill file remains clear enough for correct invocation.
- [ ] The optimization does not over-compress critical context.

## Safety

- [ ] No secrets are embedded.
- [ ] No private credentials are embedded.
- [ ] No sensitive personal data is embedded.
- [ ] No destructive action is allowed without approval.
- [ ] File writes require explicit approval.

## Approval

- [ ] All proposed file changes are listed.
- [ ] A patch preview or clear summary is provided.
- [ ] The user has explicitly approved before any change is applied.
