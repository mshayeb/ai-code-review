# Pilot implementation backlog

| Order | Task | Effort | Acceptance |
|---|---|---:|---|
| 1 | Select private pilot repository, named maintainers, canonical CI suite and one critical invariant | 1 day | Sample PR links an issue with testable acceptance criteria |
| 2 | Validate and apply Terraform in a disposable GCP project | 2–3 days | Foundation applies with an empty image map and workload identities are provisioned |
| 3 | Build metadata-only Actions intake, CLI, review API, orchestrator-side GitHub App context fetcher and durable state | 3–4 days | PR events, manual dispatch and CLI resolve the intended SHA and issue context |
| 4 | Implement test-first orchestration and Check publication | 2–3 days | Passing, failing, absent and stale CI results appear in GitHub and CLI |
| 5 | Build pinned verifier image, model profile and evidence handoff | 2–3 days | Known-valid model, counterexample, unsupported profile and timeout report distinctly |
| 6 | Add opt-in hosted review and maintainer-authorized candidate fixes | 3–4 days | Provider failures preserve test evidence. A permitted patch opens one tested draft PR |
| 7 | Exercise reliability and run the advisory pilot | 1–2 days setup | Duplicate delivery, new heads, unauthorized forks, inaccessible issues and exhausted quotas are covered |

Estimate **14–20 engineer-days**, plus two calendar weeks of advisory observation. Terraform requires an existing billed project and the application image digests. Build the application images during tasks 3–6 before bringing up the full environment. At the start of task 7, apply with all three image digests and test authenticated queue delivery, allowed and denied GitHub federation, and a real run from each entry point. Use a separate existing registry or the foundation setup with an empty image map described in the infrastructure guide to break that dependency.

## Pilot acceptance fixtures

| Scenario | Required observation |
|---|---|
| CI succeeds on a synthetic merge commit while the request targets the PR head | Dispatch the suite for the requested revision and publish its tested SHA |
| An issue gains an acceptance criterion after a green review | Manual rerun captures the update and identifies the new criterion as unverified until evidence is available |
| The ordinary intake identity requests a fix | Reject the request before provider use or branch creation |
| Delivery repeats after draft creation or a paid call times out | Reconcile the existing draft or usage reservation and prevent duplicate side effects |
| A passing model omits behavior changed by the PR | Report the model result and identify the gap in implementation coverage |
| The final hosted-call slot is claimed concurrently by two runs | At most one call starts and both runs retain their test evidence |
| Manual ref review names a merge commit | Report its first parent as the default base and honor an explicit base override |
| A maintainer requests a fix after a failed suite | Report the candidate SHA and rerun outcome. Open a draft only after a passing rerun |
| Hosted review and patch generation occur on one run | Record two billable operations. Replayed deliveries consume no additional reservation |
