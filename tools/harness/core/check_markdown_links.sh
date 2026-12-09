#!/usr/bin/env bash
# Validate inline and reference-style local Markdown links/images.
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage: check_markdown_links.sh [--root REPO] [MARKDOWN_FILE_OR_DIRECTORY ...]

With no paths, scans every .md file in the repository (excluding .git and node_modules).
Checks inline links/images and full, collapsed and shortcut reference links.
External URLs are skipped. Local file targets and heading/explicit-ID fragments are checked. Exit 1 for missing targets, fragments or undefined full/collapsed reference labels.
USAGE
}

if [[ "${1:-}" == -h || "${1:-}" == --help ]]; then usage; exit 0; fi
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 2; }
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
DEFAULT_ROOT="$(cd -- "$SCRIPT_DIR/../../.." && pwd -P)"
ROOT="${HARNESS_WORKSPACE_ROOT:-$DEFAULT_ROOT}"
if [[ "${1:-}" == "--self-test" ]]; then
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  cat > "$tmp/fenced.md" <<'FENCED'
# Code sample
~~~text
[not a real link][https://example.invalid]
[not a real link](missing-file.md)
~~~
FENCED
  bash "$0" "$tmp/fenced.md" >/dev/null || fail 'Self-test treated a fenced code sample as Markdown links'
  cat > "$tmp/real.md" <<'REAL'
[real link](missing-file.md)
REAL
  if bash "$0" "$tmp/real.md" >/dev/null 2>&1; then fail 'Self-test ignored a real missing Markdown link'; fi
  cat > "$tmp/fragment-target.md" <<'TARGET'
# Existing heading
## Duplicate
## Duplicate
Setext heading
--------------
<a id="custom-anchor"></a>
TARGET
  cat > "$tmp/fragments.md" <<'FRAGMENTS'
[heading](fragment-target.md#existing-heading)
[duplicate](fragment-target.md#duplicate-1)
[setext](fragment-target.md#setext-heading)
[custom](fragment-target.md#custom-anchor)
[local](#local-heading)
[shortcut]
[shortcut]: fragment-target.md#existing-heading
# Local heading
FRAGMENTS
  bash "$0" "$tmp/fragments.md" >/dev/null || fail 'Self-test rejected valid local fragments or shortcut references'
  cat > "$tmp/bad-fragment.md" <<'BAD'
[broken](fragment-target.md#missing-heading)
BAD
  if bash "$0" "$tmp/bad-fragment.md" >/dev/null 2>&1; then fail 'Self-test ignored a missing fragment'; fi
  printf 'Markdown link checker self-test passed (fences, files, heading fragments, duplicate slugs, explicit IDs and shortcut references).\\n'
  exit 0
fi

paths=()
ROOT_OVERRIDE=""
while (($#)); do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --root) (($# >= 2)) || fail '--root requires a directory'; ROOT_OVERRIDE="$2"; shift 2 ;;
    --) shift; while (($#)); do paths+=("$1"); shift; done ;;
    -*) fail "unknown option: $1" ;;
    *) paths+=("$1"); shift ;;
  esac
done
[[ -z "$ROOT_OVERRIDE" ]] || ROOT="$ROOT_OVERRIDE"
ROOT="$(cd -- "$ROOT" 2>/dev/null && pwd -P)" || fail "Workspace root is unavailable: $ROOT"
if GIT_ROOT="$(git -C "$ROOT" rev-parse --show-toplevel 2>/dev/null)"; then ROOT="$(cd -- "$GIT_ROOT" && pwd -P)"; fi

files=()
add_markdown_tree() {
  local dir="$1"
  while IFS= read -r -d '' file; do files+=("$file"); done < <(
    find "$dir" -type d \( -name .git -o -name node_modules \) -prune -o \
      -type f -iname '*.md' -print0
  )
}
if (("${#paths[@]}" == 0)); then
  add_markdown_tree "$ROOT"
else
  for item in "${paths[@]}"; do
    if [[ "$item" == /* ]]; then path="$item"; else path="$ROOT/$item"; fi
    [[ -e "$path" ]] || fail "input not found: $item"
    if [[ -d "$path" ]]; then add_markdown_tree "$path"
    elif [[ -f "$path" && "$path" == *.[mM][dD] ]]; then files+=("$path")
    else fail "expected a Markdown file or directory: $item"; fi
  done
fi
(("${#files[@]}" > 0)) || fail 'no Markdown files found'

checked=0
missing=0
external=0
undefined=0
normalize_label() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed -E 's/[[:space:]]+/ /g; s/^ //; s/ $//'
}
check_fragment() {
  local target_file="$1" line="$2" fragment="$3" normalized filtered_target
  normalized="$(printf '%s' "$fragment" | sed -E 's/%20/-/g' | tr '[:upper:]' '[:lower:]')"
  filtered_target="$tmpdir/fragment-$fragment_index.md"
  fragment_index=$((fragment_index + 1))
  awk '
    /^[[:space:]]*(\140{3,}|~~~+)/ {
      match($0, /(\140{3,}|~~~+)/); marker=substr($0, RSTART, RLENGTH)
      if (fence == "") fence=marker
      else if (substr(marker,1,1) == substr(fence,1,1) && length(marker) >= length(fence)) fence=""
      print ""; next
    }
    fence != "" { print ""; next }
    { print }
  ' "$target_file" > "$filtered_target"
  if grep -Fq "id=\"$fragment\"" "$filtered_target" || grep -Fq "name=\"$fragment\"" "$filtered_target" \
      || grep -Fq "id='$fragment'" "$filtered_target" || grep -Fq "name='$fragment'" "$filtered_target"; then
    return 0
  fi
  if awk -v wanted="$normalized" '
    function slug(value) {
      value=tolower(value)
      gsub(/\]\([^)]*\)/,"]",value)
      gsub(/<[^>]*>/,"",value)
      gsub(/[^[:alnum:] _-]/,"",value)
      gsub(/[[:space:]]+/,"-",value)
      gsub(/-+/,"-",value)
      sub(/^-+/,"",value)
      sub(/-+$/,"",value)
      return value
    }
    function add_heading(value, current) {
      current=slug(value)
      if (current=="") return
      seen[current]++
      if (current==wanted || (seen[current]>1 && current "-" (seen[current]-1)==wanted)) found=1
    }
    {
      if ($0 ~ /^ *#+ +/) {
        heading=$0
        sub(/^ *#+ +/,"",heading)
        sub(/ +#+ *$/,"",heading)
        add_heading(heading)
      } else if ($0 ~ /^[[:space:]]*[=-][=-]*[[:space:]]*$/ && previous!="" && previous !~ /^ *#+ +/) {
        add_heading(previous)
      }
      previous=$0
    }
    END { exit !found }
  ' "$filtered_target"; then
    return 0
  fi
  printf 'MISSING FRAGMENT %s:%s -> #%s\n' "${target_file#"$ROOT"/}" "$line" "$fragment"
  ((missing += 1))
}

check_target() {
  local file="$1" line="$2" target="$3" resolved fragment=""
  [[ -n "$target" ]] || return 0
  if [[ "$target" =~ ^[A-Za-z][A-Za-z0-9+.-]*: ]] || [[ "$target" == //* ]]; then
    ((external += 1)); return 0
  fi
  if [[ "$target" == *#* ]]; then
    fragment="${target#*#}"
    target="${target%%#*}"
  fi
  target="${target%%\?*}"
  [[ -n "$target" || -n "$fragment" ]] || return 0
  ((checked += 1))
  if [[ -z "$target" ]]; then resolved="$file"
  elif [[ "$target" == /* ]]; then resolved="$ROOT/${target#/}"
  else resolved="$(dirname -- "$file")/$target"; fi
  if [[ ! -e "$resolved" ]]; then
    printf 'MISSING %s:%s -> %s\n' "${file#"$ROOT"/}" "$line" "$target"
    ((missing += 1))
  elif [[ -n "$fragment" ]]; then
    check_fragment "$resolved" "$line" "$fragment"
  fi
}

tmpdir="$(mktemp -d)"; trap 'rm -rf "$tmpdir"' EXIT
fragment_index=0
file_index=0
for file in "${files[@]}"; do
  filtered="$tmpdir/file-$file_index.md"; ((file_index += 1))
  awk '
    /^[[:space:]]*(```+|~~~+)/ {
      match($0, /(```+|~~~+)/); marker=substr($0, RSTART, RLENGTH)
      if (fence == "") fence=marker
      else if (substr(marker,1,1) == substr(fence,1,1) && length(marker) >= length(fence)) fence=""
      print ""; next
    }
    fence != "" { print ""; next }
    { print }
  ' "$file" > "$filtered"
  declare -A ref_targets=()
  declare -A ref_lines=()
  # Collect definitions first so references may precede their definitions.
  line_no=0
  while IFS= read -r line || [[ -n "$line" ]]; do
    ((line_no += 1))
    if [[ "$line" =~ ^[[:space:]]{0,3}\[([^]]+)\]:[[:space:]]*(\<[^\>]+\>|[^[:space:]]+) ]]; then
      label="$(normalize_label "${BASH_REMATCH[1]}")"
      target="${BASH_REMATCH[2]}"
      target="${target#<}"; target="${target%>}"
      ref_targets["$label"]="$target"
      ref_lines["$label"]="$line_no"
    fi
  done < "$filtered"

  # Validate every definition, including unused definitions.
  for label in "${!ref_targets[@]}"; do
    check_target "$file" "${ref_lines[$label]}" "${ref_targets[$label]}"
  done

  # Inline links and images.
  while IFS=: read -r line match; do
    [[ -n "$match" ]] || continue
    target="${match#](}"; target="${target%)}"
    if [[ "$target" == \<* ]]; then target="${target#<}"; target="${target%%>*}"
    else target="${target%%[[:space:]]*}"; fi
    check_target "$file" "$line" "$target"
  done < <(grep -n -oE '\]\([^)]*\)' "$filtered" 2>/dev/null || true)

  # Full and collapsed reference links. Missing labels are errors.
  while IFS=: read -r line match; do
    [[ -n "$match" ]] || continue
    if [[ "$match" =~ ^\[([^][]+)\]\[([^][]*)\]$ ]]; then
      label="${BASH_REMATCH[2]}"
      [[ -n "$label" ]] || label="${BASH_REMATCH[1]}"
      label="$(normalize_label "$label")"
      if [[ ! -v "ref_targets[$label]" ]]; then
        printf 'UNDEFINED REF %s:%s -> %s\n' "${file#"$ROOT"/}" "$line" "$label"
        ((undefined += 1))
      fi
    fi
  done < <(grep -n -oE '\[[^][]+\]\[[^][]*\]' "$filtered" 2>/dev/null || true)
done

printf 'Scanned %d Markdown files: %d local targets, %d external targets skipped, %d missing, %d undefined references\n' \
  "${#files[@]}" "$checked" "$external" "$missing" "$undefined"
(( missing == 0 && undefined == 0 ))
