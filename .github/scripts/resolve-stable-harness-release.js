'use strict';
const STABLE_RELEASE_TAG = /^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.0$/;
const COMMIT_SHA = /^[0-9a-f]{40}$/;
const POLICY_MARKER_PATH = 'tools/harness/core/consumer-pin-policy.json';
function validateStableHarnessRelease(release, commit) {
  if (!release || release.draft || release.prerelease) throw new Error('Latest Harness release must be published and non-prerelease');
  const version = String(release.tag_name || '');
  if (!STABLE_RELEASE_TAG.test(version)) throw new Error('Latest Harness release has an invalid stable version tag: ' + (version || '(missing)'));
  const sha = String(commit?.sha || '');
  if (!COMMIT_SHA.test(sha)) throw new Error('Latest stable Harness release does not resolve to a full commit SHA');
  return { version, sha };
}
async function resolvePolicyActivation({ github, owner, repo, ref }) {
  try {
    const response = await github.rest.repos.getContent({ owner, repo, path: POLICY_MARKER_PATH, ref });
    const file = response?.data;
    if (!file || file.type !== 'file' || file.encoding !== 'base64' || typeof file.content !== 'string') {
      throw new Error('Stable consumer policy marker is missing valid file content');
    }
    let marker;
    try {
      marker = JSON.parse(Buffer.from(file.content, 'base64').toString('utf8'));
    } catch (error) {
      throw new Error('Stable consumer policy marker is invalid JSON: ' + error.message);
    }
    if (marker.schema_version !== 1 || marker.policy !== 'stable-release' || marker.active !== true) {
      throw new Error('Stable consumer policy marker has an unsupported schema or policy');
    }
    return true;
  } catch (error) {
    const status = Number(error?.status || error?.statusCode || error?.response?.status || 0);
    if (status === 404) return false;
    throw error;
  }
}
async function resolveConsumerHarnessBaseline({ github }) {
  const stable = await resolveLatestStableHarnessRelease({ github });
  if (stable.policyActive) {
    return { ...stable, channel: 'stable', stableVersion: stable.version, stableSha: stable.sha };
  }
  if (!github?.rest?.git?.getRef) throw new Error('GitHub git ref lookup method is required for the legacy dev baseline');
  const response = await github.rest.git.getRef({
    owner: 'Aeomanate',
    repo: 'Harness-for-free-ChatGPT',
    ref: 'heads/dev',
  });
  const devSha = String(response?.data?.object?.sha || '');
  if (!COMMIT_SHA.test(devSha)) throw new Error('Current Harness dev ref does not resolve to a full commit SHA');
  return {
    version: 'legacy-dev',
    sha: devSha,
    policyActive: false,
    channel: 'dev',
    stableVersion: stable.version,
    stableSha: stable.sha,
  };
}
async function resolveLatestStableHarnessRelease({ github }) {
  if (!github?.rest?.repos?.getLatestRelease || !github?.rest?.repos?.getCommit || !github?.rest?.repos?.getContent) {
    throw new Error('GitHub release, commit and content lookup methods are required');
  }
  const owner = 'Aeomanate', repo = 'Harness-for-free-ChatGPT';
  const response = await github.rest.repos.getLatestRelease({ owner, repo });
  const release = response?.data;
  if (!release?.tag_name) throw new Error('Latest stable Harness release metadata is missing its tag');
  const commitResponse = await github.rest.repos.getCommit({ owner, repo, ref: release.tag_name });
  const resolved = validateStableHarnessRelease(release, commitResponse?.data);
  const policyActive = await resolvePolicyActivation({ github, owner, repo, ref: release.tag_name });
  return { ...resolved, policyActive };
}
module.exports = { POLICY_MARKER_PATH, validateStableHarnessRelease, resolvePolicyActivation, resolveLatestStableHarnessRelease, resolveConsumerHarnessBaseline };
