# GitHub code review pilot

This repository contains the design, implementation backlog, and Terraform starter for a tests-first code review service on Google Cloud. The planned pilot supports automatic pull request reviews and on-demand reviews through GitHub Actions or a CLI. The review API, workflows, CLI, and verifier are tracked in the implementation backlog.

## Find what you need

| I want to… | Start here |
| --- | --- |
| Understand the pilot and its estimated cost | [Pilot plan and budget](PLAN.md#initial-cost-in-usd) |
| See how GitHub Actions, the CLI, and Google Cloud fit together | [Architecture diagram](ARCHITECTURE.md#review-architecture) |
| Understand which commits, issues, and tests a review covers | [Intake and state](ARCHITECTURE.md#intake-and-state) |
| Compare tests, formal verification, and AI review | [Evidence stages](ARCHITECTURE.md#evidence-stages) |
| Follow a finding through to a human-reviewed patch | [AI and follow-up](ARCHITECTURE.md#ai-and-follow-up) |
| Pick an implementation task or check acceptance criteria | [Implementation backlog](TASKS.md) · [Acceptance scenarios](TASKS.md#pilot-acceptance-fixtures) |
| Prepare a Google Cloud project | [Terraform setup guide](infra/README.md) · [Example pilot inputs](infra/environments/pilot/terraform.tfvars.example) |
| Decide whether to expand the pilot | [Pilot exit decision](PLAN.md#pilot-exit-decision) |

## How a review works

1. A PR event or manual request identifies the repository, revision, and relevant issues.
2. The service reuses matching trusted CI evidence or runs the canonical suite. The report identifies the tested commit and flags issue criteria that still need evidence.
3. A requested deep review runs a bounded TLA+/TLC model check after tests pass. An opt-in AI review sends approved context to the configured provider.
4. A maintainer can request one candidate fix. A passing rerun on the candidate commit opens a draft PR for human review.

## Infrastructure files

- [Remote state bootstrap](infra/bootstrap/main.tf) creates the versioned Terraform state bucket.
- [Pilot infrastructure](infra/environments/pilot/main.tf) defines the task queue, database, evidence storage, credentials, IAM, and budget alerts.
- [Cloud Run workloads](infra/environments/pilot/workloads.tf) defines the review API, orchestrator, and verifier job.
- [GitHub federation](infra/environments/pilot/github.tf) configures the trusted workflow identity and exposes deployment outputs.
- [Pilot variables](infra/environments/pilot/variables.tf) lists configuration inputs and defaults.
