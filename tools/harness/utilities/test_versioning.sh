#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/harness-versioning.XXXXXX")"
trap 'rm -rf -- "$TMP"' EXIT
fail() { printf '[version-test] ERROR: %s\n' "$*" >&2; exit 1; }
log() { printf '[version-test] %s\n' "$*"; }
remote="$TMP/remote.git"
repo="$TMP/repo"
mock_bin="$TMP/bin"
mock_releases="$TMP/releases"
mkdir -p "$mock_bin" "$mock_releases"
cat > "$mock_bin/gh" <<'MOCK'
#!/usr/bin/env bash
set -Eeuo pipefail
if [[ "$1" == pr && "$2" == list ]]; then
  if [[ " $* " == *" --base main "* ]]; then
    cat "$MOCK_GH_PROMOTION_DATA"
  else
    node -e "const fs=require('node:fs');const p=process.env.MOCK_GH_PR_DATA;const rows=fs.existsSync(p)?fs.readFileSync(p,'utf8').split('\\n').filter(Boolean).map(JSON.parse):[];process.stdout.write(JSON.stringify(rows));"
  fi
  exit 0
fi
[[ "$1" == release ]] || exit 2
case "$2" in
  list)
    node -e "const fs=require('node:fs');const d=process.env.MOCK_GH_DIR;const rows=fs.readdirSync(d).filter(n=>!n.endsWith('.notes')).map(tagName=>({tagName,isPrerelease:fs.readFileSync(d+'/'+tagName,'utf8').trim()==='true'}));process.stdout.write(JSON.stringify(rows));"
    ;;
  view)
    tag="$3"
    file="$MOCK_GH_DIR/$tag"
    [[ -f "$file" ]] || exit 1
    if [[ " $* " == *" --template "* ]]; then
      printf '%s %s' "$tag" "$(cat "$file")"
    elif [[ " $* " == *" --jq "* ]]; then
      cat "$file.notes"
    else
      exit 2
    fi
    ;;
  edit)
    tag="$3"
    file="$MOCK_GH_DIR/$tag"
    [[ -f "$file" ]] || exit 1
    notes=''
    previous=''
    for arg in "$@"; do
      if [[ "$previous" == --notes ]]; then notes="$arg"; fi
      previous="$arg"
    done
    printf '%s\n' "$notes" > "$file.notes"
    printf '%s\n' "$tag" >> "$MOCK_GH_EDIT_LOG"
    ;;
  create)
    tag="$3"
    file="$MOCK_GH_DIR/$tag"
    [[ ! -f "$file" ]] || exit 2
    prerelease=false
    notes=''
    previous=''
    for arg in "$@"; do
      [[ "$arg" != --prerelease ]] || prerelease=true
      if [[ "$previous" == --notes ]]; then notes="$arg"; fi
      previous="$arg"
    done
    printf '%s\n' "$prerelease" > "$file"
    printf '%s\n' "$notes" > "$file.notes"
    printf '[mock-gh] create %s prerelease=%s\n' "$tag" "$prerelease"
    ;;
  *) exit 2 ;;
esac
MOCK
chmod +x "$mock_bin/gh"
export PATH="$mock_bin:$PATH"
export MOCK_GH_DIR="$mock_releases"
export MOCK_GH_PR_DATA="$TMP/merged-prs.jsonl"
export MOCK_GH_PROMOTION_DATA="$TMP/promotions.json"
export MOCK_GH_EDIT_LOG="$TMP/release-edits.log"
: > "$MOCK_GH_PR_DATA"
printf '%s\n' '[]' > "$MOCK_GH_PROMOTION_DATA"
: > "$MOCK_GH_EDIT_LOG"
export GH_TOKEN="test-token"
export GITHUB_REPOSITORY="example/harness"
git init --bare --quiet "$remote"
git init --quiet --initial-branch=main "$repo"
git -C "$repo" config user.name 'Harness Version Test'
git -C "$repo" config user.email 'harness-version-test@example.invalid'
printf 'initial integration\n' > "$repo/README.md"
git -C "$repo" add README.md
git -C "$repo" commit -qm 'Initial integration baseline'
initial_sha="$(git -C "$repo" rev-parse HEAD)"
git -C "$repo" tag -a 1.0 "$initial_sha" -m 'Initial integration release'
git -C "$repo" remote add origin "$remote"
git -C "$repo" push -q -u origin main --tags
printf '1.4\n' > "$repo/VERSION"
printf 'baseline\n' > "$repo/README.md"
git -C "$repo" add VERSION README.md
git -C "$repo" commit -qm 'Versioned baseline metadata'
baseline_sha="$(git -C "$repo" rev-parse HEAD)"
git -C "$repo" push -q origin main
git -C "$repo" branch dev
git -C "$repo" push -q origin dev
branch_state() { git --git-dir="$remote" for-each-ref --format='%(refname) %(objectname)' refs/heads | LC_ALL=C sort; }
publish() {
  local branch="$1" merge_sha="$2" repository="${3:-$GITHUB_REPOSITORY}" before after status=0
  before="$(branch_state)"
  GITHUB_REF="refs/heads/$branch" GITHUB_SHA="$merge_sha" GITHUB_REPOSITORY="$repository" bash "$SCRIPT_DIR/publish_version.sh" --root "$repo" --branch "$branch" --event-sha "$merge_sha" --baseline-sha "$baseline_sha" --initial-release-sha "$initial_sha" || status=$?
  after="$(branch_state)"
  [[ "$before" == "$after" ]] || fail "publisher modified protected branch refs during $branch publication"
  return "$status"
}
merge_feature() {
  local branch="$1" file="$2" content="$3" target="$4"
  git -C "$repo" fetch -q origin "$target"
  git -C "$repo" checkout -q "$target"
  git -C "$repo" reset --hard -q "origin/$target"
  git -C "$repo" checkout -q -b "$branch" "$target"
  mkdir -p "$(dirname "$repo/$file")"
  printf '%s\n' "$content" > "$repo/$file"
  git -C "$repo" add "$file"
  git -C "$repo" commit -qm "Add $file"
  git -C "$repo" checkout -q "$target"
  git -C "$repo" merge --no-ff -qm "Merge $branch" "$branch"
  git -C "$repo" push -q origin "$target"
  local merge_sha
  merge_sha="$(git -C "$repo" rev-parse HEAD)"
  if [[ "$target" == dev ]]; then
    node -e "const fs=require('node:fs');const p=process.env.MOCK_GH_PR_DATA;const rows=fs.existsSync(p)?fs.readFileSync(p,'utf8').split('\\n').filter(Boolean):[];const n=rows.length+1;const sha=process.argv[1];const title=process.argv[2];const empty=String.fromCharCode(0x2014);const body='## Problem\\n\\nImplements '+title+'.\\n\\n## Impact\\n\\nImproves the Harness workflow.\\n\\n## Original task\\n\\n| Severity | Original tasks |\\n|---|---|\\n| **Substantial** | '+title+' |\\n| **Additive** | '+empty+' |\\n| **Fixes** | '+empty+' |\\n\\n## Release summary\\n\\nImplements '+title+' behavior.\\n\\n## Execution log\\n\\nThis execution log records the implementation and validation work performed for this PR.\\n\\n- Internal step for '+title+'.';const pr={number:n,title,author:{login:'test-author'},url:'https://github.com/example/harness/pull/'+n,baseRefName:'dev',mergedAt:'2026-12-26T10:00:00Z',mergeCommit:{oid:sha},body};fs.appendFileSync(p,JSON.stringify(pr)+'\\n');" "$merge_sha" "$branch"
  fi
  printf '%s' "$merge_sha"
}
write_promotion_table() {
  local merge_sha
  merge_sha="$(git -C "$repo" rev-parse HEAD)"
  node -e "const fs=require('node:fs');const prs=fs.readFileSync(process.env.MOCK_GH_PR_DATA,'utf8').split('\\n').filter(Boolean).map(JSON.parse);const mergeSha=process.argv[process.argv.length-1];const selected=process.argv.slice(1,-1).map(Number);const rows=selected.map(number=>{const pr=prs.find(item=>item.number===number);if(!pr)throw new Error('missing fixture PR #'+number);const problem=(pr.body.split('## Problem\\n\\n')[1]||pr.title).split('\\n\\n')[0];const changeSummary=(pr.body.split('## Release summary\\n\\n')[1]||'').split('\\n\\n')[0]||pr.title;return '| [#'+number+']('+pr.url+') | '+problem+' | '+changeSummary.replace(/^[-*] /,'')+' |';});const promotions=JSON.parse(fs.readFileSync(process.env.MOCK_GH_PROMOTION_DATA,'utf8'));const table=['| PR | Problem | Change |','|---|---|---|',...rows].join('\\n');promotions.push({number:1000+promotions.length,baseRefName:'main',headRefName:'dev',mergeCommit:{oid:mergeSha},mergedAt:new Date(Date.UTC(2026,11,26+promotions.length,10,0,0)).toISOString(),body:'## Original task\\n\\n### Changes included in this development release\\n\\n'+table});fs.writeFileSync(process.env.MOCK_GH_PROMOTION_DATA,JSON.stringify(promotions));" "$@" "$merge_sha"
}
assert_tag() {
  local tag="$1" expected="$2" actual
  actual="$(git --git-dir="$remote" rev-parse "refs/tags/$tag^{commit}")"
  [[ "$actual" == "$expected" ]] || fail "$tag points to $actual; expected $expected"
  log "verified tag $tag -> $expected"
}
assert_release() {
  local tag="$1" expected="$2" actual
  actual="$(cat "$mock_releases/$tag" 2>/dev/null || true)"
  [[ "$actual" == "$expected" ]] || fail "GitHub Release $tag prerelease=$actual; expected $expected"
  log "verified GitHub Release $tag prerelease=$expected"
}
assert_release_notes() {
  local tag="$1" expected="$2"
  grep -Fq -- "$expected" "$mock_releases/$tag.notes" || fail "GitHub Release $tag notes do not contain: $expected"
  log "verified GitHub Release $tag notes contain expected PR summary"
}
log 'every dev merge publishes a mid-working tag and GitHub pre-release, but never the stable baseline'
merge_one="$(merge_feature feature/one .github/workflows/publish-version.yml 'name: test publisher' dev)"
publish dev "$merge_one"
assert_tag 1.0 "$initial_sha"
assert_tag 1.4.1-dev "$merge_one"
if git --git-dir="$remote" show-ref --verify --quiet refs/tags/1.4.0; then fail 'dev event unexpectedly published baseline tag 1.4.0'; fi
assert_release 1.4.1-dev true
assert_release_notes 1.4.1-dev 'Implements feature/one behavior.'
assert_release_notes 1.4.1-dev '@test-author'
assert_release_notes 1.4.1-dev '| PR | Severity | Problem | Change | Author |'
log 'second dev merge advances D and publishes its own pre-release immediately'
merge_two="$(merge_feature feature/two two.txt two dev)"
publish dev "$merge_two"
assert_tag 1.4.2-dev "$merge_two"
assert_release 1.4.2-dev true
assert_release_notes 1.4.2-dev 'Implements feature/two behavior.'
if git --git-dir="$remote" show-ref --verify --quiet refs/tags/1.4.0; then fail 'dev event unexpectedly published baseline tag 1.4.0'; fi
log 'dev-to-main promotion publishes the stable release and verifies existing dev pre-releases'
git -C "$repo" fetch -q origin main dev
git -C "$repo" checkout -q main
git -C "$repo" reset --hard -q origin/main
git -C "$repo" merge --no-ff -qm 'Promote dev release' origin/dev
git -C "$repo" push -q origin main
main_merge="$(git -C "$repo" rev-parse HEAD)"
write_promotion_table 1 2
publish main "$main_merge"
assert_tag 1.4.0 "$baseline_sha"
assert_tag 1.5.0 "$main_merge"
assert_tag 1.4.1-dev "$merge_one"
assert_tag 1.4.2-dev "$merge_two"
assert_release 1.5.0 false
assert_release_notes 1.5.0 'Implements feature/one behavior.'
assert_release_notes 1.5.0 '@test-author'
assert_release_notes 1.5.0 '| PR | Severity | Problem | Change | Author |'
assert_release_notes 1.5.0 'Implements feature/two behavior.'
assert_release 1.4.1-dev true
assert_release 1.4.2-dev true
log 'main publication is idempotent and does not create branch commits'
publish main "$main_merge"
assert_release 1.5.0 false
assert_release_notes 1.5.0 'Implements feature/one behavior.'
log 'main-only merges do not publish stable releases or repeat an earlier dev batch'
git -C "$repo" fetch -q origin main
git -C "$repo" checkout -q main
git -C "$repo" reset --hard -q origin/main
git -C "$repo" checkout -q -b feature/main-only-fix
printf 'main-only maintenance fix\\n' > "$repo/main-only-fix.txt"
git -C "$repo" add main-only-fix.txt
git -C "$repo" commit -q -m 'Main-only maintenance fix'
git -C "$repo" checkout -q main
git -C "$repo" merge --no-ff -qm 'Merge main-only maintenance fix' feature/main-only-fix
git -C "$repo" push -q origin main
main_only_merge="$(git -C "$repo" rev-parse HEAD)"
node -e "const fs=require('node:fs');const p=process.env.MOCK_GH_PROMOTION_DATA;const rows=JSON.parse(fs.readFileSync(p,'utf8'));rows.push({number:1999,baseRefName:'main',headRefName:'feature/main-only-fix',mergeCommit:{oid:process.argv[1]},mergedAt:'2026-12-26T11:00:00Z',body:'Main-only maintenance fix.'});fs.writeFileSync(p,JSON.stringify(rows));" "$main_only_merge"
publish main "$main_only_merge"
if git --git-dir="$remote" show-ref --verify --quiet refs/tags/1.6.0; then fail 'non-dev main merge unexpectedly published a stable tag'; fi
git -C "$repo" tag -a 1.6.0 "$main_only_merge" -m 'Historical main-only release fixture'
git -C "$repo" push -q origin refs/tags/1.6.0
printf 'false\\n' > "$mock_releases/1.6.0"
printf '<!-- harness-release-notes:v5;source=table -->\\n## Changes included in this stable release\\n\\n| PR | Severity | Problem | Change | Author |\\n|---|---|---|---|---|\\n| [#1](https://github.com/example/harness/pull/1) | Substantial | repeated old row | repeated old row | @test-author |\\n' > "$mock_releases/1.6.0.notes"
publish main "$main_only_merge" "Aeomanate/Harness-for-free-ChatGPT"
assert_release_notes 1.6.0 'No new development PRs were promoted since the preceding stable release.'
if grep -Fq '[#1]' "$mock_releases/1.6.0.notes"; then fail 'historical stable backfill repeated a PR already included in 1.5.0'; fi
log 'main-to-dev synchronization resets D without creating a release tag'
git -C "$repo" fetch -q origin main dev
git -C "$repo" checkout -q dev
git -C "$repo" reset --hard -q origin/dev
git -C "$repo" merge --no-ff -qm 'Synchronize main release into dev' origin/main
git -C "$repo" push -q origin dev
sync_merge="$(git -C "$repo" rev-parse HEAD)"
publish dev "$sync_merge"
if git --git-dir="$remote" show-ref --verify --quiet refs/tags/1.5.0-dev; then fail 'main-to-dev sync unexpectedly created a dev tag'; fi
log 'next dev merge starts the new D counter at 1'
merge_three="$(merge_feature feature/three three.txt three dev)"
publish dev "$merge_three"
assert_tag 1.6.1-dev "$merge_three"
assert_release 1.6.1-dev true
assert_release_notes 1.6.1-dev 'Implements feature/three behavior.'
log 'main accepts an integrated feature source outside dev first-parent history'
git -C "$repo" fetch -q origin main dev
git -C "$repo" checkout -q dev
git -C "$repo" reset --hard -q origin/dev
git -C "$repo" checkout -q -b feature/integrated-main-source
printf 'integrated feature source\\n' > "$repo/integrated-source.txt"
git -C "$repo" add integrated-source.txt
git -C "$repo" commit -qm 'Add already-integrated feature source'
integrated_source="$(git -C "$repo" rev-parse HEAD)"
git -C "$repo" checkout -q dev
git -C "$repo" merge --no-ff -qm 'Merge feature source into dev' "$integrated_source"
git -C "$repo" push -q origin dev
integrated_dev_merge="$(git -C "$repo" rev-parse HEAD)"
node -e "const fs=require('node:fs');const p=process.env.MOCK_GH_PR_DATA;const rows=fs.readFileSync(p,'utf8').split('\\n').filter(Boolean);const n=rows.length+1;const sha=process.argv[1];const empty=String.fromCharCode(0x2014);const pr={number:n,title:'Integrated feature source',author:{login:'test-author'},url:'https://github.com/example/harness/pull/'+n,baseRefName:'dev',mergedAt:'2026-12-26T10:10:00Z',mergeCommit:{oid:sha},body:'## Problem\\n\\nIntegrates the feature source into development.\\n\\n## Impact\\n\\nKeeps dev and stable histories aligned.\\n\\n## Original task\\n\\n| Severity | Original tasks |\\n|---|---|\\n| **Substantial** | '+empty+' |\\n| **Additive** | Exercise integrated-source acceptance. |\\n| **Fixes** | '+empty+' |\\n\\n## Release summary\\n\\nIntegrates the feature source into development.\\n\\n## Execution log\\n\\nThis execution log records the implementation and validation work performed for this PR.\\n\\n- Internal integration step.'};fs.appendFileSync(p,JSON.stringify(pr)+'\\n');" "$integrated_dev_merge"
publish dev "$integrated_dev_merge"
assert_tag 1.6.2-dev "$integrated_dev_merge"
git -C "$repo" checkout -q main
git -C "$repo" reset --hard -q origin/main
git -C "$repo" merge --no-ff -qm 'Merge integrated feature source into main' "$integrated_source"
git -C "$repo" push -q origin main
integrated_main_merge="$(git -C "$repo" rev-parse HEAD)"
write_promotion_table 3 4
node -e "const fs=require('node:fs');const p=process.env.MOCK_GH_PROMOTION_DATA;const rows=JSON.parse(fs.readFileSync(p,'utf8'));const last=rows[rows.length-1];last.headRefName='release/harness-1.6.1-stable-promotion';rows.push({number:last.number+1,baseRefName:'main',headRefName:'dev',mergeCommit:last.mergeCommit,mergedAt:last.mergedAt,body:'Duplicate promotion alias for the same merge.'});fs.writeFileSync(p,JSON.stringify(rows));"
publish main "$integrated_main_merge"
assert_tag 1.7.0 "$integrated_main_merge"
assert_release 1.7.0 false
assert_release_notes 1.7.0 'Implements feature/three behavior.'
assert_release_notes 1.7.0 'Integrates the feature source into development.'
[[ "$(grep -F -o '[#3]' "$mock_releases/1.7.0.notes" | wc -l)" -eq 1 ]] || fail 'stable backfill did not deduplicate a repeated PR identity within the release'
log 'historical backfill skips pre-feature stable releases without inventing PR rows'
legacy_tree="$(git -C "$repo" rev-parse "$baseline_sha^{tree}")"
legacy_merge="$(printf 'Pre-feature stable release fixture\n' | git -C "$repo" -c user.name='Harness Version Test' -c user.email='harness-version-test@example.invalid' commit-tree "$legacy_tree" -p "$baseline_sha" -p "$initial_sha")"
git -C "$repo" tag -a 1.3.0 "$legacy_merge" -m 'Pre-feature stable fixture'
git -C "$repo" push -q origin refs/tags/1.3.0
printf 'false\n' > "$mock_releases/1.3.0"
printf 'legacy pre-feature description\n' > "$mock_releases/1.3.0.notes"
log 'historical backfill updates only release notes and is idempotent'
printf '<!-- harness-release-notes:v5;source=table -->\n## Changes included in this stable release\n\n| PR | Severity | Problem | Change | Author |\n|---|---|---|---|---|\n| [#3](https://github.com/example/harness/pull/3) | Substantial | stale duplicate | stale row | @test-author |\n| [#4](https://github.com/example/harness/pull/4) | Additive | valid row | valid row | @test-author |\n| [#3](https://github.com/example/harness/pull/3) | Substantial | stale duplicate | stale row | @test-author |\n' > "$mock_releases/1.7.0.notes"
printf '<!-- harness-release-notes:v2;source=legacy -->\nlegacy development description\n' > "$mock_releases/1.6.2-dev.notes"
tags_before="$(git --git-dir="$remote" for-each-ref --format='%(refname) %(objectname)' refs/tags | LC_ALL=C sort)"
edits_before="$(wc -l < "$MOCK_GH_EDIT_LOG")"
publish main "$integrated_main_merge" "Aeomanate/Harness-for-free-ChatGPT"
edits_after="$(wc -l < "$MOCK_GH_EDIT_LOG")"
[[ "$edits_after" -eq "$((edits_before + 3))" ]] || fail "historical backfill edit count=$edits_after; expected $((edits_before + 3))"
[[ "$(cat "$mock_releases/1.3.0.notes")" == 'legacy pre-feature description' ]] || fail 'unreconstructable pre-feature release description was overwritten'
assert_release 1.7.0 false
assert_release_notes 1.7.0 '<!-- harness-release-notes:v5;source=table -->'
assert_release_notes 1.7.0 '| PR | Severity | Problem | Change | Author |'
[[ "$(grep -F -o '[#3]' "$mock_releases/1.7.0.notes" | wc -l)" -eq 1 ]] || fail 'v5 historical backfill retained a duplicate PR row'
for tag in 1.4.1-dev 1.4.2-dev 1.6.1-dev 1.6.2-dev; do
  assert_release_notes "$tag" '| PR | Severity | Problem | Change | Author |'
done
assert_release_notes 1.6.1-dev 'Implements feature/three behavior.'
assert_release_notes 1.6.2-dev '<!-- harness-release-notes:v5;source=table -->'
assert_release_notes 1.6.2-dev 'Integrates the feature source into development.'
tags_after="$(git --git-dir="$remote" for-each-ref --format='%(refname) %(objectname)' refs/tags | LC_ALL=C sort)"
[[ "$tags_before" == "$tags_after" ]] || fail 'historical backfill changed immutable tag refs'
publish main "$integrated_main_merge" "Aeomanate/Harness-for-free-ChatGPT"
[[ "$(wc -l < "$MOCK_GH_EDIT_LOG")" -eq "$edits_after" ]] || fail 'historical backfill edited an already-current release a second time'
log 'historical backfill fails closed when merged PR author metadata is missing'
cp "$MOCK_GH_PR_DATA" "$TMP/merged-prs.good"
printf 'legacy description without author metadata\n' > "$mock_releases/1.7.0.notes"
node -e "const fs=require('node:fs');const p=process.env.MOCK_GH_PR_DATA;const rows=fs.readFileSync(p,'utf8').split('\\n').filter(Boolean).map(JSON.parse);rows.find(r=>r.title==='feature/three').author=null;fs.writeFileSync(p,rows.map(r=>JSON.stringify(r)).join('\\n')+'\\n');"
edits_before="$(wc -l < "$MOCK_GH_EDIT_LOG")"
if publish main "$integrated_main_merge" "Aeomanate/Harness-for-free-ChatGPT" >/dev/null 2>&1; then fail 'historical backfill accepted missing PR author metadata'; fi
[[ "$(cat "$mock_releases/1.7.0.notes")" == 'legacy description without author metadata' ]] || fail 'failed historical backfill changed the existing release body'
[[ "$(wc -l < "$MOCK_GH_EDIT_LOG")" -eq "$edits_before" ]] || fail 'failed historical backfill attempted a release edit'
mv "$TMP/merged-prs.good" "$MOCK_GH_PR_DATA"
assert_release 1.7.0 false
assert_release 1.6.2-dev true
log 'main-to-dev synchronization resets legacy D; preserve existing tag ownership when a candidate collides'
git -C "$repo" fetch -q origin main dev
git -C "$repo" checkout -q dev
git -C "$repo" reset --hard -q origin/dev
git -C "$repo" merge --no-ff -qm 'Synchronize main hotfix into dev' origin/main
git -C "$repo" push -q origin dev
sync_merge_two="$(git -C "$repo" rev-parse HEAD)"
publish dev "$sync_merge_two"
if git --git-dir="$remote" show-ref --verify --quiet refs/tags/1.7.0-dev; then fail 'main-to-dev sync unexpectedly created a dev tag'; fi
post_sync_one="$(merge_feature feature/post-sync-one post-one.txt one dev)"
post_sync_two="$(merge_feature feature/post-sync-two post-two.txt two dev)"
git -C "$repo" tag -a 1.7.1-dev "$post_sync_two" -m 'Preserved legacy D assignment'
git -C "$repo" push -q origin refs/tags/1.7.1-dev
publish dev "$post_sync_two"
assert_tag 1.7.1-dev "$post_sync_two"
assert_tag 1.7.2-dev "$post_sync_one"
assert_release 1.7.1-dev true
assert_release 1.7.2-dev true
log 'direct non-merge commits do not advance D'
git -C "$repo" fetch -q origin dev
git -C "$repo" checkout -q dev
git -C "$repo" reset --hard -q origin/dev
printf 'direct\n' > "$repo/direct.txt"
git -C "$repo" add direct.txt
git -C "$repo" commit -qm 'Direct change is not a merge'
git -C "$repo" push -q origin dev
publish dev "$(git -C "$repo" rev-parse HEAD)"
if git --git-dir="$remote" show-ref --verify --quiet refs/tags/1.7.3-dev; then fail 'direct commit unexpectedly advanced D'; fi
log 'duplicate dev event reuses the exact tag and release'
publish dev "$merge_three"
assert_release 1.7.1-dev true
log 'missing merged PR metadata fails before publishing a development tag'
missing_merge="$(merge_feature feature/missing-pr missing.txt missing dev)"
cp "$MOCK_GH_PR_DATA" "$TMP/merged-prs.backup"
: > "$MOCK_GH_PR_DATA"
if publish dev "$missing_merge"; then fail 'missing merged PR metadata unexpectedly published'; fi
mv "$TMP/merged-prs.backup" "$MOCK_GH_PR_DATA"
if git --git-dir="$remote" show-ref --verify --quiet refs/tags/1.7.3-dev; then fail 'missing PR metadata unexpectedly left a development tag'; fi
log 'manual VERSION edits remain forbidden'
git -C "$repo" fetch -q origin dev
base_sha="$(git -C "$repo" rev-parse origin/dev)"
printf '1.5\n' > "$repo/VERSION"
git -C "$repo" add VERSION
git -C "$repo" commit -qm 'Manual baseline change'
head_sha="$(git -C "$repo" rev-parse HEAD)"
if bash "$SCRIPT_DIR/check_version_bump.sh" --root "$repo" --base-sha "$base_sha" --head-sha "$head_sha" >/dev/null 2>&1; then fail 'manual VERSION change unexpectedly passed'; fi
log 'immutable release tag movement is rejected'
wrong_target="$main_merge"
git -C "$repo" tag -f 1.7.2-dev "$wrong_target" >/dev/null
git -C "$repo" push -q --force origin refs/tags/1.7.2-dev
remote_moved="$(git --git-dir="$remote" rev-parse 'refs/tags/1.7.2-dev^{commit}')"
[[ "$remote_moved" == "$wrong_target" ]] || fail "test setup failed to move remote tag: $remote_moved"
if publish dev "$post_sync_one" >/dev/null 2>&1; then fail 'moved immutable tag 1.7.2-dev unexpectedly passed'; fi
log 'historical integration tag movement is rejected'
git -C "$repo" tag -f 1.0 "$main_merge" >/dev/null
git -C "$repo" push -q --force origin refs/tags/1.0
if publish dev "$merge_three" >/dev/null 2>&1; then fail 'moved historical tag 1.0 unexpectedly passed'; fi
git -C "$repo" push -q origin :refs/tags/1.0
if publish dev "$merge_three" >/dev/null 2>&1; then fail 'missing historical tag 1.0 unexpectedly passed'; fi
log 'an unintegrated main source is rejected without publishing its stable tag'
git -C "$repo" fetch -q origin main
git -C "$repo" checkout -q main
git -C "$repo" reset --hard -q origin/main
git -C "$repo" checkout -q -b feature/unintegrated-main-source
printf 'unintegrated\\n' > "$repo/unintegrated.txt"
git -C "$repo" add unintegrated.txt
git -C "$repo" commit -qm 'Add unintegrated main-only source'
unintegrated_source="$(git -C "$repo" rev-parse HEAD)"
git -C "$repo" checkout -q main
git -C "$repo" merge --no-ff -qm 'Merge unintegrated source into main' "$unintegrated_source"
git -C "$repo" push -q origin main
unintegrated_merge="$(git -C "$repo" rev-parse HEAD)"
node -e "const fs=require('node:fs');const p=process.env.MOCK_GH_PROMOTION_DATA;const rows=JSON.parse(fs.readFileSync(p,'utf8'));rows.push({number:2999,baseRefName:'main',headRefName:'dev',mergeCommit:{oid:process.argv[1]},mergedAt:'2026-12-26T12:00:00Z',body:'Unintegrated dev promotion fixture.'});fs.writeFileSync(p,JSON.stringify(rows));" "$unintegrated_merge"
if publish main "$unintegrated_merge" >/dev/null 2>&1; then fail 'unintegrated main source unexpectedly passed'; fi
if git --git-dir="$remote" show-ref --verify --quiet refs/tags/1.8.0; then fail 'unintegrated main source unexpectedly published stable tag 1.8.0'; fi
log 'PASS: merge-derived counters, ancestry validation, pre-release/stable channels, sync reset, idempotence, tag integrity and protected-branch immutability'