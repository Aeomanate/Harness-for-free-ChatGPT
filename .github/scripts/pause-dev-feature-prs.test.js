const test = require("node:test");
const assert = require("node:assert/strict");
const { pauseDevFeaturePullRequests } = require("./pause-dev-feature-prs.js");

function fixture(status, pullRequests = []) {
  const calls = { list: 0, converted: [], logs: [] };
  const github = {
    rest: {
      git: {
        getRef: async ({ ref }) => ({
          data: { object: { sha: ref === "heads/main" ? "main-sha" : "dev-sha" } }
        })
      },
      repos: {
        compareCommits: async ({ base, head }) => {
          assert.equal(base, "main-sha");
          assert.equal(head, "dev-sha");
          return { data: { status } };
        }
      },
      pulls: { list: async () => ({ data: pullRequests }) }
    },
    paginate: async () => {
      calls.list += 1;
      return pullRequests;
    },
    graphql: async (_query, args) => {
      calls.converted.push(args.pullRequestId);
      return {};
    }
  };
  const core = {
    info: (message) => calls.logs.push(message),
    warning: (message) => calls.logs.push(message)
  };
  return { github, context: { repo: { owner: "Aeomanate", repo: "Harness-for-free-ChatGPT" } }, core, calls };
}

test("does not pause PRs after main-to-dev synchronization", async () => {
  const f = fixture("ahead", [{ number: 1, draft: false }]);
  const result = await pauseDevFeaturePullRequests(f);
  assert.deepEqual(result, { synchronized: true, paused: [] });
  assert.equal(f.calls.list, 0);
  assert.deepEqual(f.calls.converted, []);
});

test("pauses ready feature PRs but preserves the exact sync PR and existing drafts", async () => {
  const prs = [
    { number: 10, node_id: "sync", draft: false, head: { ref: "main", sha: "main-sha", repo: { full_name: "Aeomanate/Harness-for-free-ChatGPT" } } },
    { number: 11, node_id: "fork-main", draft: false, head: { ref: "main", sha: "fork-sha", repo: { full_name: "someone/fork" } } },
    { number: 12, node_id: "feature", draft: false, head: { ref: "feature/x", sha: "feature-sha", repo: { full_name: "Aeomanate/Harness-for-free-ChatGPT" } } },
    { number: 13, node_id: "draft", draft: true, head: { ref: "feature/y", sha: "draft-sha", repo: { full_name: "Aeomanate/Harness-for-free-ChatGPT" } } }
  ];
  const f = fixture("behind", prs);
  const result = await pauseDevFeaturePullRequests(f);
  assert.deepEqual(result, { synchronized: false, paused: [11, 12] });
  assert.deepEqual(f.calls.converted, ["fork-main", "feature"]);
});

test("pauses ready feature PRs when main and dev have diverged", async () => {
  const f = fixture("diverged", [{ number: 21, node_id: "feature", draft: false, head: { ref: "feature/z" } }]);
  const result = await pauseDevFeaturePullRequests(f);
  assert.deepEqual(result.paused, [21]);
});

test("fails closed on an unknown comparison status", async () => {
  const f = fixture("unknown");
  await assert.rejects(() => pauseDevFeaturePullRequests(f), /unexpected main\/dev comparison status/);
});
