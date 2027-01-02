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

[[ "${1:-}" != "--self-test" ]] || { echo "Use test_preflight_receipt.sh for regression tests"; exit 0; }
[[ "$#" == 4 && "$1" == "--manifest" && "$3" == "--output" ]] || fail "Usage: record_preflight_receipt.sh --manifest MANIFEST.json --output RECEIPT.json"
manifest="$2"
output="$4"
[[ -f "$manifest" && -r "$manifest" ]] || fail "Manifest is missing or unreadable: $manifest"
command -v jq >/dev/null 2>&1 || fail "Required tool missing: jq"
command -v sha256sum >/dev/null 2>&1 || fail "Required tool missing: sha256sum"
command -v realpath >/dev/null 2>&1 || fail "Required tool missing: realpath"
jq -e '.schema_version == 1 and (.revision | type == "string" and test("^[0-9a-f]{40}$")) and (.sources | type == "array")' "$manifest" >/dev/null || fail "Invalid receipt manifest"

if git -C "$ROOT" rev-parse --verify HEAD >/dev/null 2>&1; then
  current_sha="$(git -C "$ROOT" rev-parse HEAD)"
  branch="$(git -C "$ROOT" branch --show-current)"
  [[ -n "$branch" ]] || branch="(detached)"
else
  snapshot_manifest="$ROOT/_snapshot_manifest.json"
  [[ -f "$snapshot_manifest" && ! -L "$snapshot_manifest" ]] || fail "Git metadata and installed snapshot manifest are both unavailable: $ROOT"
  jq -e '.schema_version == 1 and (.repository | type == "string" and contains("/")) and (.commit | type == "string" and test("^[0-9a-f]{40}$")) and (.tree | type == "string" and test("^[0-9a-f]{40}$")) and ((.ref // .requested_ref) | type == "string" and length > 0)' "$snapshot_manifest" >/dev/null || fail "Invalid installed snapshot manifest: $snapshot_manifest"
  current_sha="$(jq -r '.commit' "$snapshot_manifest")"
  branch="$(jq -r '.ref // .requested_ref' "$snapshot_manifest")"
fi
repo_name="$(basename "$ROOT")"
expected_revision="$(jq -r '.revision' "$manifest")"
invocation_id="$(jq -r '.invocation_id // empty' "$manifest")"
[[ -z "$invocation_id" || "$invocation_id" =~ ^[a-f0-9]{32}$ ]] || fail "Invalid preflight invocation ID"
revision_status="current"
failures=0
[[ "$expected_revision" == "$current_sha" ]] || { revision_status="stale"; failures=$((failures+1)); }

records_file="$(mktemp)"
trap 'rm -f -- "$records_file"' EXIT
count=0
required_count=0
opened_count=0
declare -A seen=()
while IFS= read -r entry; do
  id="$(jq -r '.id // empty' <<< "$entry")"
  [[ "$id" =~ ^[A-Za-z0-9][A-Za-z0-9._:-]{0,127}$ ]] || fail "Invalid source id"
  [[ -z "${seen[$id]+x}" ]] || fail "Duplicate source id: $id"
  seen[$id]=1
  jq -e '(.required | type == "boolean") and (.read_status == "opened" or .read_status == "not_opened") and (((.path | type == "string" and length > 0) and (.external_path == null or .external_path == "")) or ((.external_path | type == "string" and length > 0) and (.path == null or .path == "")))' <<< "$entry" >/dev/null || fail "Invalid source entry: $id"
  required="$(jq -r '.required' <<< "$entry")"
  read_status="$(jq -r '.read_status' <<< "$entry")"
  expected_hash="$(jq -r '.expected_sha256 // empty' <<< "$entry")"
  path="$(jq -r '.path // empty' <<< "$entry")"
  external_path="$(jq -r '.external_path // empty' <<< "$entry")"
  label="$(jq -r '.label // .id' <<< "$entry")"
  source_type="repository"
  status="opened"
  resolved=""
  actual_hash=""
  bytes=0

  if [[ -n "$path" ]]; then
    safe_relative "$path" || fail "Unsafe repository path for $id"
    candidate="$ROOT/$path"
    if [[ ! -e "$candidate" && ! -L "$candidate" ]]; then status="missing"
    elif [[ -L "$candidate" ]]; then status="inaccessible"
    else
      resolved="$(realpath -e -- "$candidate" 2>/dev/null || true)"
      if [[ -z "$resolved" || "$resolved" != "$ROOT/"* || ! -f "$resolved" || ! -r "$resolved" ]]; then status="inaccessible"; fi
    fi
  else
    source_type="external"
    [[ "$external_path" == /* && "$external_path" != *$'\n'* && "$external_path" != *$'\r'* ]] || fail "External path must be absolute for $id"
    if [[ ! -e "$external_path" && ! -L "$external_path" ]]; then status="missing"
    elif [[ -L "$external_path" ]]; then status="inaccessible"
    else
      resolved="$(realpath -e -- "$external_path" 2>/dev/null || true)"
      if [[ -z "$resolved" || ! -f "$resolved" || ! -r "$resolved" ]]; then status="inaccessible"; fi
    fi
  fi

  if [[ "$status" == "opened" ]]; then
    if [[ "$read_status" != "opened" ]]; then status="not_opened"
    elif [[ ! "$expected_hash" =~ ^[0-9a-f]{64}$ ]]; then status="unverified"
    else
      actual_hash="$(sha256sum -- "$resolved" | awk '{print $1}')"
      bytes="$(wc -c < "$resolved" | tr -d '[:space:]')"
      [[ "$actual_hash" == "$expected_hash" ]] || status="stale"
    fi
  fi

  count=$((count+1))
  if [[ "$required" == "true" ]]; then
    required_count=$((required_count+1))
    if [[ "$status" == "opened" ]]; then opened_count=$((opened_count+1)); else failures=$((failures+1)); fi
  fi
  if [[ "$source_type" == "repository" ]]; then
    jq -cn --arg id "$id" --arg label "$label" --arg path "$path" --arg status "$status" --arg sha "$actual_hash" --arg bytes "$bytes" --argjson required "$required" '{id:$id,label:$label,type:"repository",path:$path,required:$required,status:$status,sha256:(if $sha=="" then null else $sha end),bytes:($bytes|tonumber)}' >> "$records_file"
  else
    jq -cn --arg id "$id" --arg label "$label" --arg status "$status" --arg sha "$actual_hash" --arg bytes "$bytes" --argjson required "$required" '{id:$id,label:$label,type:"external",required:$required,status:$status,sha256:(if $sha=="" then null else $sha end),bytes:($bytes|tonumber)}' >> "$records_file"
  fi
done < <(jq -c '.sources[]' "$manifest")

safe_relative "$output" || fail "Receipt output must be repository-relative"
output_path="$ROOT/$output"
output_dir="$(dirname "$output_path")"
mkdir -p -- "$output_dir"
output_dir="$(realpath -e -- "$output_dir")"
[[ "$output_dir" == "$ROOT" || "$output_dir" == "$ROOT/"* ]] || fail "Receipt output escapes workspace"
[[ ! -L "$output_path" ]] || fail "Receipt output must not be a symlink"
sources_json="$(jq -s '.' "$records_file")"
complete=true
[[ "$failures" == 0 && "$revision_status" == "current" ]] || complete=false
manifest_hash="$(sha256sum -- "$manifest" | awk '{print $1}')"
temp="$(mktemp "$output_dir/.preflight-receipt.XXXXXX")"
jq -n \
  --arg repository "$repo_name" --arg branch "$branch" --arg revision "$current_sha" \
  --arg expected_revision "$expected_revision" --arg revision_status "$revision_status" --arg invocation_id "$invocation_id" \
  --arg generated_at "$(date -u +'%Y-%m-%dT%H:%M:%SZ')" --arg manifest_hash "$manifest_hash" \
  --argjson complete "$complete" --argjson count "$count" --argjson required_count "$required_count" \
  --argjson opened_count "$opened_count" --argjson sources "$sources_json" \
  '{schema_version:1,generated_at:$generated_at,repository:{name:$repository,branch:$branch,revision:$revision},manifest:{sha256:$manifest_hash,expected_revision:$expected_revision,revision_status:$revision_status,invocation_id:(if $invocation_id=="" then null else $invocation_id end)},summary:{complete:$complete,source_count:$count,required_count:$required_count,required_opened_count:$opened_count},sources:$sources}' > "$temp"
mv -f -- "$temp" "$output_path"
printf '[preflight] receipt=%s complete=%s required=%s opened=%s total=%s revision=%s\n' "$output" "$complete" "$required_count" "$opened_count" "$count" "$revision_status"
[[ "$complete" == true ]]
