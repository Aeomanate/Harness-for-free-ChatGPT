#!/usr/bin/env bash
set -Eeuo pipefail
SELF_TEST=0; BODY_FILE=""
usage(){ printf 'Usage: check_pr_body.sh --file BODY | --self-test\n'; }
fail(){ printf 'ERROR: %s\n' "$*" >&2; printf '%s\n' '[instructions] STOP: Check whether repository guidance was missed. Read INDEX.md and AGENTS.md, then every indexed standard/rule and workflow carefully before editing or retrying.' >&2; exit 1; }
while (($#)); do
  case "$1" in
    --file) (($#>=2)) || fail '--file requires a path'; BODY_FILE=$2; shift 2;;
    --self-test) SELF_TEST=1; shift;;
    -h|--help) usage; exit 0;;
    *) fail "Unknown argument: $1";;
  esac
done
if ((SELF_TEST)); then
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  cat > "$tmp/body.md" <<'BODY'
## Problem

The current process cannot identify the required outcome from the existing pull request description without reconstructing the missing context.

## Impact

Reviewers may misunderstand the reason for the change and fail to assess whether the proposed implementation solves the actual issue.

## Original task

| Severity | Original tasks |
|---|---|
| **Substantial** | A |
| **Additive** | <ul><li>B</li><li>C</li></ul> |
| **Fixes** | D |

## Release summary

A concise release-facing description of the delivered behavior.

## Execution log

This execution log records the implementation and validation work performed for this PR.

- Completed work.

## Handoff

- User reviews and merges.

### Overlap review

- Reviewed: open dev PRs, unmerged task branches and merged dev PRs since the latest main-to-dev synchronization.
- Related work: none found with the same root problem.
- Outcome: this PR delivers one independently reviewable requested behavior.
BODY
  bash "$0" --file "$tmp/body.md" || fail 'Self-test rejected a valid PR body'
  summary_120="$(printf '%120s' '' | tr ' ' 'x')"
  sed "s/A concise release-facing description of the delivered behavior./$summary_120/" "$tmp/body.md" > "$tmp/summary-120.md"
  bash "$0" --file "$tmp/summary-120.md" || fail 'Self-test rejected a 120-character Release summary'
  summary_121="${summary_120}x"
  sed "s/A concise release-facing description of the delivered behavior./$summary_121/" "$tmp/body.md" > "$tmp/summary-121.md"
  invalid_output="$(bash "$0" --file "$tmp/summary-121.md" 2>&1)" && fail 'Self-test accepted a 121-character Release summary'
  grep -Fq 'at most 120 characters' <<< "$invalid_output" || fail 'Overlength summary failure omitted its limit'
  sed 's/This execution log records the implementation and validation work performed for this PR./This section lists miscellaneous notes./' "$tmp/body.md" > "$tmp/missing-execution-purpose.md"
  invalid_output="$(bash "$0" --file "$tmp/missing-execution-purpose.md" 2>&1)" && fail 'Self-test accepted an Execution log without its purpose statement'
  grep -Fq 'purpose statement' <<< "$invalid_output" || fail 'Execution log purpose failure omitted its requirement'
  guidance='[instructions] STOP: Check whether repository guidance was missed. Read INDEX.md and AGENTS.md, then every indexed standard/rule and workflow carefully before editing or retrying.'
  sed '/^## Problem$/,/^## Impact$/d' "$tmp/body.md" > "$tmp/no-problem.md"
  invalid_output="$(bash "$0" --file "$tmp/no-problem.md" 2>&1)" && fail 'Self-test accepted a missing Problem section'
  grep -Fq "$guidance" <<< "$invalid_output" || fail 'Missing Problem failure omitted mandatory-reading guidance'
  empty_marker="$(printf '\342\200\224')"
  cat > "$tmp/empty-impact.md" <<BODY
## Problem

The current process cannot identify the required outcome from the existing pull request description without reconstructing the missing context.

## Impact

## Original task

| Severity | Original tasks |
|---|---|
| **Substantial** | A |
| **Additive** | $empty_marker |
| **Fixes** | $empty_marker |

## Release summary

A concise release-facing description of the delivered behavior.

## Execution log

This execution log records the implementation and validation work performed for this PR.

- Completed work.

## Handoff

- User reviews and merges.

### Overlap review

- Reviewed: open dev PRs, unmerged task branches and merged dev PRs since the latest main-to-dev synchronization.
- Related work: none found with the same root problem.
- Outcome: this PR delivers one independently reviewable requested behavior.
BODY
  invalid_output="$(bash "$0" --file "$tmp/empty-impact.md" 2>&1)" && fail 'Self-test accepted an empty Impact section'
  grep -Fq "$guidance" <<< "$invalid_output" || fail 'Empty Impact failure omitted mandatory-reading guidance'
  sed 's/The current process cannot identify the required outcome from the existing pull request description without reconstructing the missing context./TODO: add a meaningful problem statement here before review./' "$tmp/body.md" > "$tmp/placeholder.md"
  invalid_output="$(bash "$0" --file "$tmp/placeholder.md" 2>&1)" && fail 'Self-test accepted placeholder Problem content'
  grep -Fq "$guidance" <<< "$invalid_output" || fail 'Placeholder failure omitted mandatory-reading guidance'
  sed '/| \*\*Additive\*\* |/d' "$tmp/body.md" > "$tmp/bad.md"
  invalid_output="$(bash "$0" --file "$tmp/bad.md" 2>&1)" && fail 'Self-test accepted a missing severity row'
  grep -Fq "$guidance" <<< "$invalid_output" || fail 'Missing severity failure omitted mandatory-reading guidance'
  printf 'No section headings\n' > "$tmp/no-headings.md"
  invalid_output="$(bash "$0" --file "$tmp/no-headings.md" 2>&1)" && fail 'Self-test accepted a body with no section headings'
  grep -Fq "$guidance" <<< "$invalid_output" || fail 'Empty heading scan omitted mandatory-reading guidance'
  sed 's#</ul> |# |#' "$tmp/body.md" > "$tmp/bad-list.md"
  invalid_output="$(bash "$0" --file "$tmp/bad-list.md" 2>&1)" && fail 'Self-test accepted unbalanced HTML list markup'
  grep -Fq "$guidance" <<< "$invalid_output" || fail 'Malformed HTML failure omitted mandatory-reading guidance'
  sed '/^### Overlap review$/,$d' "$tmp/body.md" > "$tmp/missing-overlap.md"
  invalid_output="$(bash "$0" --file "$tmp/missing-overlap.md" 2>&1)" && fail 'Self-test accepted a missing overlap review'
  grep -Fq 'Overlap review' <<< "$invalid_output" || fail 'Missing overlap-review failure omitted the required section name'
  sed '/^- Reviewed:/d' "$tmp/body.md" > "$tmp/empty-overlap.md"
  invalid_output="$(bash "$0" --file "$tmp/empty-overlap.md" 2>&1)" && fail 'Self-test accepted an incomplete overlap review'
  grep -Fq 'Reviewed' <<< "$invalid_output" || fail 'Incomplete overlap-review failure omitted the missing field'
  sed 's@- Related work: none found with the same root problem.@- Related work: PR #42 addressed the same root problem; its useful changes were moved into this broader PR.@; s@- Outcome: this PR delivers one independently reviewable requested behavior.@- Outcome: consolidated into PR #42 so one PR owns the shared fix.@' "$tmp/body.md" > "$tmp/consolidated-overlap.md"
  bash "$0" --file "$tmp/consolidated-overlap.md" || fail 'Self-test rejected an explicit consolidation disposition'
  printf 'PR body checker self-test passed (six-section contract, release-summary length, execution-log purpose, severity rows, Handoff overlap review and HTML list nesting).\n'
  exit 0
fi
[[ -s "$BODY_FILE" ]] || { usage >&2; fail 'PR body is missing or empty'; }
top="$(grep '^## ' "$BODY_FILE" | tr -d '\r' || true)"
[[ "$top" == 
validate_section(){
  local heading="$1" minimum="${2:-40}" body compact
  body="$(awk -v wanted="$heading" '
    $0 == "## " wanted { found=1; next }
    /^## / { if (found) exit }
    found { print }
    END { if (!found) exit 2 }
  ' "$BODY_FILE")" || fail "Required section missing: $heading"
  compact="$(printf '%s' "$body" | tr -d '[:space:]')"
  (( "${#compact}" >= minimum )) || fail "$heading section is empty or too short; provide meaningful content (at least $minimum non-whitespace characters)"
  if grep -Eiq '(^|[^[:alnum:]_])(TODO|TBD|TBA|PLACEHOLDER)([^[:alnum:]_]|$)' <<< "$body"; then
    fail "$heading section contains unresolved placeholder text"
  fi
}
validate_overlap_review(){
  local overlap headings field compact
  headings="$(grep -Fxc '### Overlap review' "$BODY_FILE" || true)"
  [[ "$headings" == "1" ]] || fail "Handoff must contain exactly one ### Overlap review subsection"
  overlap="$(awk '
    /^## Handoff$/ { in_handoff=1; next }
    /^## / { if (in_handoff) exit }
    in_handoff && /^### Overlap review$/ { in_overlap=1; next }
    in_handoff && /^### / { if (in_overlap) exit }
    in_overlap { print }
  ' "$BODY_FILE")"
  [[ -n "$(printf '%s' "$overlap" | tr -d '[:space:]')" ]] || fail 'Overlap review subsection is empty'
  for field in Reviewed 'Related work' Outcome; do
    grep -Eq "^- ${field}:[[:space:]]*[^[:space:]].+" <<< "$overlap" || fail "Overlap review must provide a non-empty field: $field"
  done
  compact="$(printf '%s' "$overlap" | tr -d '[:space:]')"
  (( ${#compact} >= 40 )) || fail 'Overlap review must explain the comparison and uniqueness/consolidation decision'
  if grep -Eiq '(^|[^[:alnum:]_])(TODO|TBD|TBA|PLACEHOLDER)([^[:alnum:]_]|$)' <<< "$overlap"; then
    fail 'Overlap review contains unresolved placeholder text'
  fi
}
validate_section "Problem"
validate_section "Impact"
validate_section "Release summary" 1
validate_section "Execution log"
summary="$(awk '
  /^## Release summary$/ { found=1; next }
  /^## / { if (found) exit }
  found { print }
' "$BODY_FILE" | tr '\n' ' ' | sed -E 's/[[:space:]]+/ /g; s/^ //; s/ $//')"
(( ${#summary} <= 120 )) || fail "Release summary must be at most 120 characters (found ${#summary})"
execution_intro="$(awk '
  /^## Execution log$/ { found=1; next }
  /^## / { if (found) exit }
  found && NF { print; exit }
' "$BODY_FILE")"
for requirement in 'records|documents|summarizes' 'implementation' 'validation|checks' 'PR|pull request'; do
  grep -Eiq "$requirement" <<< "$execution_intro" || fail "Execution log must begin with a purpose statement describing PR-specific implementation and validation activity"
done
validate_overlap_review
task_table="$(sed -n '/^## Original task$/,/^## Release summary$/p' "$BODY_FILE")"
severity_rows="$(grep -E '^\| \*\*(Substantial|Additive|Fixes)\*\* \|' <<< "$task_table" | sed -E 's/^\| \*\*([^*]+)\*\* \|.*/\1/' || true)"
[[ "$severity_rows" == $'Substantial\nAdditive\nFixes' ]] || fail 'Original task table must contain exactly Substantial, Additive and Fixes in order'
grep -Fqx '| Severity | Original tasks |' <<< "$task_table" || fail 'Original task table header missing'
if ! awk '
  { rest=$0; while (match(rest, /<\/?ul>/)) { tag=substr(rest,RSTART,RLENGTH); if (tag=="<ul>") depth++; else if (--depth < 0) invalid=1; rest=substr(rest,RSTART+RLENGTH) } }
  END { if (invalid || depth != 0) exit 1 }
' <<< "$task_table"; then fail 'Original task table contains unbalanced HTML unordered-list tags'; fi
printf 'PR body invariant passed: problem/impact sections, section order, severity table and HTML list nesting.\n'
## Problem\n## Impact\n## Original task\n## Release summary\n## Execution log\n## Handoff' ]] || fail 'PR body must contain exactly Problem, Impact, Original task, Release summary, Execution log and Handoff in order'
validate_section(){
  local heading="$1" body compact
  body="$(awk -v wanted="$heading" '
    $0 == "## " wanted { found=1; next }
    /^## / { if (found) exit }
    found { print }
    END { if (!found) exit 2 }
  ' "$BODY_FILE")" || fail "Required section missing: $heading"
  compact="$(printf '%s' "$body" | tr -d '[:space:]')"
  (("${#compact}" >= 40)) || fail "$heading section is empty or too short; provide a concrete explanation (at least 40 non-whitespace characters)"
  if grep -Eiq '(^|[^[:alnum:]_])(TODO|TBD|TBA|PLACEHOLDER)([^[:alnum:]_]|$)' <<< "$body"; then
    fail "$heading section contains unresolved placeholder text"
  fi
}
validate_overlap_review(){
  local overlap headings field compact
  headings="$(grep -Fxc '### Overlap review' "$BODY_FILE" || true)"
  [[ "$headings" == "1" ]] || fail "Handoff must contain exactly one ### Overlap review subsection"
  overlap="$(awk '
    /^## Handoff$/ { in_handoff=1; next }
    /^## / { if (in_handoff) exit }
    in_handoff && /^### Overlap review$/ { in_overlap=1; next }
    in_handoff && /^### / { if (in_overlap) exit }
    in_overlap { print }
  ' "$BODY_FILE")"
  [[ -n "$(printf '%s' "$overlap" | tr -d '[:space:]')" ]] || fail 'Overlap review subsection is empty'
  for field in Reviewed 'Related work' Outcome; do
    grep -Eq "^- ${field}:[[:space:]]*[^[:space:]].+" <<< "$overlap" || fail "Overlap review must provide a non-empty field: $field"
  done
  compact="$(printf '%s' "$overlap" | tr -d '[:space:]')"
  (( ${#compact} >= 40 )) || fail 'Overlap review must explain the comparison and uniqueness/consolidation decision'
  if grep -Eiq '(^|[^[:alnum:]_])(TODO|TBD|TBA|PLACEHOLDER)([^[:alnum:]_]|$)' <<< "$overlap"; then
    fail 'Overlap review contains unresolved placeholder text'
  fi
}
validate_section "Problem"
validate_section "Impact"
validate_overlap_review
task_table="$(sed -n '/^## Original task$/,/^## Execution \/ implementation$/p' "$BODY_FILE")"
severity_rows="$(grep -E '^\| \*\*(Substantial|Additive|Fixes)\*\* \|' <<< "$task_table" | sed -E 's/^\| \*\*([^*]+)\*\* \|.*/\1/' || true)"
[[ "$severity_rows" == $'Substantial\nAdditive\nFixes' ]] || fail 'Original task table must contain exactly Substantial, Additive and Fixes in order'
grep -Fqx '| Severity | Original tasks |' <<< "$task_table" || fail 'Original task table header missing'
if ! awk '
  { rest=$0; while (match(rest, /<\/?ul>/)) { tag=substr(rest,RSTART,RLENGTH); if (tag=="<ul>") depth++; else if (--depth < 0) invalid=1; rest=substr(rest,RSTART+RLENGTH) } }
  END { if (invalid || depth != 0) exit 1 }
' <<< "$task_table"; then fail 'Original task table contains unbalanced HTML unordered-list tags'; fi
printf 'PR body invariant passed: problem/impact sections, section order, severity table and HTML list nesting.\n'
