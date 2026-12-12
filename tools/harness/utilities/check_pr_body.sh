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
## Original task

| Severity | Original tasks |
|---|---|
| **Substantial** | A |
| **Additive** | <ul><li>B</li><li>C</li></ul> |
| **Fixes** | D |

## Execution / implementation

- Completed work.

## Handoff

- User reviews and merges.
BODY
  bash "$0" --file "$tmp/body.md" || fail 'Self-test rejected a valid PR body'
  sed '/| \*\*Additive\*\* |/d' "$tmp/body.md" > "$tmp/bad.md"
  invalid_output="$(bash "$0" --file "$tmp/bad.md" 2>&1)" && fail 'Self-test accepted a missing severity row'
  guidance='[instructions] STOP: Check whether repository guidance was missed. Read INDEX.md and AGENTS.md, then every indexed standard/rule and workflow carefully before editing or retrying.'
  grep -Fq "$guidance" <<< "$invalid_output" || fail 'Self-test failure output omitted mandatory-reading guidance'
  sed '/^| \*\*/d' "$tmp/body.md" > "$tmp/no-severity.md"
  invalid_output="$(bash "$0" --file "$tmp/no-severity.md" 2>&1)" && fail 'Self-test accepted a body with no severity rows'
  grep -Fq "$guidance" <<< "$invalid_output" || fail 'Empty severity scan omitted mandatory-reading guidance'
  printf 'No section headings\\n' > "$tmp/no-headings.md"
  invalid_output="$(bash "$0" --file "$tmp/no-headings.md" 2>&1)" && fail 'Self-test accepted a body with no section headings'
  grep -Fq "$guidance" <<< "$invalid_output" || fail 'Empty heading scan omitted mandatory-reading guidance'
  sed 's#</ul> |# |#' "$tmp/body.md" > "$tmp/bad-list.md"
  invalid_output="$(bash "$0" --file "$tmp/bad-list.md" 2>&1)" && fail 'Self-test accepted unbalanced HTML list markup'
  grep -Fq "$guidance" <<< "$invalid_output" || fail 'Malformed HTML failure omitted mandatory-reading guidance'
  printf 'PR body checker self-test passed (section order, severity rows and HTML list nesting).\n'
  exit 0
fi
[[ -s "$BODY_FILE" ]] || { usage >&2; fail 'PR body is missing or empty'; }
top="$(grep '^## ' "$BODY_FILE" | tr -d '\r' || true)"
[[ "$top" == $'## Original task\n## Execution / implementation\n## Handoff' ]] || fail 'PR body must contain exactly Original task, Execution / implementation and Handoff in order'
task_table="$(sed -n '/^## Original task$/,/^## Execution \/ implementation$/p' "$BODY_FILE")"
severity_rows="$(grep -E '^\| \*\*(Substantial|Additive|Fixes)\*\* \|' <<< "$task_table" | sed -E 's/^\| \*\*([^*]+)\*\* \|.*/\1/' || true)"
[[ "$severity_rows" == $'Substantial\nAdditive\nFixes' ]] || fail 'Original task table must contain exactly Substantial, Additive and Fixes in order'
grep -Fqx '| Severity | Original tasks |' <<< "$task_table" || fail 'Original task table header missing'
if ! awk '
  { rest=$0; while (match(rest, /<\/?ul>/)) { tag=substr(rest,RSTART,RLENGTH); if (tag=="<ul>") depth++; else if (--depth < 0) invalid=1; rest=substr(rest,RSTART+RLENGTH) } }
  END { if (invalid || depth != 0) exit 1 }
' <<< "$task_table"; then fail 'Original task table contains unbalanced HTML unordered-list tags'; fi
printf 'PR body invariant passed: section order, severity table and HTML list nesting.\n'
