#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${HARNESS_WORKSPACE_ROOT:-$(git -C "$(dirname "$0")" rev-parse --show-toplevel 2>/dev/null)}" || { echo "ERROR: run from a Git worktree or set HARNESS_WORKSPACE_ROOT" >&2; exit 2; }
ROOT="$(cd "$ROOT" && pwd -P)"
fail(){ printf 'ERROR: %s\n' "$*" >&2; exit 2; }
safe_relative(){
  local value="$1" part
  local -a parts
  [[ -n "$value" && "$value" != /* && "$value" != *'\'* && "$value" != *$'\n'* && "$value" != *$'\r'* ]] || return 1
  IFS='/' read -r -a parts <<< "$value"
  for part in "${parts[@]}"; do [[ -n "$part" && "$part" != . && "$part" != .. ]] || return 1; done
}

output=""
denylist=""
denylist_env=""
require_denylist=false
fetch_lfs=false
strict=false
while [[ "$#" -gt 0 ]]; do
  case "$1" in
    --output) [[ "$#" -ge 2 ]] || fail "Missing --output value"; output="$2"; shift 2 ;;
    --denylist) [[ "$#" -ge 2 ]] || fail "Missing --denylist value"; denylist="$2"; shift 2 ;;
    --denylist-env) [[ "$#" -ge 2 ]] || fail "Missing --denylist-env value"; denylist_env="$2"; shift 2 ;;
    --require-denylist) require_denylist=true; shift ;;
    --fetch-lfs) fetch_lfs=true; shift ;;
    --strict) strict=true; shift ;;
    *) fail "Unknown argument: $1" ;;
  esac
done
[[ -n "$output" ]] || fail "Usage: audit_git_objects.sh --output REPORT.json [--denylist PATTERNS.txt | --denylist-env VARIABLE] [--require-denylist] [--fetch-lfs] [--strict]"
command -v jq >/dev/null 2>&1 || fail "Required tool missing: jq"
command -v strings >/dev/null 2>&1 || fail "Required tool missing: strings"
command -v file >/dev/null 2>&1 || fail "Required tool missing: file"
command -v sha256sum >/dev/null 2>&1 || fail "Required tool missing: sha256sum"
command -v realpath >/dev/null 2>&1 || fail "Required tool missing: realpath"
git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "Workspace is not a Git repository"
if [[ -n "$denylist" && -n "$denylist_env" ]]; then fail "Use either --denylist or --denylist-env"; fi
denylist_env_value=""
if [[ -n "$denylist_env" ]]; then
  [[ "$denylist_env" =~ ^[A-Z_][A-Z0-9_]*$ ]] || fail "Invalid denylist environment variable name"
  if declare -p "$denylist_env" >/dev/null 2>&1; then
    printf -v denylist_env_value '%s' "${!denylist_env}"
  fi
fi
if [[ "$fetch_lfs" == true ]]; then
  command -v git-lfs >/dev/null 2>&1 || fail "--fetch-lfs requested but Git LFS is unavailable"
  git -C "$ROOT" lfs fetch --all origin
fi

tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
if [[ -n "$denylist_env_value" ]]; then
  denylist="$tmp/nda-patterns.txt"
  printf '%s\n' "$denylist_env_value" > "$denylist"
fi
if [[ -n "$denylist" ]]; then
  [[ -f "$denylist" && -r "$denylist" ]] || fail "Denylist is missing or unreadable"
fi
if [[ "$require_denylist" == true && -z "$denylist" ]]; then
  fail "NDA-specific audit requires a configured denylist"
fi
inventory="$tmp/inventory"
findings="$tmp/findings.jsonl"
: > "$findings"
git -C "$ROOT" cat-file --batch-all-objects --batch-check='%(objectname) %(objecttype) %(objectsize)' > "$inventory"
all_object_count="$(wc -l < "$inventory" | tr -d '[:space:]')"
reachable_object_count="$(git -C "$ROOT" rev-list --objects --all | wc -l | tr -d '[:space:]')"
commit_count="$(git -C "$ROOT" rev-list --all --count)"
refs_file="$tmp/refs"
git -C "$ROOT" for-each-ref --format='%(refname)' > "$refs_file"
ref_count="$(wc -l < "$refs_file" | tr -d '[:space:]')"
refs_json="$(jq -R . "$refs_file" | jq -s '.')"
denylist_hash=""
denylist_count=0
if [[ -n "$denylist" ]]; then
  denylist_hash="$(sha256sum -- "$denylist" | awk '{print $1}')"
  while IFS= read -r pattern; do
    [[ -z "$pattern" || "$pattern" =~ ^[[:space:]]*# ]] && continue
    if grep -E "$pattern" /dev/null >/dev/null 2>&1; then
      :
    else
      status="$?"
      [[ "$status" == 1 ]] || fail "Invalid denylist regular expression at entry $((denylist_count+1))"
    fi
    denylist_count=$((denylist_count+1))
  done < "$denylist"
  ((denylist_count > 0)) || fail "Denylist contains no active patterns"
fi

generic_count=0
binary_count=0
secret_count=0
custom_count=0
lfs_pointer_count=0
lfs_scanned_count=0
lfs_missing_count=0
scanned_count=0
generic_regex='(^|[^[:alnum:]_])NDA([^[:alnum:]_]|$)|confidential|proprietary|trade[ -]secret'
secret_regex='-----BEGIN ([A-Z0-9 ]+ )?PRIVATE KEY-----|AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|xox[baprs]-[A-Za-z0-9-]{10,}'

scan_file(){
  local object_id="$1" object_type="$2" object_size="$3" file="$4"
  local -a categories=()
  local pattern_index=0 pattern
  strings -a "$file" > "$tmp/strings"
  if [[ "$object_type" == "blob" || "$object_type" == "lfs" ]]; then
    mime_type="$(file --brief --mime-type "$file")"
    case "$mime_type" in
      text/*|application/json|application/xml|application/javascript|application/x-empty) ;;
      *) categories+=("binary-review-required"); binary_count=$((binary_count+1)) ;;
    esac
  fi
  if grep -Eiq "$generic_regex" "$tmp/strings"; then
    categories+=("generic-confidentiality-marker")
    generic_count=$((generic_count+1))
  fi
  if grep -Eiq "$secret_regex" "$tmp/strings"; then
    categories+=("credential-pattern")
    secret_count=$((secret_count+1))
  fi
  if [[ -n "$denylist" ]]; then
    while IFS= read -r pattern; do
      [[ -z "$pattern" || "$pattern" =~ ^[[:space:]]*# ]] && continue
      pattern_index=$((pattern_index+1))
      if grep -Eiq "$pattern" "$tmp/strings"; then
        categories+=("custom-pattern-$pattern_index")
        custom_count=$((custom_count+1))
      fi
    done < "$denylist"
  fi
  if (( ${#categories[@]} )); then
    categories_json="$(printf '%s\n' "${categories[@]}" | jq -R . | jq -s '.')"
    jq -cn --arg id "$object_id" --arg type "$object_type" --arg size "$object_size" --argjson categories "$categories_json" '{object_id:$id,object_type:$type,object_size:($size|tonumber),categories:$categories}' >> "$findings"
  fi
}

while read -r object_id object_type object_size; do
  git -C "$ROOT" cat-file "$object_type" "$object_id" > "$tmp/object"
  scanned_count=$((scanned_count+1))
  scan_file "$object_id" "$object_type" "$object_size" "$tmp/object"
  if grep -Fq 'https://git-lfs.github.com/spec/v1' "$tmp/strings"; then
    lfs_pointer_count=$((lfs_pointer_count+1))
    lfs_hash="$(sed -n 's/^oid sha256://p' "$tmp/strings" | head -n 1)"
    if [[ "$lfs_hash" =~ ^[0-9a-f]{64}$ ]]; then
      lfs_dir="$(git -C "$ROOT" rev-parse --git-path lfs/objects)"
      [[ "$lfs_dir" == /* ]] || lfs_dir="$ROOT/$lfs_dir"
      lfs_object="$lfs_dir/${lfs_hash:0:2}/${lfs_hash:2:2}/$lfs_hash"
      if [[ -f "$lfs_object" && -r "$lfs_object" ]]; then
        lfs_scanned_count=$((lfs_scanned_count+1))
        scan_file "lfs:$lfs_hash" "lfs" "$(wc -c < "$lfs_object" | tr -d '[:space:]')" "$lfs_object"
      else
        lfs_missing_count=$((lfs_missing_count+1))
      fi
    else
      lfs_missing_count=$((lfs_missing_count+1))
    fi
  fi
done < "$inventory"

lfs_status="no-pointers"
if ((lfs_pointer_count)); then
  if ((lfs_missing_count)); then lfs_status="objects-missing-or-tool-unavailable"; else lfs_status="all-pointer-objects-scanned"; fi
fi
findings_json="$(jq -s '.' "$findings")"
output_path="$ROOT/$output"
safe_relative "$output" || fail "Report output must be repository-relative"
output_dir="$(dirname "$output_path")"
mkdir -p -- "$output_dir"
output_dir="$(realpath -e -- "$output_dir")"
[[ "$output_dir" == "$ROOT" || "$output_dir" == "$ROOT/"* ]] || fail "Report output escapes workspace"
[[ ! -L "$output_path" ]] || fail "Report output must not be a symlink"
complete=true
[[ "$scanned_count" == "$all_object_count" && "$lfs_missing_count" == 0 && "$binary_count" == 0 ]] || complete=false
nda_coverage="generic-markers-only"
[[ -n "$denylist" ]] && nda_coverage="custom-denylist-configured"
temp="$(mktemp "$output_dir/.history-audit.XXXXXX")"
branch="$(git -C "$ROOT" branch --show-current)"
[[ -n "$branch" ]] || branch="(detached)"
jq -n \
  --arg repository "$(basename "$ROOT")" \
  --arg branch "$branch" \
  --arg head "$(git -C "$ROOT" rev-parse HEAD)" \
  --arg generated_at "$(date -u +'%Y-%m-%dT%H:%M:%SZ')" \
  --arg nda_coverage "$nda_coverage" --arg denylist_hash "$denylist_hash" \
  --arg lfs_status "$lfs_status" \
  --argjson complete "$complete" --argjson all_objects "$all_object_count" \
  --argjson scanned "$scanned_count" --argjson reachable "$reachable_object_count" \
  --argjson commits "$commit_count" --argjson refs_count "$ref_count" --argjson refs "$refs_json" \
  --argjson generic "$generic_count" --argjson binary "$binary_count" --argjson secrets "$secret_count" --argjson custom "$custom_count" \
  --argjson denylist_count "$denylist_count" --argjson lfs_pointers "$lfs_pointer_count" \
  --argjson lfs_scanned "$lfs_scanned_count" --argjson lfs_missing "$lfs_missing_count" \
  --argjson findings "$findings_json" \
  '{schema_version:1,generated_at:$generated_at,repository:{name:$repository,branch:$branch,head:$head},coverage:{object_database:"all objects present in this clone, including unreachable objects",all_object_count:$all_objects,scanned_object_count:$scanned,reachable_object_count:$reachable,commit_count:$commits,ref_count:$refs_count,refs:$refs,lfs:{status:$lfs_status,pointer_count:$lfs_pointers,scanned_count:$lfs_scanned,missing_count:$lfs_missing},nda_specific_coverage:$nda_coverage,denylist_sha256:(if $denylist_hash=="" then null else $denylist_hash end),denylist_pattern_count:$denylist_count},summary:{complete:$complete,generic_marker_objects:$generic,binary_review_required_objects:$binary,credential_pattern_objects:$secrets,custom_pattern_objects:$custom},findings:$findings}' > "$temp"
mv -f -- "$temp" "$output_path"
printf '[history-audit] report=%s objects=%s/%s refs=%s commits=%s generic-markers=%s credential-patterns=%s custom-patterns=%s lfs=%s nda-coverage=%s complete=%s\n' "$output" "$scanned_count" "$all_object_count" "$ref_count" "$commit_count" "$generic_count" "$secret_count" "$custom_count" "$lfs_status" "$nda_coverage" "$complete"
if [[ "$strict" == true && ( "$secret_count" -gt 0 || "$custom_count" -gt 0 || "$complete" != true ) ]]; then exit 1; fi
