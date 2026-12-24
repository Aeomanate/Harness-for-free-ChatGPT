# Do not add unrequested compatibility support

## Original request

"Resume-fit shouldn't be used. We use tailoring now. Ensure that harness directly instructs you to ask user aboul any old behaviour and code: you mustn't silently increase codebase and automatically choose supporting old stuff. Ask user before introducing any additional supporting stuff. Don't include this old support and any old code by default after any change. Don't bring obsoleteness into any repo. Create appropriate pr for harness"

## Severity

Substantial

## Priority

P1 — Shared default behavior affects every consumer change and can silently expand implementation scope and maintenance cost.

## Context and constraints

- Harness owns reusable repository-wide behavior policy; consumer-specific branch names, code and domain decisions remain in the consuming repository.
- Implement only the current requested contract by default.
- Do not silently preserve, extend or introduce support for prior behavior, compatibility paths, aliases, fallbacks, adapters, migrations or parallel implementations.
- Whenever existing behavior or code outside the current request raises a keep, extend, replace or remove decision, ask the user before deciding. Do not use a materiality threshold to skip the question.
- Do not remove unrelated existing code or make a destructive migration decision without user direction.
- Keep one current implementation and avoid adding historical labels, duplicate paths or compatibility machinery to active repository content.
- Keep the change focused on the canonical shared standard; do not expand into consumer code or unrelated cleanup.

## Acceptance criteria

- The Harness explicitly requires asking the user before adding support for old behavior or code not requested by the current task.
- The default is the current requested behavior and implementation only; compatibility support is not assumed.
- The rule requires asking about any out-of-scope existing behavior/code before deciding whether to retain, extend, replace or remove it; it separately forbids deleting unrelated code without direction.
- The rule prohibits silent scope growth through aliases, fallbacks, shims, adapters, migrations or parallel paths.
- The canonical standard is updated without duplicating policy in workflows or consumer repositories.
- Focused policy assertions, documentation/link checks and Harness fast validation pass.

## Subtasks

- [x] Capture request and plan | Record the exact request, boundaries, acceptance criteria and ordered plan before implementation.
- [x] Inspect policy ownership | Confirm the canonical shared standard and check existing compatibility rules.
- [x] Define explicit decision gate | Require user approval before retaining or adding unrequested old-behavior support.
- [x] Ask before any old-code decision | Require explicit user direction whenever existing behavior/code outside the request needs a keep, extend, replace or remove decision.
- [x] Set current-only default | Prohibit silent compatibility paths and unnecessary parallel implementations.
- [x] Validate policy consistency | Check wording, links, duplication and consumer ownership boundaries.
- [x] Validate Harness change | Run focused assertions and applicable fast checks on the exact PR head.
- [x] Prepare Harness PR | Provide concise problem, impact, implementation and validation evidence.

## Pull-request allocation

- Harness PR: #106 (ready for review)

## Validation evidence

- Initial exact-head CI [run 51609459204](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51609459204) and Harness version validation [run 51609459128](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51609459128) passed.
- Latest exact-head full CI [run 51609672469](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51609672469), PR event checks [run 51609691008](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51609691008), and Harness version validation [run 51609672536](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51609672536) passed. PR #106 remains ready for review and unmerged.
