'use strict';
const STABLE_RELEASE_TAG = /^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.0$/;
const COMMIT_SHA = /^[0-9a-f]{40}$/;
function validateStableHarnessRelease(release, commit) {
  if (!release || release.draft || release.prerelease) throw new Error('Latest Harness release must be published and non-prerelease');
  const version = String(release.tag_name || '');
  if (!STABLE_RELEASE_TAG.test(version)) throw new Error('Latest Harness release has an invalid stable version tag: ' + (version || '(missing)'));
  const sha = String(commit?.sha || '');
  if (!COMMIT_SHA.test(sha)) throw new Error('Latest stable Harness release does not resolve to a full commit SHA');
  return { version, sha };
}
async function resolveLatestStableHarnessRelease({ github }) {
  if (!github?.rest?.repos?.getLatestRelease || !github?.rest?.repos?.getCommit) throw new Error('GitHub release and commit lookup methods are required');
  const owner = 'Aeomanate', repo = 'Harness-for-free-ChatGPT';
  const response = await github.rest.repos.getLatestRelease({ owner, repo });
  const release = response?.data;
  if (!release?.tag_name) throw new Error('Latest stable Harness release metadata is missing its tag');
  const commitResponse = await github.rest.repos.getCommit({ owner, repo, ref: release.tag_name });
  return validateStableHarnessRelease(release, commitResponse?.data);
}
module.exports = { validateStableHarnessRelease, resolveLatestStableHarnessRelease };
