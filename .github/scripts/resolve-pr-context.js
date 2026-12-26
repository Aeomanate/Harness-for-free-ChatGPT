'use strict';

async function resolvePrContext({ github, context, core, runnerTemp, writeFileSync }) {
  const write = writeFileSync || require('node:fs').writeFileSync;
  const { owner, repo } = context.repo;
  let pr = context.payload.pull_request;
  const payloadNumber = Number(context.payload.number);
  if (!pr && Number.isInteger(payloadNumber) && payloadNumber > 0) {
    const response = await github.rest.pulls.get({
      owner,
      repo,
      pull_number: payloadNumber,
    });
    pr = response.data;
  }
  if (!pr && context.ref.startsWith('refs/heads/')) {
    const branch = context.ref.slice('refs/heads/'.length);
    const matches = await github.rest.pulls.list({
      owner,
      repo,
      state: 'open',
      head: owner + ':' + branch,
    });
    pr = matches.data[0];
  }
  if (!pr || pr.state === 'closed' || pr.merged === true) {
    core.info('[pr-context] no open PR is associated with this branch');
    core.setOutput('number', '');
    return null;
  }
  const bodyFile = runnerTemp + '/pr-body.md';
  write(bodyFile, pr.body || '', 'utf8');
  core.setOutput('number', String(pr.number));
  core.setOutput('base_sha', pr.base.sha);
  core.setOutput('base_ref', pr.base.ref);
  core.setOutput('head_sha', pr.head.sha);
  core.setOutput('head_ref', pr.head.ref);
  core.setOutput('draft', String(pr.draft));
  core.setOutput('body_file', bodyFile);
  return pr;
}

module.exports = { resolvePrContext };
