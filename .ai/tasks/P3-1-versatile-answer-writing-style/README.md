# Versatile answer and writing style

## Original request

"Get from my old harness for claude a versatile style of answer rules. Prepare a PR here to incorporate useful style rules"

## Severity

Additive

## Priority

P3 — Establish reusable communication guidance across assistant responses and authored work.

## Context and constraints

- Source: `Aeomanate/ClaudeTooling`, especially `claude/skills/orchestrator/shared/rules/style.md`.
- Target: the reusable Harness repository.
- Extract model-independent communication principles and adapt them to varied audiences, tasks and output formats.
- Exclude Claude-only tools, agent orchestration mechanics and restrictions that make ordinary communication rigid.
- Inspect the source repository's hooks, content predicates, diff validators, tests and generation scripts for reusable enforcement patterns.
- Preserve the existing evidence, documentation-quality and content-ownership standards.
- Keep one canonical owner for the new guidance and update mandatory navigation.
- Prefer direct positive statements. Avoid contrastive "X, not Y" phrasing when a direct statement communicates the intended behavior.

## Acceptance criteria

- A canonical shared standard defines versatile rules for answers and authored content.
- Guidance covers clarity, directness, structure, audience fit, factual precision, uncertainty, duplication, reading order, terminology, comments and honest reporting.
- Rules adapt to the user's requested format and the task's needs.
- Model-specific tools, role mechanics and inflexible stylistic bans are excluded.
- Useful script patterns are captured with their limits; destructive rewriting and low-precision global bans are excluded.
- Automation guidance distinguishes incremental advisory feedback, deterministic checks and human editorial judgment.
- The standards index and root repository index identify the new standard in the mandatory reading set.
- Related existing standards remain authoritative for evidence, documentation maintenance and repository reporting.
- Links, navigation, repetition and applicable repository checks pass.
- The PR records the extraction source and a concise rationale for adaptations.

## Subtasks

- [x] Capture request and plan | Record source, scope, constraints, acceptance criteria and ordered implementation plan.
- [x] Extract reusable principles | Compare the source style rules with current Harness standards.
- [x] Investigate scripted enforcement | Inspect hooks, shared predicates, diff/document validators, test coverage and prompt-generation scripts.
- [x] Write canonical communication standard | Define model-independent guidance with context-sensitive formatting.
- [x] Add automation guidance | Define safe reusable style-check patterns.
- [x] Record script investigation | Capture reusable enforcement patterns and limits.
- [x] Record historical task mappings | Preserve exact task ownership for earlier commits.
- [x] Incorporate safe automation patterns | Define narrow checks, changed-content scope, advisory warnings, shared predicates, explicit reports and test expectations.
- [x] Update standards index | Add the communication standard to mandatory shared reading.
- [x] Update repository index | Identify the communication standard as a canonical owner.
- [x] Validate consistency and links | Inspect ownership, wording, navigation, local references and source automation patterns; await hosted CI checks.
- [x] Prepare review PR | Record implementation and validation evidence in the PR.

## Pull-request allocation

- Harness PR: #217

## Script investigation findings

Source repository: `Aeomanate/ClaudeTooling`.

- `claude/hooks/check_content.py` and `claude/hooks/_checks.py`: incremental warnings over newly inserted text, with shared check predicates.
- `git_hooks_impl/entry_points/commands/check_comment_style.py`: deterministic diff scanning for narrow comment-style rules; it explicitly separates mechanical checks from semantic proportionality review.
- `claude/hooks/check_line_citations.py`: read-only, fail-open detection with actionable line reporting.
- `git_hooks_impl/entry_points/commands/validate_skill_conventions.py`: explicit check registry, whole-document validation and structured issue counts.
- `claude/hooks/check_deleted_references.py`: contextual, question-form reminder deferred until the author switches files; useful for reducing repeated warnings and preserving legitimate exceptions.
- `claude/hooks/check_em_dash.py`: automatic rewrite of existing file content beyond the edited fragment; unsuitable as a general style-enforcement pattern.

Adaptation: the canonical standard now documents safe automation patterns. No new runtime style linter is added: broad prose-quality heuristics have substantial false-positive risk, and the source predicates are mostly Claude skill-tree or code-comment specific. Human review remains responsible for semantic style.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| b445793ac75d21c4cc47e82a7d24564b2e8d7bfe | Versatile answer and writing style | Write canonical communication standard | Preserve the exact implementation commit whose initial task label used the shorter canonical wording. |
| d00b885afe93b466720afa98c2caf321689866ec | Versatile answer and writing style | Update standards index | Preserve the standards-index commit under its current explicit task item. |
| be9d75682251ed7fde788559c4dce9873f8707bb | Versatile answer and writing style | Update repository index | Preserve the root-index commit under its current explicit task item. |
| f6245c6ec029e07e544520378286ab77bf787588 | Versatile answer and writing style | Add automation guidance | Preserve the automation-guidance commit under its current explicit task item. |
| e8bf314d5c4faa5b98c9c8c753e123d7dc55f977 | Versatile answer and writing style | Record script investigation | Preserve the source-script investigation commit under its current explicit task item. |
| 053942ac20c34ea0c4cfd02ae14f34ebc1feea19 | Versatile answer and writing style | Record historical task mappings | Preserve the exact task-history reconciliation commit. |
