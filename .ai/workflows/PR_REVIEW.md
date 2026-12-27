# Pull request review workflow

This workflow is portable across Harness and consuming repositories. It defines review procedure; the independently loadable [PR reviewer role](../roles/PR_REVIEWER.md) defines the reviewer's responsibilities and boundaries.

## Entry and scope

1. Read the repository's mandatory instructions, standards and workflows in their canonical order. In a consumer, read both the target and Harness sets as required by the target index.
2. Load the PR reviewer role. Load additional specialist roles only when the task needs them.
3. Resolve the PR, intended base, exact head and complete change range from repository state. Record the PR number, base/head refs and a stable link that identifies the exact reviewed revision. Do not paste raw commit identifiers into narrative review text.
4. Read the original user request, owning task record and complete subtask plan, PR description, prior review reports and relevant canonical design/contract owners.
5. Verify that every non-merge authored commit resolves to one exact original task title and subtask label. Accept an exact match in the commit's own task tree; if the task item was added later, accept one unique exact match in current PR-head task history and report it as a late append-only repair. If the commit subject omitted task metadata, first accept one uniquely appended task/subtask pair in current PR-head history and report the repair as a warning; require an exact full-SHA row in the owning task's `Historical commit mappings` table only when multiple late entries could own the commit. Reject ambiguous matches, duplicate ownership and undocumented exceptions. Never rewrite history for routine task bookkeeping. Git-generated merge commits inherit ownership from the source PR and are not authored implementation commits.
6. Inventory every changed path. Identify relevant callers, consumers, tests, workflows and documentation that may be affected.

Do not proceed as a complete review when the base/head, change range or mandatory reading set is unknown.


## PR uniqueness and consolidation

Review one root problem per owning PR. Before recommending Ready, compare the PR against every open PR targeting \`dev\`, every active task branch with commits not reachable from \`dev\`, and every PR merged into \`dev\` since the latest \`main\` → \`dev\` synchronization.

Compare the original user request, root problem, requested outcome, expected behavior, acceptance criteria and actual diff. Do not infer duplication from similar titles or shared files alone; do not miss duplication because wording differs.

Classify each related item:

- **Duplicate outcome:** same root problem and same intended behavior. Consolidate into one broad, coherent PR. Move useful changes into the broader related PR and close the duplicate only after preserving its work.
- **Independent outcome:** each PR can be merged without the other and delivers a distinct requested behavior or contract. Keep separate and record the concrete distinction.
- **Already merged:** verify the actual merged behavior first. Do not create another PR to repeat the same fix; create one corrective PR only if a distinct missing behavior or regression is demonstrated.

After every merge to \`dev\`, re-scan all remaining open dev PRs and unmerged task branches against the newly merged outcome and one another. If repeated work is found, consolidate before continuing or marking the remaining PRs ready. Prefer moving work into the most general related PR over continuing in a narrower “current new PR”.

Every PR Handoff must include a \`### Overlap review\` subsection with:

- \`Reviewed:\` open dev PRs, unmerged task branches and merged dev PRs in the current release window.
- \`Related work:\` the relevant PRs/branches, or an explicit statement that none were found.
- \`Outcome:\` unique outcome, consolidation target, or the reason related work is independently mergeable.

The report is evidence for human/agent review, not proof by itself. CI enforces the report structure; the reviewer must verify the comparison semantically and must not treat a text-presence check as proof of uniqueness.

## Pass 1 — architecture inventory

For every changed file, report its responsibility, canonical owner, reason for placement, dependency direction and suitability for extension/reuse in unrelated repositories.

Classify placement as correctly placed and scoped, misplaced but reusable, or harmful to extension or reuse. Identify missing ownership, duplicated authority, unnecessary dependencies and consumer-specific assumptions. This pass does not establish implementation correctness, runtime behavior, security or test coverage.

## Pass 2 and later — implementation review

Inspect every changed file and relevant surrounding code for contract/behavior, validation, error handling, partial failure, retries, cleanup, recovery, state, persistence, ordering, concurrency, idempotency, security boundaries, credentials, permissions, untrusted input, evidence integrity, portability, dependency direction, configuration, extension points, consumer overrides, tests, workflow triggers, artifacts, hosted results and documentation consistency.

For reusable changes, inspect at least one real consumer or a clearly scoped consumer fixture. State the difference between fixture results and real-consumer runtime evidence.

## Evidence and findings

Use [Evidence standards](../standards/evidence-standards.md). Keep observed facts, source claims, inferences, test results and unknowns separate. Report confirmed defects with severity, location, reproduction/evidence, impact, required correction and validation. Record risks and suggestions separately. Do not promote a possible issue to a confirmed defect without evidence.

Verify automated claims against their real trigger and run. Distinguish static checks, local tests, Harness self-tests, consumer CI and runtime acceptance. A skipped check is not a pass.

## Correction and re-review

The reviewer role is read-only, but the PR implementation workflow must not stop at producing a finding.

1. Route each confirmed finding to the implementation owner with evidence, impact, smallest proposed correction and acceptance condition.
2. When the current agent owns implementation, apply every in-scope correction it can safely make. Do not wait for a separate request to fix an obvious, authorized defect. Keep unrelated improvements out of the PR.
3. If a finding requires user intent, repository-owner permissions, another repository's change, unavailable infrastructure or a scope decision, stop only that blocked item. Explain the evidence, decision needed, recommended solution and consequence of viable alternatives; continue independent in-scope work.
4. After each correction, resolve the exact new PR head, rerun the narrowest relevant checks, inspect the complete updated diff for regressions and look for new findings.
5. Compare each finding with the exact revision on which it was raised. Classify it as resolved, unchanged, regressed, dismissed with evidence, or blocked.
6. Repeat review, correction and validation until no actionable in-scope defect remains and all required evidence is present. Minor defects are not silently waived; fix them or record an explicit, evidence-based disposition. Suggestions may remain separate from defects.
7. Tell the user what issues were found, why they mattered, the correction chosen, alternatives rejected where relevant, and the checks proving the result. Make the decision path auditable.

Do not mark a PR ready merely because a review pass or CI run completed. A PR is ready for the user's review only when its requested scope is complete, no actionable in-scope defect remains, and every required validation has passed or is explicitly identified as an external/user-owned gate. The user retains review, approval and merge decisions.

## Dirty fixes and solution selection

A dirty fix is a workaround that suppresses a symptom or bypasses a failing path without correcting the underlying contract or cause, or that adds hidden coupling, brittle assumptions, duplicated state, broad exception handling, silent fallback, manual cleanup or security/maintenance debt.

Do not silently choose a dirty fix because it is faster. Surface it to the user before treating it as the selected long-term solution, and compare it with credible alternatives, including a more advanced or reliable design where one exists. A temporary workaround may be used only when it is safe, scoped, reversible and clearly labelled with an owner, removal condition and follow-up.

For every material design choice involving a dirty fix, provide a comparison table:

| Approach | Reliability and failure modes | Complexity and maintenance | Compatibility/migration | Cost and delivery risk | Decision |
|---|---|---|---|---|---|
| Minimal workaround | What it fixes and what it leaves exposed | Ongoing debt and operational burden | Constraints or coupling | Time/effort and risk | Why accepted or rejected |
| Proper/root-cause correction | What it guarantees and residual risks | Implementation and long-term burden | Compatibility impact | Time/effort and risk | Why accepted or rejected |
| Advanced/stronger alternative | Additional guarantees and trade-offs | Additional machinery and ownership | Integration/migration needs | Time/effort and risk | Why accepted or rejected |

Tailor the rows to real alternatives; do not invent a sophisticated option just to fill the table. Compare against the best credible reliable approach, not only the easiest alternative. State assumptions and evidence, explain why the chosen option is proportionate, and identify what reliability or maintainability is sacrificed. If the advanced option is materially safer and feasible, do not reject it solely because the workaround is quicker; ask the user when the trade-off changes scope, cost, architecture or operational ownership. If the workaround is necessary as an interim mitigation, document its limitations and explicit replacement/removal trigger.

## Final review conclusion

Report exact PR head/base, CI run/mode, checks executed/skipped, remaining findings, unresolved risks and consumer-validation status. Confirm request capture, task-plan completeness and exact commit-to-subtask traceability before recommending Ready.

Recommend **Ready** when required behavior and validation are supported with no actionable defect; **Ready with documented minor disposition** when each minor finding has an evidence-based disposition; otherwise **Not ready**. The recommendation does not approve or merge the PR. Follow the pre-merge validation gate; do not require redundant post-merge CI.
