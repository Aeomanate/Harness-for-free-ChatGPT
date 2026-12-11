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
- [x] Read repository instructions and inventory all maintained Markdown files (34 files).
- [x] Build the file ownership/content-boundary map for all 34 files.
- [x] Audit content placement, duplication, references and unexplained fields.
- [x] Apply owner-first corrections and dependent navigation updates.
- [ ] Run exact-head validators and record evidence, exceptions and remaining work.

## Current findings

- Moved Change discipline from `.ai/rules/REPOSITORY_INVARIANT.md` to `.ai/workflows/DOCUMENTATION_MAINTENANCE.md`; it is a documentation-maintenance procedure, not a repository invariant.
- Moved out-of-scope task capture from `.ai/rules/EXECUTION_POLICY.md` to `.ai/workflows/TASKS_AND_COMMITS.md`; it is a task-management procedure.
- Removed duplicated research steps from `.ai/rules/EVIDENCE_AND_RESEARCH.md`; the research workflow owns the procedure and the rule file owns evidence handling.
- Reduced repeated work-context package and patch-bundle contract details by linking to their canonical component documents.
- Made repository, rule, workflow and tool entry-point navigation clickable; corrected relative link paths against the exact Git tree.
- Removed an unsupported domain-module packaging constraint from Task 01. Task 01 now points to Task 04 for the single real-consumer acceptance run.
- Clarified Task 05's dependency on Task 04 and identified its source as [Aeomanate/ClaudeTooling](https://github.com/Aeomanate/ClaudeTooling).
- PR #1 and PR #2 remain open, non-draft and mergeable. PR #4 is open, draft and mergeable at head `17d3e1c628c041c6086cc36529e5d997660e05e1`.
- The latest PR #2 run did not publish a matching source snapshot artifact. The full repository link scan and repetition inventory have not yet been run on the post-edit exact head; they remain the final validation step.
