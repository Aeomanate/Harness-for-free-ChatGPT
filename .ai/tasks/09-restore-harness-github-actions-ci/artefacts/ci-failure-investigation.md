# CI restoration evidence and verification boundary

## Repository state inspected

- Main SHA: `a6b17eb9a8f6b75b52fc8b24a1faf7b8ccfbcf3a`.
- Workflow path: `.github/workflows/ci.yml`.
- Workflow ID: `446878357`; GitHub workflow state: `active`.
- Main branch protection: `protected=false`.
- Open PRs: #7 and #8; both are drafts.

## Representative workflow runs

| Run | Ref | Event | Head SHA | Jobs | Artifacts |
|---|---|---|---|---:|---:|
| [#49037564963](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49037564963) | main | push | `a6b17eb9a8f6b75b52fc8b24a1faf7b8ccfbcf3a` | 0 | 0 |
| [#49038528046](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49038528046) | PR #7 branch | push | `f3578e1a1136a35d8e2a6af8cd6c3cbd03817ff0` | 0 | 0 |
| [#49039157632](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49039157632) | PR #8 branch | push | `94237c1b0a029c3aa15b58ea88f7edc40f2b35db` | 0 | 0 |
| [#49039238396](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49039238396) | main | push | `a6b17eb9a8f6b75b52fc8b24a1faf7b8ccfbcf3a` | 0 | 0 |
| [#49039257858](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49039257858) | PR #8 follow-up branch | push | `674df30baafb1b04cf0af734c876fa5b12a40f81` | 0 | 0 |
| [#49044345854](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49044345854) | PR #9 branch | push | `6a4e3ab47ec87b22f23879a326f8707fc5781b83` | 0 | 0 |
| [#49044364552](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49044364552) | PR #9 branch | push | `03a8afcf57a3721e8621f3b20cf9a120db6979db` | 0 | 0 |

Additional inspected run #49039238396:
- Workflow run record exists and reports `conclusion=failure`.
- `created_at` and `run_started_at` are effectively immediate.
- Jobs endpoint: `total_count=0`.
- Artifacts endpoint: empty.
- Commit check-runs endpoint: `total_count=0`.

## What is confirmed

- GitHub creates push-triggered workflow run records.
- The workflow is reported as active.
- The inspected runs fail without exposing a scheduled job, job log or artifact.
- The current connector cannot retrieve the check-suite endpoint for detailed annotations; the attempted endpoint is rejected as unsupported.
- The existing CI workflow defines one job, `validate`, with `runs-on: ubuntu-latest`; the observed zero-job state is therefore not an ordinary failed step in that job.

## What is not confirmed

- Whether GitHub rejects the workflow before job creation.
- Whether an event/trigger evaluation issue prevents job creation.
- Whether repository Actions policy, runner allocation or a GitHub service-side failure is responsible.
- Whether a manual `workflow_dispatch` run schedules a job.
- Whether any hosted adapter or workflow step currently passes on the latest main.

Do not claim a root cause until the missing provider-side evidence is obtained.

## Verification evidence required

For each representative trigger, retain:
- Workflow run ID, event, ref and exact head SHA.
- Check-suite conclusion and annotations, where available.
- Job list, job conclusion and step-level logs.
- Exact workflow revision selected by GitHub.
- Expected fast/full routing and resulting adapter report.
- Artifact names and embedded snapshot manifest commit.

A successful workflow run with no expected job or missing required artifact is not acceptance.


## Confirmed YAML parse failure

- User-provided GitHub Actions UI diagnostic: **Invalid workflow file**; YAML syntax error on line 71 of `.github/workflows/ci.yml`.
- Line 71 is `- name: Fast gate 1: PR commit-message validation`. The unquoted colon followed by a space is invalid in this YAML plain scalar.
- The next step name, `Fast gate 2: PR body format validation`, has the same defect and must also be quoted.
- This explains why GitHub rejects the workflow before creating the `validate` job. The failure occurs while parsing workflow YAML, before either commit-message validation or PR-body validation can execute.
- Corrective change: quote both complete step-name values. No CI gate, condition, command or permission is changed.
- Remaining verification: GitHub must accept the corrected workflow, schedule the expected job and execute the workflow-definition validation step. A syntax correction alone is not hosted CI acceptance.
