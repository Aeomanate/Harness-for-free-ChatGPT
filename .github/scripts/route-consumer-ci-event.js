'use strict';

const { routeConsumerCi } = require('./route-consumer-ci.js');

async function routeConsumerCiEvent({ context, github, core }) {
  const ref = String(context.ref || '');
  const branchMatch = /^refs\/heads\/(.+)$/.exec(ref);
  const branch = branchMatch ? branchMatch[1] : '';
  const defaultBranch = context.payload && context.payload.repository
    ? context.payload.repository.default_branch
    : '';

  if (context.eventName === 'push' && !branch) {
    throw new Error('Push event did not provide a refs/heads branch.');
  }

  let associatedPullRequest = false;
  if (context.eventName === 'push' && branch !== 'dev' && (!defaultBranch || branch !== defaultBranch)) {
    const owner = context.repo.owner;
    const repository = owner + '/' + context.repo.repo;
    const { data: pullRequests } = await github.rest.pulls.list({
      owner,
      repo: context.repo.repo,
      state: 'open',
      head: owner + ':' + branch,
      per_page: 100,
    });
    associatedPullRequest = pullRequests.some((pr) =>
      pr.head.ref === branch &&
      pr.head.repo &&
      pr.head.repo.full_name === repository
    );
  }

  const route = routeConsumerCi({
    eventName: context.eventName,
    ref,
    defaultBranch,
    associatedPullRequest,
  });
  core.setOutput('run', String(route.run));
  core.setOutput('scan_only', String(route.scanOnly));
  core.info(route.message);
  return route;
}

module.exports = { routeConsumerCiEvent };
