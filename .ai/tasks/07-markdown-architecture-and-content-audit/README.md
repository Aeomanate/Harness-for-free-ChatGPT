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
- [x] Read repository instructions and inventory all maintained Markdown files (34 files, including this task's audit artefact).
- [x] Build the file ownership/content-boundary map.
- [ ] Audit remaining content placement, duplication, references and unexplained fields.
- [ ] Apply remaining owner-first corrections and dependent navigation updates.
- [ ] Run validators and record evidence, exceptions and remaining work.

## Current findings

- Moved Change discipline from `.ai/rules/REPOSITORY_INVARIANT.md` to `.ai/workflows/DOCUMENTATION_MAINTENANCE.md`; it is a documentation-maintenance procedure, not an invariant.
- Moved out-of-scope task capture from `.ai/rules/EXECUTION_POLICY.md` to `.ai/workflows/TASKS_AND_COMMITS.md`; it is a task-management procedure.
- Removed the duplicated step-by-step research procedure from `.ai/rules/EVIDENCE_AND_RESEARCH.md`; the research workflow owns the procedure, while the rule file owns evidence handling.
- Reduced duplicated package-format and patch-bundle detail by linking to `WORK_CONTEXT.md` and the session tool README.
- Made root, rule, workflow and tool navigation entries clickable. One utilities-to-workflow relative link was corrected after path review.
- Removed an unsupported domain-module packaging follow-up from Task 01. Task 01 now points to Task 04 for the single real-consumer acceptance run.
- Identified the ClaudeTooling reference as [Aeomanate/ClaudeTooling](https://github.com/Aeomanate/ClaudeTooling) and restored its named source documents in Task 05.
- PR #1 and PR #2 remain open, non-draft and mergeable. PR #4 remains open and draft; no merge or ready transition was performed.
- The latest PR #2 run did not publish a matching source snapshot artifact. Full post-edit Markdown validation is still pending; current link destinations have been checked against the exact repository tree.
