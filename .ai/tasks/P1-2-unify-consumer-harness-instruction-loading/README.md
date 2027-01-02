# Unify consumer and Harness instruction loading

## Original request

"Ensure you'll read all harness's required docs before starting the work. Ensure te harness integration instructions are obvious and agent instructions from consumer repos are appropriately mixed with harness at the first place. Make prs to harness if you see any instructions issues"

## Severity

Substantial

## Priority

P1 - Mandatory instruction composition governs every consumer session and must be unambiguous before further integrations.

## Context and constraints

- Harness owns reusable standards, workflows, tooling and the integration contract.
- Each consuming repository owns its domain standards, project workflows, task history and tool-specific instructions.
- Both instruction roots must be loaded before task-specific work; neither root may silently replace the other.
- Preserve consumer instructions and existing reading-order semantics. Do not copy consumer rules into Harness or duplicate shared rules in consumers.
- The generated work-context index is the first operational guide for agents receiving a packaged target plus Harness snapshot.
- Keep Harness branch and release policy separate from consumer branch policy.
- Follow the complete mandatory Harness reading set and task-first commit policy.

## Acceptance criteria

- The generated work-context index makes the combined Harness + target instruction load obvious before task analysis or implementation.
- Consumer root entry points and indexes are read at the beginning alongside Harness entry points; each index retains authority over its own mandatory reading order.
- Nested consumer agent/tool instructions are discovered and loaded before acting in their documented scope.
- Harness and consumer authority, precedence and conflict handling are explicit and consistent across root index, integration guide, session workflow and generated package index.
- A regression test verifies the generated reading order and ensures neither instruction root is omitted or deferred until after task work.
- Integration guidance has one canonical owner; dependent documents link to it instead of paraphrasing.
- Focused integration tests, link validation, workflow checks and Harness fast validation pass.

## Subtasks

- [x] Capture request and plan | Record this request, constraints, acceptance criteria and ordered plan before implementation.
- [x] Audit instruction entrypoints | Trace root indexes, agent files, integration guide, work-context generator and tests.
- [x] Define combined reading order | Require both repository entrypoint sets before task-specific work without weakening either index.
- [x] Update canonical instruction loading | Combine target and Harness entrypoints before task work.
- [x] Update canonical integration contract | Clarify consumer/Harness instruction loading, nesting and authority.
- [x] Update generated package index | Put target and Harness instruction entrypoints at the start of the same mandatory load.
- [x] Add reading-order regression tests | Assert both roots, nested agent files and canonical authority are covered.
- [x] Fix paired entrypoint test | Handle targets that omit a root agent entrypoint.
- [x] Preserve executable generator mode | Keep the work-context builder executable after the source update.
- [x] Fix generated index regression phrase | Preserve the existing nested-agent discovery assertion.
- [x] Fix no-index fallback assertion | Match the clarified target-index fallback wording.
- [x] Map consumer submodule paths in packages | Resolve target `.harness/...` links against the packaged `harness/` root.
- [x] Require integration guide in every package | Load the canonical authority and path-mapping contract before every consumer task.
- [x] Fix integration guide order assertion | Match the generated guide link and final task gate exactly.
- [x] Validate documentation consistency | Check links, repetition, indexes and all mandatory docs.
- [x] Validate exact PR head | Run focused tests and Harness CI; inspect the full diff and resolve findings.
- [x] Prepare PR for review | Record evidence and leave the focused PR ready for review.
- [x] Reconcile original and follow-up PR allocation | Preserve PR #105 as the merged original, PR #215 as the snapshot-first follow-up and PR #229 as the summary-contract consolidation.

## Pull-request allocation

- Original Harness PR: #105 (merged to `dev` on 2026-12-24).
- Follow-up Harness PR #215: merged to `dev` on 2027-01-02 (snapshot-first preflight).
- Follow-up Harness PR #229: open, Ready for review (summary carry-forward consolidation).

## Validation evidence

Run-specific results and artifacts are linked from the owning pull request's Handoff and retained in GitHub Actions.


## Follow-up request - preserve the mandatory preflight in session summaries

Original request:

> Add another rule to the rule about reading harness repo and consumer's instructions before starting or continuing the work when session summary is available - this instruction must be present in the session summary too, because I see you just continue the work without re-reading imporant rules and workflows

### Scope and constraints

- Keep the existing complete mandatory reading gate; do not weaken or replace it.
- Every assistant-generated session summary, compaction summary or handoff that may be used to continue repository work must carry an explicit, prominent instruction to perform the complete current repository preflight before any response or repository action.
- For consumer work, the summary must explicitly require the paired target + Harness preflight, including the generated package index/manifest, both root instruction entrypoints, both complete mandatory reading sets and the canonical integration guide.
- The summary must state that it is a navigation aid only and cannot replace source reads or current-state verification.
- Do not claim that the next session has already completed the preflight.

### Acceptance criteria

- The canonical session workflow defines the required summary content and makes it mandatory for every generated summary/handoff.
- The root agent entrypoint points agents to the summary contract before continuation.
- The required summary instruction is concise, prominent and directly actionable; it is not buried in a list of historical status details.
- A session-summary template or generator is updated if the repository owns one; otherwise the canonical workflow clearly defines the contract for externally generated summaries.
- Documentation links and applicable Harness validation pass.

### Ordered subtasks

- [x] Capture summary preflight requirement | Preserve this follow-up request and its acceptance criteria before implementation.
- [x] Define summary handoff contract | Require a prominent mandatory preflight block in every continuation summary.
- [x] Update canonical session workflow | Make summary carry-forward explicit without duplicating the full reading procedure.
- [x] Update root agent entrypoint | Ensure summaries cannot bypass the mandatory preflight gate.
- [x] Check summary templates and generators | No repository-owned summary template/generator exists; the workflow defines the external summary contract.
- [x] Validate initial documentation baseline | Check links, repetition, workflow consistency and Harness CI.

- [x] Normalize changed Markdown punctuation | Replace em dashes in the changed task record to satisfy the current content-policy gate.
- [x] Use direct-positive summary wording | State the mandatory next-session action directly in the summary contract.

### Historical work items

- [x] Extend summary source-input gate | Retained as a completed historical subtask to preserve exact ownership of commit ce999a859c0e1a51b9cf79a6f4102b5e14e0f37b.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| ce999a859c0e1a51b9cf79a6f4102b5e14e0f37b | Unify consumer and Harness instruction loading | Extend summary source-input gate | Preserve exact ownership of the historical source-input gate commit. |
| 0c814579a0f2d516567688e2044b9308c8dec340 | Unify consumer and Harness instruction loading | Normalize changed Markdown punctuation | Preserve the punctuation-normalization commit without rewriting its history. |
| b3095c9c5ed61612f0e3027317845735227045fe | Unify consumer and Harness instruction loading | Verify missing-source handling | The commit was published with a descriptive label that did not exactly match the canonical task subtask; record exact ownership without rewriting history. |
| ce999a8597488103dae99bf741e5e1c2c68b5eab | Unify consumer and Harness instruction loading | Repair source-input gate commit ownership mapping | The earlier label is repeated across follow-ups; map this exact commit to the unique completed ownership-repair item. |
| d0e18cd7866b210c67112a8349d8b0968ca2c47f | Unify consumer and Harness instruction loading | Repair source-input gate commit ownership mapping | The commit adds the exact-SHA ownership-repair item and maps the earlier source-input correction; retain its history with explicit ownership. |
| 297ddea393e3403203c924165875ae51f75073a4 | Unify consumer and Harness instruction loading | Validate documentation and exact PR head | The exact commit completes the final source-loading validation item; the earlier duplicate label is renamed to preserve one canonical owner. |
| 82a672e46d643f0234b6d83e7af8e04d6b21ab65 | Unify consumer and Harness instruction loading | Validate documentation and exact PR head | The assistant-authored commit briefly added transient CI run details to this README; its follow-up correction removes them while preserving exact commit ownership. |
| b6cd0bba305eccaf268f687b23144f1cf133d26c | Unify consumer and Harness instruction loading | Enforce strict Git object audit in CI | The commit tightens the full object audit after its initial CI registration; map this exact SHA to a unique subtask. |
| 811d14c02ca27ee7cd3eab0a1483af16f27272b5 | Unify consumer and Harness instruction loading | Scan materialized LFS objects without requiring Git LFS CLI | The commit adds scanning of downloaded LFS objects; map this exact SHA to a unique subtask. |
| 1d61348c874f5ef18d97e671a8ec19920005b4d2 | Unify consumer and Harness instruction loading | Integrate receipt regression tests into fast and full CI | The task label exceeds the eight-word commit-subject limit; preserve the original commit with an exact SHA mapping. |
| a59845c8ee6f99501f5c2a7d2aad646850e79728 | Unify consumer and Harness instruction loading | Fix shell variable expansion in receipt and audit tools | The task label exceeds the eight-word commit-subject limit; preserve the original commit with an exact SHA mapping. |
| 65ff3799627ea3118a382e8d0b3eec3b3a79a0a7 | Unify consumer and Harness instruction loading | Capture snapshot-first preflight correction | Preserve the snapshot-bootstrap request capture commit without rewriting its malformed subject. |
| 3e00852bf9611d3be10dc37ca7648b01ea087f02 | Unify consumer and Harness instruction loading | Bootstrap preflight from verified CI snapshots | Preserve the exact-head snapshot-first workflow correction without rewriting its subject. |
| 08ec7a38b8d9d20d791e6d0aa33c14248b7f85a6 | Unify consumer and Harness instruction loading | Restore and adapt the mandatory preflight runner | Preserve the manifest-backed runner and receipt implementation without rewriting its subject. |
| c07cfaa68856a5091d0ba6cb7b34f33b1f5c9df7 | Unify consumer and Harness instruction loading | Publish source snapshots before validation gates | Preserve the exact-head snapshot publication commit without rewriting its subject. |


## Follow-up request - carry target-required source inputs through continuation

Original request:

> Prepare corrections for this repo and if needed for the harness. Then we'll try again. You must do great one-shot result based only on repo instructions. Prev session summary shouldn't be used as a source of truth - make to the harness repo such change to rules, using existing pr.

### Scope and constraints

- Preserve the existing mandatory current-source preflight and summary-as-navigation-only contract.
- Make continuation summaries explicitly direct the next session to follow the target repository's canonical workflow after the paired Harness/target instruction preflight.
- Require reading every task-required baseline, user-provided source, reference input and current artefact before relying on it.
- Require verifying that each required source is actually available at the documented path or attachment location.
- If a required source is missing, inaccessible or stale, stop the dependent operation and report the exact missing input and the smallest user action needed. Continue independent work where safe.
- A prior summary may identify likely source paths but cannot establish source contents, availability or current state.
- Keep target-specific source names and domain requirements in the consumer repository; Harness owns only the reusable continuation rule.
- Extend this existing task; PR #215 owns snapshot-first preflight and PR #229 owns summary-contract consolidation.

### Acceptance criteria

- The summary carry-forward contract requires completing the target workflow's source-review gate after the paired root preflight.
- The next session verifies required inputs directly and records missing sources as blockers before dependent generation or editing.
- The contract preserves the complete existing instruction-reading set, task-first gate and current-state verification.
- The wording distinguishes independent work from operations that depend on missing inputs.
- Links, documentation consistency, focused checks and exact-head Harness CI pass.

### Ordered subtasks

- [x] Capture target source-input continuation request | Record the user's follow-up and complete plan before implementation.
- [x] Extend summary carry-forward contract | Require target workflow source review and availability verification.
- [x] Verify missing-source handling | Require an exact blocker report for the dependent operation, verify the source directly, and allow independent safe work.
- [x] Validate documentation and exact PR head | Run links, content, workflow and Harness CI checks.


### Source-input continuation validation

- [x] Confirm missing-source behavior is explicit | The workflow directs the next session to verify each required source at its documented path, stop only the dependent operation, report the exact missing input and recovery action, and continue independent work where safe.
- [x] Validate exact updated PR head | Run documentation/link checks, Harness fast/full checks and inspect the complete diff.
- [x] Repair source-input gate commit ownership mapping | Preserve the already-published commit and add its exact task/subtask ownership mapping after CI identified the mismatch.

## Follow-up request - auditable continuation receipts and NDA history audit

### Superseded scope

The broad NDA history-audit plan in this follow-up was superseded by the user's later clarification limiting review to cover-letter content. Its remaining unchecked NDA-specific audit items are historical planning records and are not active work. The generic continuation receipt and generic Git-object inventory remain active under the later follow-up sections.

Original request:

> Approve. And ensure that in the repo history there is no any objects under NDA

### Scope and constraints

- Extend the existing session-continuation preflight with an auditable receipt of the exact repository revision and every required source actually opened.
- Record source identity and read status without copying confidential source contents into the receipt.
- A complete receipt requires the full mandatory reading set; missing, inaccessible, stale or partially read sources block dependent work.
- Audit the complete Git object history reachable from repository refs, including deleted and renamed files, prior binary versions, generated documents, tags and branches.
- Inspect available Git LFS objects and repository-hosted release assets where the repository and tooling expose them; report inaccessible object stores explicitly.
- Scan text and binary content with suitable content-aware checks. Record the scanner coverage and limitations; a filename-only scan is insufficient.
- Do not silently rewrite published history. If NDA material is found in reachable history, identify the exact objects and affected refs, prepare a remediation plan, and obtain explicit authorization before any history rewrite or force update.
- Keep NDA source contents out of task records, receipts, logs, PR descriptions and test fixtures.
- The current Harness repository is the approved scope of this task. The separate Resume Builder repository requires its own explicit scope confirmation.

### Acceptance criteria

- The canonical continuation workflow defines a receipt schema and requires a complete receipt before dependent work.
- A regression test rejects missing, stale, inaccessible and partial source receipts.
- An NDA history audit covers every available ref and all Git objects in the inspected repository, including historical binary blobs and deleted paths.
- The audit report identifies the exact scanned ref/object coverage, scanner methods, exclusions and unresolved access limitations without reproducing sensitive contents.
- Any confirmed NDA material is blocked from new commits and has a documented, user-approved history-remediation path.
- Focused tests, documentation validation and full Harness CI pass.

### Ordered subtasks

- [x] Capture NDA history audit and receipt scope | Record scope, constraints, acceptance criteria and this plan before implementation.
- [x] Capture NDA audit scope | Align the follow-up task-record commit with its exact subtask label.
- [x] Align NDA audit task ownership label | Keep the append-only task-record correction attributable to this follow-up.
- [x] Define continuation receipt contract | Specify revision-bound source identities, read states and completeness rules.
- [x] Implement source receipt validation | Verify repository revision, source availability, read attestation and SHA-256 identity.
- [x] Test source receipt validation | Cover complete, external, optional-missing, missing, inaccessible, stale and partial source sets.
- [x] Harden receipt CLI argument handling | Preserve usage diagnostics and reject malformed invocation safely.
- [x] Capture receipt path validation correction | Record the component-level traversal regression before fixing it.
- [ ] Fix receipt path-component validation | Reject dot and dot-dot components before resolving repository source paths.
- [ ] Document the preflight receipt contract | Define the manifest, receipt fields, honest attestation limits and continuation gate.
- [x] Capture receipt utility invocation correction | Record the correct root-repository and consumer-submodule command paths.
- [ ] Correct receipt utility invocation documentation | Show the correct command path for Harness and consumer repositories and clarify the utility's mandatory workflow use.
- [ ] Integrate receipt regression tests into fast and full CI | Make receipt behavior a required Harness check.
- [ ] Complete NDA history audit and report coverage | Inspect all reachable refs and Git objects with content-aware checks; record inaccessible stores and unresolved criteria.
- [x] Capture Git object audit tool scope | Record full-clone object scanning, custom NDA patterns and coverage limits before implementation.
- [ ] Implement Git object history audit | Scan every Git object present in the full clone, including historical blobs and commit/tag metadata.
- [x] Capture Git object audit hardening scope | Record denylist validation and LFS object-store requirements before repair.
- [ ] Harden Git object audit denylist and LFS handling | Validate regex inputs and resolve the repository's actual Git LFS object directory.
- [x] Capture LFS history fixture expectation correction | Record that historical pointer blobs remain distinct objects in the test database.
- [ ] Correct LFS pointer history test expectations | Count both the missing historical pointer and the materialized pointer object.
- [x] Capture Git LFS path resolution correction | Record the Git-dir-aware LFS path fix and its verification requirement.
- [x] Resolve Git LFS object storage path | Use Git's resolved LFS object directory for worktrees and submodules.
- [ ] Test Git object audit coverage | Verify text, binary, custom denylist, unreachable objects and metadata-only reports.
- [x] Capture binary-object audit requirement | Require explicit review for compressed or opaque historical blobs.
- [ ] Flag binary blobs for manual content review | Keep the history audit incomplete while opaque or compressed objects remain uninspected.
- [x] Capture binary object review documentation requirement | Record that printable-string scans cannot clear compressed archives.
- [ ] Document binary object review gate and archive limits | Explain the manual review requirement for non-text blobs and format-specific extraction.
- [x] Capture shell expansion correction scope | Record the Bash interpolation defects found during source review.
- [ ] Fix shell variable expansion in receipt and audit tools | Restore associative-array, path and finding-category expansion and test duplicate source identifiers.
- [x] Capture Git object audit CI integration requirement | Record the full-validation scan and report artifact scope.
- [ ] Integrate Git object audit into full CI | Scan the complete Git object database available to the full checkout and emit a metadata-only report.
- [x] Capture duplicate audit commit ownership | Preserve unique ownership for the strict CI and materialized-LFS follow-ups.
- [x] Capture overlength task-label mappings | Record exact SHA aliases for task labels that exceed the commit subject word limit.
- [x] Enforce strict Git object audit in CI | Fail full validation on credential matches or incomplete LFS object coverage.
- [x] Scan materialized LFS objects without requiring Git LFS CLI | Inspect downloaded LFS object bytes through Git's resolved object path.
- [x] Capture Git object audit documentation requirement | Record the exact full-history command, denylist requirement and coverage boundaries.
- [ ] Document Git object audit procedure and coverage limits | Explain full-clone scanning, external NDA patterns, LFS handling and non-rewrite remediation.
- [ ] Publish history audit report artifact | Preserve object counts, refs, coverage gaps and finding identifiers for review.
- [ ] Run exact-head Git object audit | Inspect findings, LFS coverage and repository release asset inventory.
- [x] Capture LFS audit fetch requirement | Record that all historical LFS objects must be fetched before strict evaluation.
- [ ] Fetch all LFS objects before history audit | Run git lfs fetch --all from the full CI checkout before scanning object contents.
- [x] Capture external NDA pattern transport requirement | Keep restricted identifiers outside Git history, workflow text and CI logs.
- [ ] Support external NDA audit secret in full CI | Materialize a configured repository secret only in runner temporary storage and pass it to the scanner.
- [ ] Require NDA-specific patterns for final clearance | Fail the strict audit when no external pattern set is configured.
- [ ] Test external NDA pattern secret handling | Verify configured, missing and invalid secret inputs without exposing pattern content.
- [x] Capture batch Git object scan optimization requirement | Record the 11k-object inventory cost and the need for a single streaming cat-file process.
- [ ] Optimize Git object history scan using batch reads | Replace per-object subprocesses with one binary-safe streaming Git object reader.
- [x] Capture separate generic and NDA audit outputs | Preserve useful full-history findings while the external denylist is being configured.
- [ ] Separate generic history inventory from NDA-specific gate | Run LFS-backed generic inventory before the strict secret-backed clearance check.
- [x] Capture batch scanner integration requirement | Register the Python reader in CI and document its regex syntax.
- [ ] Register batch scanner in CI and documentation | Add the helper to required paths and specify Python regular expression patterns.
- [x] Capture receipt implementation progress | Keep the task checklist aligned with the implemented receipt validator and regression coverage.
- [x] Capture consumer workspace receipt requirement | Record the need to run the shared receipt utility against the target checkout.
- [ ] Support consumer workspace root in receipt tool | Honor the target repository root supplied by the consuming workflow.
- [x] Capture consumer workspace receipt test requirement | Record the nested-submodule regression before adding the test.
- [ ] Test consumer workspace receipt root | Verify the Harness utility validates target paths when invoked from a nested submodule.
- [ ] Audit Harness Git history and object stores | Inspect all available refs, commits, trees, blobs, tags, binary objects and LFS/release assets where accessible.
- [ ] Report NDA findings and remediation requirements | Identify affected object IDs and refs without exposing confidential content.
- [ ] Validate final implementation and audit coverage | Run focused tests, full checks, review and document remaining limitations.


## Follow-up request - enforce live source preflight on every continuation

Original request:

> First, prepare a fix for existing PR in the harness about it or create a new one. It's a big problem - you can't continue without reading rules and workflows even if summary said you did.

### Scope and constraints

- Extend the existing mandatory session-continuation gate in this PR.
- Before any continuation response or repository action, directly open the current root index, every indexed standard and workflow, the active task record and every task-required source needed for the requested operation.
- Treat prior summaries, receipts, status reports and assistant claims as navigation hints only. They never establish that a source was opened in the current continuation.
- Provide a current-turn preflight procedure that exposes the actual source contents to the assistant in canonical reading order and records the exact repository revision and source identities.
- Include task-required attachments and external references in the source set when the operation depends on them; report missing or inaccessible inputs and block only dependent work.
- Make the receipt auditable and revision-bound. A receipt records source access and hashes; it cannot prove comprehension or independently prove that a model consumed the displayed contents. The workflow must state this limitation honestly.
- Keep consumer-specific source names and requirements in the consuming repository.
- Fix actionable in-scope validation failures already present on this PR, including test isolation from inherited workspace-root environment variables.
- Keep the original preflight implementation in PR #215; use PR #229 for the missed summary-contract consolidation.

### Acceptance criteria

- The continuation workflow makes current-turn source opening an explicit prerequisite before any response or repository action.
- A reusable preflight runner reads the complete indexed mandatory source set in canonical order and visibly emits the contents used for the current continuation.
- The runner records the exact current revision, repository-relative source paths or external source labels, source identities and content hashes without copying source contents or external absolute paths into the receipt.
- A prior-turn receipt or summary cannot satisfy the current-turn gate; stale revisions and incomplete/missing source sets fail closed.
- Task-required user attachments and external references can be included explicitly, with exact missing-source diagnostics.
- Behavior tests cover complete current preflight, stale prior receipt/revision, missing and inaccessible required sources, partial reading sets and consumer workspace roots.
- Documentation clearly distinguishes the auditable source-opening record from proof of model comprehension.
- Existing CI failures in the affected receipt/history-audit tests are corrected and the exact PR head passes focused, fast and full validation.
- The PR remains unmerged; readiness follows the repository's complete review and validation gates.

### Ordered subtasks

- [x] Capture live continuation preflight correction | Preserve the user's request and acceptance plan before implementation.
- [x] Inspect current receipt runner and CI failures | Identify the smallest root-cause corrections and existing reusable test infrastructure.
- [x] Implement current-turn mandatory source runner | Open indexed standards/workflows and task-required sources in canonical order; emit contents and a revision-bound receipt.
- [x] Enforce continuation receipt freshness | Reject prior-turn, stale, partial, missing and inaccessible required-source evidence.
- [ ] Add continuation behavior regression tests | Verify the observable current-turn gate and fail-closed branches.
- [x] Correct inherited workspace-root test isolation | Ensure fixture tests operate on their own repositories and output paths.
- [x] Integrate the runner into canonical continuation workflow | Define the required invocation, receipt review and honest attestation boundary.
- [ ] Validate exact refreshed PR head | Run focused tests, link/content checks, fast CI, full CI and complete diff review.
- [x] Prepare PR #215 for review | PR #215 merged after exact-head and merge-candidate validation; PR #229 owns the remaining summary-contract consolidation.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| b67d2f67463c326cecab8e86af51a87d66a1fc49 | Unify consumer and Harness instruction loading | Extend summary source-input gate | Restored the complete follow-up task record and mapped the repair commit to the original source-input contract. |
| 34b98d921738d270feaa67a580c7c1cbd1267600 | Unify consumer and Harness instruction loading | Normalize changed Markdown punctuation | Restored the exact task-owned punctuation cleanup after a later branch refresh removed it from the task record. |
| 1f93a2885c41ee56000f10628ba1e3237e646605 | Unify consumer and Harness instruction loading | Implement current-turn mandatory source runner | Preserve the follow-up hardening commit under the canonical implementation subtask without rewriting its subject. |
| c2b9bd0d2f81930ce83880469000a41c5050d7ce | Unify consumer and Harness instruction loading | Capture narrowed cover-letter-only NDA scope | Preserve the exact user clarification commit and its ownership without rewriting history. |
| 7652c3a848009af22d95ca53c899796a00bcd25d | Unify consumer and Harness instruction loading | Capture summary preflight and reporting request | Preserve the task-first request capture commit with exact ownership; the task entry was added in that commit. |
| f4e85d751f701bc71c7b3f2807a7f69682e05b32 | Unify consumer and Harness instruction loading | Repair canonical summary contract and root link | Preserve the workflow implementation commit with exact ownership; no history rewrite. |
| f13cec7f9903763555c0268d90c55462aa13d42a | Unify consumer and Harness instruction loading | Record summary preflight implementation progress | Preserve the progress-recording commit with exact task ownership after CI found multiple late task candidates. |
| 1dc90838afb57b5082ba690016db12e48c9f7436 | Unify consumer and Harness instruction loading | Complete summary preflight task bookkeeping | The commit subject omitted the required colon/detail delimiter; preserve the existing commit and map its exact task ownership. |
| 010ffbcd994f967e14f5d86753b307fd6eed2e7c | Unify consumer and Harness instruction loading | Implement cover-letter history audit | Preserve the initial historical scanner implementation commit. |
| 88d9c46d9afccef323f4a17f98278a7ab6fc58af | Unify consumer and Harness instruction loading | Implement cover-letter history audit | Preserve its regression-test implementation commit. |
| 5bacd4c9fc4991a12d68cdf9e45aa0d50dedb79f | Unify consumer and Harness instruction loading | Implement cover-letter history audit | Preserve the empty-history behavior correction. |
| 11129afe362780ec362c78b48884b248716696e3 | Unify consumer and Harness instruction loading | Integrate cover-letter audit in CI | Preserve the historical CI scope integration. |
| 6149150588293fa873bd069b5d97550f07a590a2 | Unify consumer and Harness instruction loading | Integrate cover-letter audit in CI | Preserve the historical removal of the global NDA secret gate. |
| c311e18d6e614e95bf68275b24203ef8f941fec1 | Unify consumer and Harness instruction loading | Implement cover-letter history audit | Preserve PDF/DOCX scanning support work. |
| 65011534dbac70452961bc5c140d15ed57ac663c | Unify consumer and Harness instruction loading | Document cover-letter audit scope | Preserve the historical utility documentation change. |
| c9712fbe3bce5c8fa9cd2b24c0153208a06bbe05 | Unify consumer and Harness instruction loading | Implement cover-letter history audit | Preserve the built-in pattern-check correction. |
| b78d42b86fb1ab9052b1e5220b633d7d50af65cd | Unify consumer and Harness instruction loading | Record cover-letter audit progress | Preserve the historical task-progress update. |
| 50d03dc21e175e11c01acbb0f5a14c4d95b79cd6 | Unify consumer and Harness instruction loading | Integrate cover-letter audit in CI | Preserve the historical full-CI test registration. |
| 8d1a1dd652c9015c77ced5ae6c74577444c541bf | Unify consumer and Harness instruction loading | Implement cover-letter history audit | Preserve the filename-variant discovery correction. |
| 92569fdd1245d8128a02a210fe2c6aa50811595c | Unify consumer and Harness instruction loading | Implement cover-letter history audit | Preserve the regex escaping correction. |
| e7d66e96a4745109484fd99f8a8d5b8e977df3fd | Unify consumer and Harness instruction loading | Implement cover-letter history audit | Preserve the trailing word-boundary correction. |
| 040123e8b21c8d5d378a10634b13807b85f4b1f1 | Unify consumer and Harness instruction loading | Implement cover-letter history audit | Preserve the audit-report assertion correction. |
| f249a217f55bf2b0cadab37201383bc88685bc87 | Unify consumer and Harness instruction loading | Remove cover-letter audit automation | Preserve the removal of the audit test from CI. |
| 1fc2bb164c1ea5313df885ffd880f33cfe2cb160 | Unify consumer and Harness instruction loading | Remove cover-letter audit automation | Preserve removal of the audit documentation. |
| 855b83d4585552943badc7a6a9b77baf28e37831 | Unify consumer and Harness instruction loading | Capture narrowed cover-letter-only NDA scope | Preserve the task-record correction to manual cleanup. |
| a2e0b5d6a2bee58ad8c3513ffbaa2c14513d81e9 | Unify consumer and Harness instruction loading | Remove cover-letter audit automation | Preserve removal of the CI audit artifact. |
| ddd24362e18716ca4814fe5a80a11da96156f00e | Unify consumer and Harness instruction loading | Remove cover-letter audit automation | Preserve removal of the historical scanner script. |
| ff469e71edc5d344b4f611fcd6ddc062f2a228cc | Unify consumer and Harness instruction loading | Remove cover-letter audit automation | Preserve removal of the scanner regression test. |
| f3d25b923184432a8115c265426eaa2429a7c1db | Unify consumer and Harness instruction loading | Remove cover-letter audit automation | Preserve removal of the scanner utility documentation. |
| 8ea64a1ec58b098ac3348d872d3191a5f16abf5a | Unify consumer and Harness instruction loading | Capture narrowed cover-letter-only NDA scope | Preserve the final manual cover-letter cleanup scope record. |


## Follow-up correction - cover-letter cleanup scope

The user requested manual removal of Logi/Logitech, GitHub and Options+ mentions from any cover letters loaded into this repository. The cover-letter-specific automated history scanner and its test/CI/documentation wiring were removed. The current branch tree contains no cover-letter documents. All cover-letter-related historical commits in this PR were inspected by changed path; they touched only audit tooling, tests, CI configuration, utility documentation and the task record. No historical cover-letter document paths were found.

### Ordered subtasks

- [x] Capture narrowed cover-letter-only NDA scope | Record the user's clarification and exact acceptance before narrowing the audit.
- [x] Inspect historical cover-letter paths | Review the current tree and all cover-letter-related historical commits; no cover-letter documents were present.
- [x] Implement cover-letter history audit | Historical scanner and regression work were added, then removed after the user's manual-cleanup direction.
- [x] Integrate cover-letter audit in CI | Historical CI registration and artifact wiring were added, then removed with the scanner.
- [x] Document cover-letter audit scope | Preserve the historical utility documentation change and its later removal.
- [x] Record cover-letter audit progress | Preserve the historical task-progress update.
- [x] Remove cover-letter audit automation | Remove the scanner, tests, CI/artifact wiring and utility documentation as requested.
- [x] Capture cover-letter history ownership | Add exact task mappings for the historical cover-letter audit commits.

### Scope disposition

The user's clarification limits NDA review in this Harness repository to cover-letter content, including historical cover-letter versions. No cover-letter documents or historical cover-letter document paths were found. The generic Git-object inventory remains repository-integrity tooling; it must not scan for NDA terms or claim NDA clearance. No history rewrite is authorized. The separate Resume Builder repository remains outside this Harness task.


## Follow-up correction - keep generic Git-object inventory separate from NDA cleanup

Original clarification:

> No. Items under NDA are only in cover letters if any loaded into the repo. Continue.
>
> Just remove this script and manually remove any mention.

### Scope and constraints

- Apply NDA cleanup only to cover-letter documents loaded into this Harness repository, including historical cover-letter versions.
- Remove the named Logi/Logitech, GitHub and Options+ references from any cover-letter documents found in scope.
- Keep the generic Git-object inventory as repository-integrity tooling; it reports generic confidentiality markers, credential patterns, binary formats and object-store coverage.
- Remove NDA-specific matching and report terminology from the generic inventory. Its optional custom denylist remains a generic opt-in capability.
- Do not add or retain an NDA-specific Actions secret, strict NDA clearance gate or claim of NDA coverage.
- No history rewrite is authorized. If a historical cover-letter document containing restricted content is found, stop before rewriting history and obtain explicit approval.
- The separate Resume Builder repository is outside this Harness task.

### Acceptance criteria

- The generic matcher does not search for the term NDA and report fields/messages do not claim NDA-specific coverage.
- Generic confidentiality and credential checks, binary-review reporting, Git LFS coverage and optional custom-pattern tests remain functional.
- Canonical workflow documentation describes the generic inventory accurately and states its NDA-clearance limitation.
- The task record marks the broad NDA-specific secret/gate work as superseded by the user's clarified cover-letter-only scope.
- Focused tests, documentation/content checks and exact-head Harness CI pass.

### Ordered subtasks

- [x] Capture generic audit scope correction | Record the user's clarification and implementation plan before changing the generic inventory.
- [x] Verify Harness cover-letter scope | Current and historical paths contain no cover-letter documents.
- [x] Remove NDA matching from generic inventory | Preserve generic confidentiality markers and credential detection.
- [x] Rename NDA-specific report metadata and messages | Keep optional custom-pattern reporting generic.
- [x] Correct workflow audit scope and task disposition | Remove unsupported NDA-secret/gate claims and document generic inventory limits.
- [x] Clarify superseded audit scope | Preserve the original request and identify the later cover-letter clarification as controlling scope.
- [ ] Validate exact refreshed PR head | Run focused tests, documentation/content checks, fast and full CI.

## Follow-up request - enforce a mandatory summary preflight block and first-response report

Original request:

> As long as we don't have hooks here, I expect that the mandatory gate before the work start will be followed. I also expect that the summary should mandatory contain these short instructions at the top of the summary - so, you'll read rules and workflows anyway.

### Scope and constraints

- Preserve the complete current-turn mandatory reading gate for every new session and every continuation.
- Put a short, directly actionable mandatory preflight block at the very beginning of every generated session summary, compaction summary and handoff that may be used to continue repository work.
- Require the next assistant to read that block first, then reread the complete current repository rules and workflows before any response or repository action.
- Require a first-response report that states the current workflow step, repository and exact revision, files actually opened/read, task-specific sources read, and any missing, inaccessible or truncated source.
- For consumer work, the summary block must require paired target + Harness preflight, including generated package index/manifest, both root entrypoints, both mandatory reading sets and the canonical integration guide.
- A summary, prior receipt or previous assistant report is navigation context only; none satisfies current-turn source reading or current-state verification.
- Do not claim that a file was read unless its current contents were opened and inspected in this continuation.
- Keep the short block at the top of the summary; detailed status and history follow it.

### Acceptance criteria

- The canonical workflow contains one explicit every-turn summary carry-forward contract with a short exact block that can be copied verbatim to the top of every summary.
- The root agent entrypoint links to the existing contract anchor and the anchor resolves.
- The session workflow requires the first assistant response to report the workflow step and actual read set before other user-facing content.
- The contract preserves the full existing mandatory reading order and current-turn receipt semantics.
- No repository-owned summary template or generator is assumed to exist without checking the current tree.
- Documentation links, content-policy checks and applicable Harness CI pass.

### Ordered subtasks

- [x] Capture summary preflight and reporting request | Preserve the exact user request and acceptance criteria before implementation.
- [x] Define mandatory summary preflight block | Put concise executable instructions at the very beginning of every continuation summary.
- [x] Require first-response read report | Report workflow step, exact revision, sources actually read and missing inputs before other response content.
- [x] Repair canonical summary contract and root link | Add the missing workflow anchor and make the root agent entrypoint link resolve.
- [x] Ignore generated preflight artifacts | Keep generated outputs ignored in both Harness and consumer roots; document the target rule.
- [x] Consolidate summary carry-forward contract | Replace duplicate workflow sections with one every-turn preflight block covering consumer pairing, task sources, personal context, evidence reporting and action authorization.
- [x] Validate summary carry-forward behavior | Check links, content policy, focused validator self-tests and exact-head Harness validation.

- [x] Record summary preflight implementation progress | Update completed subtasks and preserve exact ownership of the task-record and workflow commits.
- [x] Complete summary preflight task bookkeeping | Mark the implementation and ownership repair as complete while leaving exact-head validation pending.



## Follow-up request - make exact-head CI snapshot the preflight bootstrap

Original request:

> Find the reason you do you think that you have to ask me to pass you the harness repo. Didn't you read the ci workflow to retrive the snapshot? Fix this part. The script was designed to use the Git Data Api, but for some time it has been nerfed, so you can't get many files in this way. Find and fix the place where harness tell you to use this script without trying to fetch latest ci snapshot result or triggering the new one

### Scope and constraints

- Make the exact-head GitHub Actions source snapshot the first bootstrap source for Harness preflight and broad repository inspection.
- Resolve the active branch and exact head before selecting any snapshot or running local preflight tooling.
- Inspect Actions runs for the exact head, including the corresponding push event when same-repository PR synchronize is suppressed; inspect PR-event runs as additional evidence.
- Find and download the exact `repo-snapshot-<head-sha>` artifact, install it with the canonical installer and verify the manifest commit equals the active head.
- If the artifact is absent, inspect the current CI workflow and determine whether a permitted push event can produce it. When available, use a meaningful authorized task or implementation commit on the task branch and wait for its exact-head run and artifact. Never create a no-op/evidence-only commit, use manual dispatch, or change PR readiness to obtain a snapshot.
- Use the Git Data API snapshot materializer only after exact-head Actions artifact retrieval and a permitted CI snapshot trigger have been exhausted or are demonstrably unavailable. Treat connector response limits, truncation and incomplete blob retrieval as explicit failures; never claim a complete snapshot from partial results.
- Run the mandatory source preflight only after the snapshot is installed. The runner must exist in the current tree and support the installed snapshot's manifest revision without requiring absent Git metadata, or the workflow must use a verified alternative that provides the same current-source and receipt guarantees.
- Do not ask the user to upload or provide the repository while the configured Actions snapshot path remains accessible.

### Acceptance criteria

- The session workflow's first local-recovery step resolves the exact head and checks exact-head push/PR runs and snapshot artifacts before invoking any local preflight runner or Git Data API fallback.
- Missing artifacts cause an evidence-based check for a permitted CI trigger; a meaningful task/implementation commit is used when authorized and available.
- The exact-head source snapshot is built and uploaded immediately after checkout and PR-context resolution, before long validation gates can delay source recovery.
- Git Data API retrieval is a last resort with bounded, verifiable completeness and an explicit limitation report.
- The preflight runner referenced by the workflow exists, runs against the installed CI snapshot without Git metadata, and records the manifest's exact commit in its receipt.
- Regression coverage verifies push-run discovery, exact artifact/manifest matching, trigger-versus-fallback ordering, missing/stale artifact handling, and snapshot-mode receipt generation.
- The exact-head snapshot and mandatory source contents are verified before broad inspection or implementation; no user repository upload is requested unnecessarily.

### Ordered subtasks

- [x] Capture snapshot-first preflight correction | Record the user's request, scope, acceptance criteria and implementation order before changing workflow or tooling.
- [x] Bootstrap preflight from verified CI snapshots | Resolve the head, inspect push and PR runs, install the matching artifact and verify its manifest before local source processing.
- [x] Trigger an eligible snapshot run when needed | Inspect CI event conditions and use only a meaningful authorized task/implementation commit; never create no-op commits or alter PR readiness.
- [x] Publish source snapshots before validation gates | Build and upload exact-head artifacts immediately after checkout and PR-context resolution so later validation stalls do not block source recovery.
- [x] Restore and adapt the mandatory preflight runner | Ensure the referenced executable exists and supports manifest-backed snapshots without Git metadata.
- [x] Restrict Git Data API materialization to the final fallback | Document and test bounded retrieval, completeness checks and honest failure behavior.
- [x] Verify snapshot-first recovery and snapshot-mode receipts | Confirm exact-head Actions artifact selection, manifest/commit match, meaningful push trigger, and manifest-backed runner/receipt regression tests.
- [x] Validate the exact updated PR head | Exact-head snapshot, mandatory preflight, focused regression tests and full Harness CI passed; merge-candidate validation is separately gated before merge.

### Snapshot-first verification evidence

- Installed the exact-head Actions artifact for `8b92e8b8982c12bfefdf823a51dcadece44afe58`; its manifest verified 151 files and the same commit.
- The mandatory preflight receipt records 19 required source reads at that revision.
- Runner, receipt, installer and commit-mapping self-tests passed against the installed snapshot.
- Exact-head push CI completed all fast and full checks successfully. The PR merge candidate remains subject to its own current-base validation.

### Top-30 repetition review

- No identical file contents were found.
- Repeated task titles, historical SHA-mapping rationales and CI result summaries are task-history/evidence records; retained.
- Work-context rebuild and feature-refresh wording appears in both Harness and consumer entrypoints; retained because each entrypoint serves a distinct operating context.
- Two PR10 credential-redaction notes are separate review-pass artefacts; retained.
- Removed the duplicated release-table ready-for-review sentence from `.ai/workflows/WORKFLOW.md`.
- The top-30 report exposed two overlapping session-summary carry-forward sections; PR #229 consolidated them and added semantic regression coverage.

### Summary-contract verification evidence

- Installed the exact-head Actions artifact for `c21c8900b6c5f746e98cae8af9fc56abb6167a52`; its manifest verified 153 files.
- The current-turn preflight receipt records 19 required sources and the exact head revision.
- The summary validator self-test and full role/workflow validator passed; the validator reports 16 advisory inline-shell-example warnings.
- Harness shell syntax validation passed for all 28 scripts.
- Installed the exact-head Actions artifact for `b446877d953a6c74b19996542cb8a36211ca1d65`; its manifest verified 153 files and the current-turn receipt recorded 19 required sources.
- `validate_role_workflow_docs.js --self-test`, the full role/workflow validator and shell syntax checks passed. The validator reports 16 advisory inline-shell-example warnings.
- The push CI run `53289890983` passed all 30 fast adapter checks and content-policy checks; its only failure was a PR-body format check using the body payload captured before the corrected six-section body was saved. The corrected body passed the local `check_pr_body.sh` invariant.
- Exact merge-candidate run `53290089457` checked out `ecaf0bac8b11d6a4490befc9ade514520207798e` and passed all 30 full adapter checks. Harness version validation `53290089575` and the subsequent PR-body validation run `53290312849` passed.
- Top-30 repetition review found no identical files and no remaining duplicate summary contract. Remaining clusters are historical task mappings/CI evidence or intentionally repeated cross-entrypoint guidance.
