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
- Preserve the existing evidence, documentation-quality and content-ownership standards.
- Keep one canonical owner for the new guidance and update mandatory navigation.
- Prefer direct positive statements. Avoid contrastive "X, not Y" phrasing when a direct statement communicates the intended behavior.

## Acceptance criteria

- A canonical shared standard defines versatile rules for answers and authored content.
- Guidance covers clarity, directness, structure, audience fit, factual precision, uncertainty, duplication, reading order, terminology, comments and honest reporting.
- Rules adapt to the user's requested format and the task's needs.
- Model-specific tools, role mechanics and inflexible stylistic bans are excluded.
- The standards index and root repository index identify the new standard in the mandatory reading set.
- Related existing standards remain authoritative for evidence, documentation maintenance and repository reporting.
- Links, navigation, repetition and applicable repository checks pass.
- The PR records the extraction source and a concise rationale for adaptations.

## Subtasks

- [x] Capture request and plan | Record source, scope, constraints, acceptance criteria and ordered implementation plan.
- [x] Extract reusable principles | Compare the source style rules with current Harness standards.
- [x] Write canonical communication standard | Define model-independent guidance with context-sensitive formatting.
- [x] Update standards index | Add the communication standard to mandatory shared reading.
- [x] Update repository index | Identify the communication standard as a canonical owner.
- [x] Validate consistency and links | Inspect ownership, wording, navigation and local references; await hosted CI checks.
- [x] Prepare review PR | Record implementation and validation evidence in the PR.

## Pull-request allocation

- Harness PR: #217
