'use strict';

function shouldRunValidation({ eventName, ref }) {
  if (eventName === 'push') {
    return ref !== 'refs/heads/main' && ref !== 'refs/heads/dev';
  }
  return eventName === 'pull_request';
}

module.exports = { shouldRunValidation };
