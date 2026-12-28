# Repository standards

## Language

- English is the default language for human-authored repository content, commit messages and pull-request text.
- Translate or summarize non-English source material before recording it. Preserve source links and technical identifiers when needed; do not retain long non-English quotations.
- Automated script checks can detect some non-Latin writing systems but cannot prove that Latin-script prose is English. Human review remains necessary.

## Documentation quality

- Keep one canonical explanation for each fact, decision, constraint and procedure. Link to the owner instead of paraphrasing it elsewhere.
- Keep identifiers only when they support exact identification, lookup or tooling.
- Remove columns and prose that repeat derivable values or boilerplate. Preserve distinct decision dimensions, evidence and uncertainty.
- Prefer concise headers and fragments over sentence-length table cells. Define repeated caveats once.
- Keep source claims, observed behavior, compatibility conclusions, implementation state and test results distinct.
- Use explicit unknown/not-applicable values rather than guessing.
- Include dates and versions only when they materially support a decision or traceability; identify what a date/version refers to.

## Repository scope and authorization

- A work request authorizes work only in the repository explicitly identified as the current task's owner. It does not authorize access to any other repository.
- Without a direct user command explicitly identifying another repository and authorizing the intended operation, do not inspect, search, read, snapshot, validate, test, create or change branches, open or modify PRs/issues, trigger or inspect CI, manage releases, or perform cleanup in that repository. Read-only access is also out of scope.
- Do not infer authorization from dependency relationships, linked PRs, task references, prior sessions or summaries, repository ownership, an open backlog item, or a general instruction to continue.
- If progress appears to require another repository, stop that cross-repository step, continue independent work in the authorized repository, and state the exact repository and action requiring authorization.
- Authorization is limited to the repository and operations directly named by the user. Permission to inspect does not imply permission to mutate; permission for one operation does not imply permission for another. Reconfirm when the scope is ambiguous.

## Test design

- Tests must verify observable behavior, decision branches, boundary conditions and meaningful combinations of inputs or state.
- Do not write tests whose only purpose is to assert that a particular literal string, formula, identifier, constant or snippet appears in a specific source or documentation file. Such presence checks do not establish correctness or behavior.
- Formula and specification completeness are reviewed by the responsible agent/tester; do not replace that review with brittle source-text assertions.
- Preserve repository-wide text-analysis tests when they evaluate text behavior across the repository, such as detecting or removing clichés and AI-style wording. These tests are valid because they assess a repository-wide text-quality behavior, not the presence of a predetermined literal in one file.
- Exact strings may still be asserted when they are the observable output or contract being tested, rather than a proxy for source-file content.

## Product maturity

- Implement the current user-requested behavior and maintain one current implementation and one documented path.
- Do not preserve or introduce support for prior behavior, interfaces, data formats, configuration, platforms, workflows, aliases, fallbacks, adapters, shims, migrations or parallel paths unless the current request explicitly requires it.
- Whenever a requested change encounters existing behavior or code outside the current request and the task does not explicitly specify whether it should remain, be extended, replaced or removed, ask the user before deciding. Do not silently carry it forward, add support around it or expand the codebase. Ask before adding any additional supporting code, even when it appears small or low-risk.
- If the user has not approved additional support, do not add it. Keep the implementation limited to the current requested contract and the code needed for it.
- Reuse existing code only when it serves the current requested contract; do not copy it forward merely because it already exists. Do not remove unrelated existing code or perform a destructive migration without explicit user direction.
- Do not add duplicate historical paths, lifecycle labels or archival copies to active repository content. Preserve historical rationale in Git history, not parallel implementations or active documentation.
- Reconsider compatibility overhead only when the user explicitly requests it or real users demonstrably depend on it.

## Reports

- Keep user-facing progress and validation reports short. Prefer compact tables, status markers and progress bars over long narrative paragraphs.
- Report only outcome, evidence, blockers and next action. Link to detailed logs or archives instead of reproducing them.
- Do not repeat the same result in prose after showing it in a table.

## Blocker handling

- Before reporting a blocker, inspect the available repository state and tools and attempt straightforward, low-risk fixes within the user's authorization.
- Resolve routine branch drift, stale references, missing generated files and validation setup issues when they can be corrected safely; do not transfer avoidable work to the user.
- Do not call a task blocked merely because the first approach failed. Try the supported alternative and verify the result.
- Report a blocker only when resolution requires an external decision, unavailable permission, inaccessible resource or a material risk beyond the authorized scope. State the exact dependency and the smallest action needed.
