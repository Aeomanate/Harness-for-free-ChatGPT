#!/usr/bin/env node
"use strict";
const fs = require("fs");
const path = require("path");
module.exports = async ({ github, context, core }) => {
  const fail = (message) => { throw new Error("[ci-config] " + message); };
  const configPath = ".github/ci-config.json";
  const absolutePath = path.join(process.env.GITHUB_WORKSPACE, configPath);
  let config;
  try { config = JSON.parse(fs.readFileSync(absolutePath, "utf8")); }
  catch (error) { fail("Cannot read " + configPath + ": " + error.message); }
  if (config.schema_version !== 1 || !config.push || config.push.mode !== "fast") {
    fail("Invalid config schema; persistent push defaults must be fast");
  }
  if (!(config.request === null ||
      (config.request && typeof config.request === "object" && !Array.isArray(config.request)))) {
    fail("request must be null or an object");
  }
  let mode = config.push.mode;
  let checkoutSha = context.sha;
  let changeSha = context.sha;
  if (config.request !== null) {
    const request = config.request;
    if (request.mode !== "snapshot") fail("One-shot requests may request snapshot only; full validation is ready-for-review only");
    if (request.change_sha !== undefined) {
      if (typeof request.change_sha !== "string" || !/^[0-9a-f]{40}$/.test(request.change_sha)) {
        fail("request.change_sha must be a full lowercase commit SHA when supplied");
      }
      changeSha = request.change_sha;
    }
    mode = request.mode;
    const prefix = "refs/heads/";
    if (!context.ref.startsWith(prefix)) fail("One-shot requests require a branch ref, got " + context.ref);
    const branch = context.ref.slice(prefix.length);
    const owner = context.repo.owner;
    const repo = context.repo.repo;
    const ref = await github.rest.git.getRef({ owner, repo, ref: "heads/" + branch });
    if (ref.data.object.sha !== context.sha) {
      fail("Stale run: branch head " + ref.data.object.sha + " differs from event SHA " + context.sha +
        "; a newer push must consume the request");
    }
    const file = await github.rest.repos.getContent({ owner, repo, path: configPath, ref: branch });
    if (Array.isArray(file.data) || !file.data.sha) fail("Cannot resolve the current config blob on " + branch);
    const cleared = { ...config, request: null };
    const content = Buffer.from(JSON.stringify(cleared, null, 2) + "\n", "utf8").toString("base64");
    const reset = await github.rest.repos.createOrUpdateFileContents({
      owner, repo, path: configPath, branch, sha: file.data.sha,
      message: "[CI request consumed] Reset one-shot CI request", content
    });
    const afterReset = await github.rest.git.getRef({ owner, repo, ref: "heads/" + branch });
    if (afterReset.data.object.sha !== reset.data.commit.sha) {
      fail("Branch advanced during request consumption; reset commit is not the current head. Re-arm the request if needed.");
    }
    checkoutSha = reset.data.commit.sha;
    core.info("[ci-config] consumed " + mode + " request; reset config in " + checkoutSha);
  } else if (context.eventName === "pull_request" && context.payload.action === "ready_for_review") {
    mode = "full";
    core.info("[ci-config] ready-for-review event selects full validation");
  } else if (context.eventName === "workflow_dispatch") {
    const inputs = context.payload.inputs || {};
    if (inputs.mode) mode = inputs.mode;
  }
  if (!["fast", "full", "snapshot"].includes(mode)) fail("Unsupported mode: " + mode);
  if (mode === "full" && !(context.eventName === "pull_request" && context.payload.action === "ready_for_review")) {
    fail("Full repository repetition validation is available only on the ready-for-review transition");
  }
  core.setOutput("mode", mode);
  core.setOutput("checkout_sha", checkoutSha);
  core.setOutput("change_sha", changeSha);
  core.info("[ci-config] event=" + context.eventName + " mode=" + mode +
    " checkout_sha=" + checkoutSha + " change_sha=" + changeSha);
};
