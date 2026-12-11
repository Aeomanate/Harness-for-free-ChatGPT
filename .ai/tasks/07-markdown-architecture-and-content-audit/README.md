# Task 07: Markdown architecture and content audit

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
- [x] Run connector-based local link audit | 56 local targets and 2 fragments checked across 34 files; 0 missing targets/fragments. Rechecked changed task files and verified all 5 external ClaudeTooling source documents.
- [ ] Run the repository-owned full Markdown link scan and full repetition inventory on the exact current head.

## Current findings

- Moved Change discipline from `.ai/rules/REPOSITORY_INVARIANT.md` to `.ai/workflows/DOCUMENTATION_MAINTENANCE.md`; it is a content-maintenance procedure, not a repository invariant.
- Moved out-of-scope task capture from `.ai/rules/EXECUTION_POLICY.md` to `.ai/workflows/TASKS_AND_COMMITS.md`; it is a task-management procedure.
- Removed duplicated research steps from `.ai/rules/EVIDENCE_AND_RESEARCH.md`; the research workflow owns the procedure and the rule file owns evidence handling.
- Reduced repeated work-context package and patch-bundle contract details by linking to their canonical component documents.
- Made repository, rule, workflow and tool entry-point navigation clickable; corrected relative link paths against the exact Git tree.
- Removed an unsupported domain-module packaging constraint from Task 01. Task 01 now points to Task 04 for the single real-consumer acceptance run.
- Clarified Task 05's dependency on Task 04 and linked the verified ClaudeTooling source documents.
- Added severity and acceptance criteria to active task records and aligned the task template/workflow contract.
- PR #1 and PR #2 remain open, non-draft and mergeable. PR #4 is open and draft; its mergeability is rechecked at handoff.
- The latest PR #2 run did not publish a matching source snapshot artifact. The repository-owned full link scan and full repetition inventory have not run on this exact head; they remain the final validation gate.

## Pull-request allocation

- PR #4; the task record and audit changes are included on the active branch. Task 06 remains a separate follow-up; its [task record](../06-portable-session-patch-applier-distribution/README.md) owns its dependency and acceptance criteria.
