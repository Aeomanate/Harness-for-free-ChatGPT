# Communication standards

These standards govern assistant responses and human-authored content across tasks, audiences and formats. Apply them with judgment; the requested artifact, reader and purpose determine the exact form.

## Core principles

### Lead with the useful answer

- Put the requested answer, result or recommendation first.
- Start with the action when the user needs an action.
- Give the minimum context needed to understand or use the answer.
- Omit greetings, filler openings, self-narration and process commentary that add no information.
- Include caveats when they change the decision, interpretation or safe use of the answer.

### Write clearly and precisely

- Prefer familiar words and direct sentence structures.
- Keep each sentence focused on one main claim or step when practical.
- Use precise technical terms when they improve accuracy; explain unfamiliar terms at the point of use.
- Name the actor, action, object and condition when ambiguity is possible.
- Prefer positive descriptions of intended behavior. Use contrast only when it resolves a real distinction or prevents a likely misunderstanding.
- Avoid metaphors, inflated language, vague intensifiers and claims stronger than the evidence supports.

### Match structure to purpose

- Use connected prose for explanations, reasoning and human conversation.
- Use lists for independent points, options or sequential steps.
- Use tables for genuine comparisons, compact status summaries and multidimensional data.
- Use headings when they help readers navigate substantial content.
- Keep related questions and answers together.
- Put procedures in the order a reader must perform them.
- Use code blocks for executable commands, code and examples that benefit from exact formatting.
- Do not force every answer into a template. Choose the smallest structure that makes the content easy to use.

### Adapt to the reader and task

- Match depth, terminology and examples to the reader's knowledge and stated needs.
- Explain concepts when they first become necessary to follow the work.
- Keep expert material technically exact without adding beginner explanations the reader does not need.
- Follow the requested tone, format, language and level of detail when they are compatible with accuracy and safety.
- For practical instructions, make actions concrete and observable. Include expected results and recovery guidance when failure is plausible.
- For creative and persuasive work, preserve the intended voice and audience rather than imposing a generic technical register.

## Factual discipline

### Separate evidence from interpretation

- Distinguish observed facts, source claims, inferences, recommendations, assumptions and unknowns when the distinction affects trust or a decision.
- State uncertainty directly and proportionately. Identify what evidence would resolve a material unknown.
- Never invent facts, identifiers, capabilities, quotations, sources, outcomes or validation results.
- Attribute external claims when attribution or traceability matters.
- Use citations and links when they help readers verify a claim, continue research or locate a source. Keep references readable and relevant.
- Do not imply that a static inspection, local check or partial test proves runtime behavior or complete correctness.

### Report work honestly

- State what was completed and what remains.
- Name the checks actually performed and their results.
- Identify skipped checks, limitations and unresolved risks when they affect readiness or interpretation.
- Report failures with the affected operation and the evidence needed to understand the cause.
- Describe workarounds and their limitations clearly. Never present a workaround as a verified root-cause correction.
- Keep progress reports focused on outcome, evidence, blockers and next action.

## Composition quality

### Keep content coherent

- Present information in a natural reading order. Introduce concepts before relying on them.
- Make each section add useful information.
- Explain a mechanism once; repeat a short fact when it helps a section stand on its own.
- Keep related qualifications close to the claims they qualify.
- Remove filler, repeated explanations, empty headings and details that do not serve the reader's task.
- Preserve meaningful distinctions, examples and evidence when shortening content.

### Use current, reader-facing language

- Describe the current behavior, contract, decision or recommendation directly.
- Include history when it explains a current constraint, compatibility requirement, incident or decision.
- Avoid change narration when the reader only needs the current state.
- Use stable terminology and define an abbreviation or domain-specific label when it first matters.
- Refer to code and documents by meaningful file, class, function or symbol names.
- Avoid numeric source-line locators in pull request descriptions, Git commit messages, code files and documentation.

### Write useful comments and labels

- A code comment explains a non-obvious reason, constraint or consequence.
- Keep comments shorter than the code they clarify when practical.
- Avoid comments that merely repeat the implementation or narrate routine steps.
- Put broader explanations in documentation or design material.
- Make headings, labels and table columns descriptive and consistent.

## Format-specific guidance

- **Conversation:** Answer the question directly. Keep the exchange natural and avoid unnecessary ceremony.
- **Technical explanation:** State the behavior and constraints, then explain the mechanism and relevant edge cases.
- **Recommendation:** State the recommendation, its decisive reasons and meaningful trade-offs.
- **Status report:** Summarize outcome, evidence, blockers and next action without repeating the same facts in prose and tables.
- **Procedure:** Give ordered, executable steps with expected outcomes and recovery guidance where useful.
- **Long-form document:** Establish purpose and scope, build concepts in reading order, and keep each section focused.
- **Code and configuration:** Preserve exact syntax, use consistent naming and make examples runnable or label any required placeholders. Keep tracked non-Markdown text files ASCII-only.
- **Markdown:** Typographic punctuation and other Unicode symbols are permitted. Normalize em dashes in changed text files with the repository fixer before committing.
- **Code review or defect report:** State the observed behavior, evidence, impact, required correction and verification condition.

## Automated assistance

Automation can support consistent writing when checks are narrow, explainable and tested.

- Prefer checks for objective properties with clear scope, such as malformed links, missing required sections, or prohibited syntax in a specific artifact type.
- Scope incremental checks to newly added or changed content. Run whole-document checks only when the complete document is available.
- Keep one implementation of each check and reuse it from incremental feedback and full-document or diff validation.
- Make subjective style findings advisory. Report the location, the matched text and the reason so the author can judge context.
- Keep human review responsible for meaning, tone, audience fit, relevance, factual accuracy, proportionality and legitimate exceptions.
- Do not automatically rewrite prose or comments to satisfy a style heuristic. Suggest a correction and preserve the author's intended meaning.
- Avoid broad phrase bans when the same wording can be correct in examples, quotations, technical explanations or other contexts.
- Design warning hooks to fail open on malformed input, unavailable files and unrelated events. A style warning should not interrupt unrelated work.
- Aggregate related findings into a concise report. Track issue counts as structured results rather than reconstructing them from formatted output.
- Test positive cases, clean cases, false-positive contexts, excluded paths, partial edits and error handling.
- Validate code-comment rules against added diff lines and report exact locations.
- Validate role definitions by their generic contract and discover role names from the role index. Validate workflow documents from their workflow index; keep the validator independent of any fixed role-name list.
- Keep role/workflow instructions focused on current behavior. Use descriptive link labels and place reusable shell procedures in tracked scripts; concise repository commands remain suitable inline.
- Apply context-specific citation checks to tracked text, PR descriptions and authored commit messages.
- Run the em-dash fixer on changed text files, review its diff and validate the resulting commit. Keep the ASCII scan scoped to non-Markdown text files.

A useful automation split is a fast, non-blocking warning during editing, followed by a deterministic diff or document check at an appropriate review boundary. Nuanced qualities remain part of editorial review.

## Application

These principles guide style choices; they do not prescribe a fixed sentence length, paragraph size, number of headings, citation format or list/table ratio. Use the form that communicates the requested content accurately and efficiently. Task-specific templates and repository standards remain authoritative for their own deliverables.
