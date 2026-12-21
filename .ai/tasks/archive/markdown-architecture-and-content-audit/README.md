# Markdown architecture and content audit: Markdown architecture and content audit

## Original request

> Are you sure that all md files do what they should?
>
> # Change discipline
>
> 1. Find the canonical owner.
> 2. Update the owner first.
> 3. Change dependents only when their meaning or navigation changes.
> 4. Remove duplicated copies; do not replace them with paraphrases.
> 5. Keep unrelated domains separate.
> 6. Preserve uncertainty and conflicting evidence.
> 7. Validate links, references, repeated facts and unexplained fields.
>
> Is it in the right place? I think, it's a part of some workflow, and not an invariant. Ensure that each file consists of what it is expected to consist of. It may be a large task, so write its definition and progress first and execute.


## Severity

Substantial

## Purpose

Verify that every maintained Markdown file has a clear owner and contains only the information its role is expected to own. Correct misplaced procedures, duplicated facts, stale navigation, ambiguous references and unexplained fields without flattening distinct domains or inventing certainty.

## Scope

- Audit every maintained `.md` file in the repository, including root documentation, AI guidance, workflows, standards, task records, templates and tool/component documentation.
- Identify each file's role, canonical content owner, intended audience and expected content boundaries.
- Check whether each section belongs in its current file; move content only to a better canonical owner and update dependents only when meaning or navigation changes.
- Remove true duplicated copies rather than replacing them with paraphrases.
- Preserve uncertainty and conflicting evidence; do not silently resolve either.
- Validate relative links, anchors, references, repeated facts, task/status claims and unexplained fields.
- Separate repository invariants, execution policies, workflow procedures, domain guidance, templates and task records.
- Keep unrelated domains separate and avoid speculative compatibility or lifecycle material.

## Dependencies and order

- Work on the active documentation/task-tracking branch.
- Audit current repository instructions and the full Markdown inventory before editing.
- Update canonical owners first; then update only affected navigation and dependent references.
- Run the repository's Markdown/link/content validators after edits.

## Acceptance criteria

- Every maintained Markdown file has an identified purpose, owner, audience and content boundary.
- Each section is located with the correct owner; workflow procedures are not presented as universal invariants.
- No unexplained duplicate canonical facts remain.
- Links, anchors and internal references resolve, or are explicitly documented as intentionally external/unavailable.
- Conflicting evidence and uncertainty remain visible.
- Task records and status claims match repository state.
- All applicable repository checks pass; remaining exceptions are listed with evidence and rationale.

## Progress

- [x] Create audit task record | Define scope and acceptance before editing.
- [x] Inventory maintained Markdown | Read instructions and list all 34 files.
- [x] Build ownership map | Record owner, purpose and boundaries for all files.
- [x] Audit content placement | Check placement, duplication, references and unexplained fields.
- [x] Apply owner-first corrections | Update canonical owners and affected navigation.
- [x] Run exact-head full validation | Full adapter passed; detailed results are in the audit artefact.
- [x] Review repetition inventory | No identical files or repeated sentences; clusters classified in artefact.
- [x] Align standards/workflow ownership | Keep procedures in workflows and shared policy in standards.
- [x] Consolidate shared standards | Move shared policies and update all references.
- [x] Revalidate standards layout | Adapter 10/10; 34 Markdown files, 81 targets, zero link errors.

- [x] Normalize commit history | Replace incremental edits with task-linked reviewable commits.
- [x] Remove duplicated index guidance | Keep mandatory reading ownership in root INDEX.md.
- [x] Normalize active task checklists | Match every active task record to the template.
- [x] Reconcile active task status | Update consumer CI lifecycle, consumer CI security and reliability and portable pull request review workflow after prerequisite merges; synchronize PR4 with current main and refresh its handoff.

## Current findings

- The [audit artefact](artefacts/content-audit.md) contains the file-by-file ownership map, corrections, validation evidence and repetition-cluster disposition.
- [Content ownership standards](../../../standards/content-ownership-standards.md) defines the standards/workflow boundary; [Documentation maintenance](../../../workflows/DOCUMENTATION_MAINTENANCE.md) verifies it during future reviews.

## Pull-request allocation

- PR #4; the task record and audit changes are included on the active branch. portable session patch-applier distribution remains a separate follow-up; its [task record](../../P1-1-portable-session-patch-applier-distribution/README.md) owns its dependency and acceptance criteria.
