# Task 07: Markdown architecture and content audit

## Purpose

Verify that every maintained Markdown file has a clear owner and contains only the information its role is expected to own. Correct misplaced procedures, duplicated facts, stale navigation, ambiguous references and unexplained fields without flattening distinct domains or inventing certainty.

## Scope

- Audit every maintained `.md` file in the repository, including root documentation, AI guidance, workflows, rules, task records, templates and tool/component documentation.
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

- [x] Create task record before beginning the audit, on the active working branch.
- [x] Read repository instructions and inventory all 33 maintained Markdown files.
- [ ] Build file ownership/content-boundary map.
- [ ] Audit content placement, duplication, references and unexplained fields.
- [ ] Apply owner-first corrections and dependent navigation updates.
- [ ] Run validators and record evidence, exceptions and remaining work.

## Current findings

- Moved the seven-step Change discipline procedure from `.ai/rules/REPOSITORY_INVARIANT.md` to `.ai/workflows/DOCUMENTATION_MAINTENANCE.md`. It is explicitly scoped as a documentation-maintenance procedure, not a repository invariant.
- Updated the rules index to stop advertising Change discipline as an invariant.
- The Markdown inventory contains 33 files. The detailed ownership and issue map is being built in `artefacts/content-audit.md`.
- The latest PR #1 and PR #2 metadata still shows both open, non-draft and mergeable. PR #4 is open and draft; no merge or ready transition was performed.
- A matching exact-head repository snapshot artifact was not present in the latest PR #2 run. Broad local execution of repository validators is therefore not yet evidenced; connector-based source review is in progress.
