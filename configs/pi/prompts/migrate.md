---
description: Investigate a software or configuration migration incrementally
---

# Migration investigation

## Objective

$ARGUMENTS

Evaluate the migration before implementation. Preserve existing functionality unless a change is explicitly agreed upon.

## Operating constraints

- Do not modify repository files without approval.
- Temporary research files and documentation may be created.
- Inspect existing configuration before making assumptions.
- Prefer official documentation and upstream source code.
- Verify compatibility against the relevant software versions.
- Do not speculate when evidence is available.
- Record unresolved questions rather than repeatedly investigating them.

## External memory

Create a dedicated working directory under `/tmp/` for this migration.

Maintain:

- `inventory.md`: Existing configuration, behaviour, dependencies and source references.
- `mapping.md`: Target equivalents, compatibility, differences and decisions.
- `progress.md`: Objective, requirements, completed work, documentation locations, unresolved questions and next steps.

If working documents already exist for this migration, resume from them rather than starting over.

## Phase 1 — Source inventory

- Identify relevant configuration files and integrations.
- Extract existing settings, behaviours and dependencies.
- Preserve exact values where they matter.
- Organise findings by functional category.
- Record source file paths and relevant references.
- Write the inventory incrementally.

Once complete, update the progress record and stop. Recommend starting a fresh session for Phase 2.

## Phase 2 — Migration mapping

Read the progress record and relevant inventory sections.

Process one functional category at a time:

1. Read the relevant inventory section.
2. Locate the corresponding target documentation.
3. Read only the necessary documentation sections.
4. Identify equivalent functionality and compatibility differences.
5. Record findings in the mapping document.
6. Update progress before proceeding.

Avoid repeatedly reading the original configuration or loading entire documentation collections.

Classify each finding as:

- Direct equivalent
- Alternative approach
- Unsupported
- Requires verification

## Context management

- Prefer targeted searches and bounded file reads.
- Do not load multiple large documents unnecessarily.
- Externalise useful findings as soon as they are established.
- Do not reread completed research without a specific reason.
- Avoid lengthy reasoning about already resolved questions.
- When context pressure becomes significant, finish the current category, save progress and stop for a fresh session.

## Phase 3 — Discussion

Consolidate the recorded findings into:

- Migration feasibility
- Feature equivalence
- Functional gains and losses
- Required configuration changes
- Outstanding decisions
- Recommended implementation sequence
- Validation and rollback considerations

Discuss only material trade-offs. Ask the user about decisions that cannot reasonably be inferred.

Stop before implementation and await explicit approval.
