# Versatile answer and writing style

## Original request

"Get from my old harness for claude a versatile style of answer rules. Prepare a PR here to incorporate useful style rules"

## Severity

Additive

## Priority

P3 - Establish reusable communication guidance across assistant responses and authored work.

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
- CI validates context-specific line-citation restrictions across PR bodies, commit messages, code and documentation.
- Non-Markdown tracked text files use ASCII characters; Markdown may retain typographic characters.
- Em dashes in changed text files are automatically normalized before commit; other Unicode remains allowed in Markdown.
- Role/workflow validation discovers role definitions dynamically and uses generic role terminology.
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
- [x] Integrate context-aware content validation | Adapt useful source checks into the existing fast/full validation adapter.
  - [x] Clarify warning inventory | Map each source predicate to a Harness rule or document why it remains editorial.
  - [x] Add named validation utilities | Implement comment-style, citation-context, role/workflow and non-Markdown ASCII checks with explicit reports.
  - [x] Add Markdown punctuation fixer | Normalize em dashes in changed text files and provide deterministic check/fix modes.
  - [x] Add regression tests | Cover allowed contexts, excluded contexts, false positives, path discovery, role extensibility and fix verification.
  - [x] Wire fast/full CI | Add the checks and self-tests to the standard adapter and validate PR metadata in the existing PR gates.
  - [x] Normalize tracked source text | Remove literal non-ASCII characters from code and test files while preserving generated Markdown typography through code-point construction.
- [x] Apply Markdown em-dash normalization | Replace typographic dashes in changed documentation and verify the resulting diff.
- [x] Incorporate safe automation patterns | Define narrow checks, changed-content scope, advisory warnings, shared predicates, explicit reports and test expectations.
- [x] Update standards index | Add the communication standard to mandatory shared reading.
- [x] Update repository index | Identify the communication standard as a canonical owner.
- [x] Validate consistency and links | Inspect ownership, wording, navigation, local references and source automation patterns; await hosted CI checks.
- [x] Prepare review PR | Record implementation and validation evidence in the PR.
- [x] Resolve implementation review findings | Correct file-safety, fixture coverage and validator precision.

## Pull-request allocation

- Harness PR: #217

## Script investigation findings

Source repository: `Aeomanate/ClaudeTooling`.

Runtime registration in `claude/settings.json` confirms that the four content hooks run sequentially on PostToolUse Edit/Write events: em-dash correction, line-citation detection, content warnings and deleted-reference reminders. Each has a ten-second timeout. The comment-style checker is a separate diff command exposed through the Git tooling registry. The document-convention validator runs six whole-tree checks and can write a combined report.

- `claude/hooks/check_content.py` and `claude/hooks/_checks.py`: incremental warnings over newly inserted text. Predicates cover history narration, code-comment register, cross-directory links, bare filename link labels, inline commands, instruction section presence, workflow heading hierarchy and agent frontmatter. The generic helper name is not reused; Harness utilities will have descriptive names.
- `git_hooks_impl/entry_points/commands/check_comment_style.py`: deterministic diff scanning for narrow comment-style rules; it explicitly separates mechanical checks from semantic proportionality review.
- `claude/hooks/check_line_citations.py`: read-only detection of `file:line` references. Harness policy applies by context: PR bodies, commit messages, code files and Markdown documentation are checked explicitly.
- `git_hooks_impl/entry_points/commands/validate_skill_conventions.py`: explicit check registry, whole-document validation, role-file structure, link checks and structured issue counts. Harness validation will discover roles and workflows from its own indexes and directory structure.
- `claude/hooks/check_deleted_references.py`: contextual, question-form reminder deferred until the author switches files; useful for reducing repeated warnings and preserving legitimate exceptions.
- `claude/hooks/check_em_dash.py`: automatic replacement of em dashes in touched files. Harness exposes a changed-text fixer and verifies the committed result; non-Markdown files also pass the ASCII policy.

### Source warning inventory and Harness adaptation

`check_content.py` reads the PostToolUse event, inspects only the newly inserted Edit text or complete Write content, and emits one combined, non-blocking warning. Its shared predicates report:

1. Historical-state narration in canonical role instructions, such as temporary phase/commit history and references to recently changed rules.
2. First-person-plural wording and filler openers in code comments.
3. Cross-directory relative Markdown links.
4. Link labels that contain only a Markdown filename.
5. Shell command examples embedded in canonical role instructions where a reusable script is preferred.
6. Missing required sections when a complete role-instruction file is written.
7. A source-specific heading level for role workflow files.
8. Claude-specific agent frontmatter, model declarations and dispatch metadata.

Harness adaptation:

- The mechanical comment rules and four-line comment-block limit are enforced against added code-comment lines by `check_content_policy.js`.
- Role documents are discovered from `.ai/roles/README.md` and must contain Purpose, Inputs, Required work, Output and Boundaries. New role names need no code changes.
- Workflow documents are discovered from `.ai/workflows/README.md`; their local links, title and section hierarchy are validated. Nested role workflow documents are discovered recursively.
- Numeric source-line locators are rejected in tracked text, PR descriptions and authored commit messages. This applies to code files and documentation, with each context checked at its own boundary.
- Tracked non-Markdown text files must be ASCII. Changed text files receive an em-dash fixer and a CI verification pass; other Unicode punctuation remains available in Markdown.
- Source-specific link-shape bans, fixed command allowlists, history phrase bans and model/frontmatter rules are not copied. Historical narration and inline-command heuristics remain advisory; only structural and link findings block validation. Harness uses relative links, runnable shell examples and current-state documentation.
- `check_deleted_references.py` depends on per-session edit-focus state and deliberately asks a contextual question. It remains an editorial prompt rather than a static CI gate.
- The generic source helper name `_checks.py` is not carried forward. The Harness utilities use names that state their responsibility.

The utilities are registered in both fast and full standard CI. The workflow-level content gate additionally validates the exact PR diff, PR body and commit range. Existing source files with typographic output were converted to ASCII source while retaining their generated Markdown characters through code-point construction. The current exact-head draft CI passed every enabled fast check. A separate local run of all 27 full adapter checks against the exact-head source snapshot also passed; hosted full checks remain gated while the PR is draft.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| b445793ac75d21c4cc47e82a7d24564b2e8d7bfe | Versatile answer and writing style | Write canonical communication standard | Preserve the exact implementation commit whose initial task label used the shorter canonical wording. |
| d00b885afe93b466720afa98c2caf321689866ec | Versatile answer and writing style | Update standards index | Preserve the standards-index commit under its current explicit task item. |
| be9d75682251ed7fde788559c4dce9873f8707bb | Versatile answer and writing style | Update repository index | Preserve the root-index commit under its current explicit task item. |
| f6245c6ec029e07e544520378286ab77bf787588 | Versatile answer and writing style | Add automation guidance | Preserve the automation-guidance commit under its current explicit task item. |
| e8bf314d5c4faa5b98c9c8c753e123d7dc55f977 | Versatile answer and writing style | Record script investigation | Preserve the source-script investigation commit under its current explicit task item. |
| 053942ac20c34ea0c4cfd02ae14f34ebc1feea19 | Versatile answer and writing style | Record historical task mappings | Preserve the exact task-history reconciliation commit. |
| 3a6db59f3e2b71c4a2680c337a62d5437cec93c6 | Versatile answer and writing style | Apply Markdown em-dash normalization | Normalize punctuation in the standards index while preserving the original commit. |
| 03764a3bb2aa1de38b688d2b09d3ff0e48812a94 | Versatile answer and writing style | Apply Markdown em-dash normalization | Normalize punctuation in the task record while preserving the original commit. |
| 1c19f8819fca504a5cc2ca95511d10e343cbcd95 | Versatile answer and writing style | Apply Markdown em-dash normalization | Normalize punctuation in the root index while preserving the original commit. |
| 8d4e84a18aff3aa331b7b15a533fa6ef9464b315 | Versatile answer and writing style | Apply Markdown em-dash normalization | Normalize punctuation in the utilities index while preserving the original commit. |
| a262242b3c368bb33121b1e5a2425983b5f182fd | Versatile answer and writing style | Integrate context-aware content validation | Capture the expanded CI scope and context-specific content policies before implementation. |
