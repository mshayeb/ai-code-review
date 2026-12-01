# GitHub code review pilot

Pilot automatic PR reviews and on-demand reviews through GitHub Actions and the CLI for one private repository with trusted collaborators. Run in advisory mode for two calendar weeks and preserve human approval and branch protection. Gate external fork execution on maintainer authorization.

Use tests first. Reuse trusted CI for the exact revision and suite, or dispatch the canonical test workflow. Offer bounded formal verification and opt-in hosted AI review as additional modes. When tests fail, publish the failure immediately. A maintainer can use that evidence to request one AI candidate patch. A passing rerun on the candidate commit opens a draft PR for human review.

See [architecture](ARCHITECTURE.md), [implementation backlog](TASKS.md), and [Terraform setup](infra/README.md).

## Initial cost in USD

| Item | Pilot assumption | Monthly allowance |
|---|---|---:|
| GitHub Actions | Up to 1,000 hosted Linux minutes across 200 reviews | $0–$10 |
| Formal verification | 20 jobs, 20 minutes each, 2 vCPU and 2 GiB | ~$1 |
| GCP control plane, logs, images and evidence | Low volume, 30-day evidence retention | $5–$20 |
| Hosted AI | Up to 25 calls at an assumed $0.50–$1.50 each | $12.50–$37.50 |

Allow **$20–$75** for the first month. Cloud Run Jobs compute at Iowa list rates is approximately $0.96 before free-tier credits. The control-plane and AI figures are planning allowances. Confirm per-call cost before enabling hosted AI. Existing subscriptions and new on-premises hardware are excluded. Engineering effort is **14–20 engineer-days**, or **$16,800–$24,000** at an assumed $1,200 per day.

The Terraform budget alerts at 50%, 80%, and 100% cover the GCP project. Reconcile GitHub runner charges and provider usage separately against the combined $75 allowance. Count patch generation and billable retries toward the 25 hosted calls. Transactional application quotas separately limit deep runs and hosted calls. Measure actual usage, test reuse, latency, false positives, and accepted patches during the pilot.

[Cloud Run pricing](https://cloud.google.com/run/pricing) · [GitHub Actions pricing](https://docs.github.com/en/billing/reference/actions-runner-pricing) · [Firestore pricing](https://cloud.google.com/firestore/pricing) · [Cloud Storage pricing](https://cloud.google.com/storage/pricing) · [Artifact Registry pricing](https://cloud.google.com/artifact-registry/pricing)

## Pilot exit decision

At the end of two weeks, the repository maintainer and platform owner review the number of eligible PR revisions, completed reports, inconclusive runs, and independently confirmed findings. Report cost per completed review and the median time from submission to publication. Compare tests-only runs with existing CI and describe what each optional stage discovered beyond the tests.

Expand only after the acceptance scenarios in the backlog pass, every sampled report identifies its tested revision, and projected monthly spend fits the allowance. If evidence is sparse, continue advisory observation. To suspend the pilot, disable intake and optional-stage dispatch, cancel queued work, and preserve existing reports for their retention period.
