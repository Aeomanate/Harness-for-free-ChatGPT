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
  if (config.schema_version !== 1 || !config.push || config.push.mode !== "fast" ||
      typeof config.push.include_report !== "boolean") {
    fail("Invalid config schema; persistent push defaults must be fast with a boolean report flag");
  }
  if (!(config.request === null ||
      (config.request && typeof config.request === "object" && !Array.isArray(config.request)))) {
    fail("request must be null or an object");
  }
  let mode = config.push.mode;
  let includeReport = config.push.include_report;
  let checkoutSha = context.sha;
  if (config.request !== null) {
    const request = config.request;
    if (!["full", "snapshot"].includes(request.mode)) fail("One-shot request mode must be full or snapshot");
    if (request.include_report !== undefined && typeof request.include_report !== "boolean") {
      fail("request.include_report must be boolean when supplied");
    }
    mode = request.mode;
    includeReport = request.include_report === true;
    if (mode === "full" && includeReport) fail("Optional reports is available only in snapshot mode");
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
    includeReport = false;
    core.info("[ci-config] ready-for-review event selects full validation");
  } else if (context.eventName === "workflow_dispatch") {
    const inputs = context.payload.inputs || {};
    if (inputs.mode) mode = inputs.mode;
    if (inputs.include_report !== undefined && inputs.include_report !== "") {
      if (![true, false, "true", "false"].includes(inputs.include_report)) {
        fail("Dispatch include_report must be boolean");
      }
      includeReport = inputs.include_report === true || inputs.include_report === "true";
    }
  }
  if (!["fast", "full", "snapshot"].includes(mode)) fail("Unsupported mode: " + mode);
  if (mode !== "snapshot" && includeReport) fail("Optional reports is available only in snapshot mode");
  core.setOutput("mode", mode);
  core.setOutput("include_report", String(includeReport));
  core.setOutput("checkout_sha", checkoutSha);
  core.info("[ci-config] event=" + context.eventName + " mode=" + mode +
    " include_report=" + includeReport);
};
