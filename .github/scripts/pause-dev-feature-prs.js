async function pauseDevFeaturePullRequests({ github, context, core }) {
  const { owner, repo } = context.repo;
  const repository = `${owner}/${repo}`;
  const main = await github.rest.git.getRef({ owner, repo, ref: "heads/main" });
  const dev = await github.rest.git.getRef({ owner, repo, ref: "heads/dev" });
  const mainSha = main.data.object.sha;
  const devSha = dev.data.object.sha;
  const comparison = await github.rest.repos.compareCommits({
    owner,
    repo,
    base: mainSha,
    head: devSha
  });
  const status = comparison.data.status;

  if (status === "ahead" || status === "identical") {
    core.info(`[dev-sync-pause] main ${mainSha} is already contained in dev ${devSha}; no PRs need pausing`);
    return { synchronized: true, paused: [] };
  }
  if (status !== "behind" && status !== "diverged") {
    throw new Error(`[dev-sync-pause] unexpected main/dev comparison status: ${status}`);
  }

  core.warning(`[dev-sync-pause] main ${mainSha} is not contained in dev ${devSha}; pausing ready feature PRs until synchronization`);
  const pullRequests = await github.paginate(github.rest.pulls.list, {
    owner,
    repo,
    state: "open",
    base: "dev",
    per_page: 100
  });
  const paused = [];
  for (const pr of pullRequests) {
    const isExactSyncPr =
      pr.head.ref === "main" &&
      pr.head.repo?.full_name === repository &&
      pr.head.sha === mainSha;
    if (isExactSyncPr) {
      core.info(`[dev-sync-pause] leave exact main-to-dev synchronization PR #${pr.number} ready`);
      continue;
    }
    if (pr.draft) {
      core.info(`[dev-sync-pause] PR #${pr.number} is already draft`);
      continue;
    }
    await github.graphql(
      "mutation($pullRequestId: ID!) { convertPullRequestToDraft(input: { pullRequestId: $pullRequestId }) { pullRequest { number isDraft } } }",
      { pullRequestId: pr.node_id }
    );
    paused.push(pr.number);
    core.info(`[dev-sync-pause] returned feature PR #${pr.number} to draft`);
  }
  return { synchronized: false, paused };
}

module.exports = { pauseDevFeaturePullRequests };
