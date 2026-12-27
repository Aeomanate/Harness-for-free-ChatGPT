function routeConsumerCi({ eventName, ref, defaultBranch, associatedPullRequest = false }) {
  if (eventName === 'schedule') {
    return { run: true, scanOnly: true, message: '[harness-ci] scheduled scan checks current Harness dev and stale PRs only' };
  }

  if (eventName !== 'push') {
    return { run: true, scanOnly: false, message: '[harness-ci] validate pull-request event' };
  }

  const branch = String(ref || '').replace(/^refs\/heads\//, '');
  if (branch === 'dev') {
    return { run: true, scanOnly: true, message: '[harness-ci] dev push runs current-dev freshness and stale-PR scans only' };
  }

  if (defaultBranch && branch === defaultBranch) {
    return { run: false, scanOnly: false, message: '[harness-ci] skip protected default-branch push; its PR candidate was validated before merge' };
  }

  if (associatedPullRequest) {
    return { run: false, scanOnly: false, message: '[harness-ci] skip duplicate push checks; pull-request event owns validation' };
  }

  return { run: true, scanOnly: false, message: '[harness-ci] validate standalone feature-branch push' };
}

module.exports = { routeConsumerCi };
