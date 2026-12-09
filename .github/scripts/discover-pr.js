'use strict';

const fs = require('fs');
const path = require('path');

module.exports = async ({ github, context, core }) => {
  const branch = context.ref.startsWith('refs/heads/')
    ? context.ref.slice('refs/heads/'.length)
    : context.ref;
  core.info('[ci] discover open PR for branch: ' + branch);

  const { data: pullRequests } = await github.rest.pulls.list({
    owner: context.repo.owner,
    repo: context.repo.repo,
    state: 'open',
    head: context.repo.owner + ':' + branch,
    per_page: 100,
  });

  const repository = context.repo.owner + '/' + context.repo.repo;
  const pullRequest = pullRequests.find(item =>
    item.head.ref === branch &&
    item.head.repo &&
    item.head.repo.full_name === repository
  );

  if (!pullRequest) {
    core.info('[ci] no open same-repository PR; repository checks only');
    core.setOutput('found', 'false');
    return;
  }

  const bodyPath = path.join(process.env.RUNNER_TEMP, 'pr-body.md');
  fs.writeFileSync(bodyPath, pullRequest.body || '', 'utf8');
  core.setOutput('found', 'true');
  core.setOutput('draft', String(pullRequest.draft));
  core.setOutput('base_sha', pullRequest.base.sha);
  core.info('[ci] PR #' + pullRequest.number +
    ': base=' + pullRequest.base.sha +
    ', head=' + pullRequest.head.sha);
};
