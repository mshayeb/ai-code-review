# Review architecture

```mermaid
flowchart LR
  G[GitHub Actions] --> A[Cloud Run API]
  C[CLI] --> A
  A --> F[Firestore]
  A --> Q[Cloud Tasks]
  Q --> O[Cloud Run orchestrator]
  O --> F
  O --> G
  O --> J[Cloud Run verifier job]
  O --> P[Approved AI adapter]
  J --> S[Cloud Storage evidence]
  O --> S
  O --> H[GitHub Checks and draft PRs]
```

## Intake and state

- A metadata-only trusted workflow runs on PR open, reopen, and synchronize, plus manual dispatch. Authenticate through GitHub OIDC and GCP Workload Identity Federation. The workflow submits identifiers and never executes PR code.
- The CLI uses a Google IAM identity token. Support `review start --repo OWNER/REPO --pr N` or `--ref REF`, repeated `--issue N`, and `--mode tests|deep|ai`. Expose `review status RUN_ID --json` and `review fix RUN_ID`. The API provides POST /runs, GET /runs/{id}, and POST /runs/{id}/fix.
- Authorize the caller and repository before collecting data. The API records the authorized request and queues it. The orchestrator uses the reporting GitHub App to resolve immutable base and head commits, read the diff and PR description, and collect linked and explicitly requested same-repository issues. Record inaccessible references. Treat all retrieved content as untrusted data.
- For automatic PR events, include the head SHA from the event. Mark the run superseded if the PR has moved before context collection. For a ref-only request, review the named commit against its first parent by default, or accept an explicit comparison ref through `--base REF` or the manual workflow input. Resolve both ends once and record them. Use an empty tree for a root commit. Report the comparison range alongside the tested head.
- Snapshot linked issue IDs, update timestamps and the acceptance criteria used for this run. A manual rerun refreshes issue context even when the code SHA is unchanged. Mark each criterion as exercised, failed or unverified, with a test identifier for every evidence-backed claim.
- Store repository and commit IDs, trigger, mode, run state, test evidence, issue coverage, stage results, and publication IDs in Firestore. Deduplicate automatic runs by repository, PR, head SHA, and mode. Explicit reruns carry a separate idempotency key. Persist dispatch intent before scheduling and reconcile unfinished work. Use short, retryable polling tasks for external jobs. Treat a changed PR head as stale before publication or patching.

## Evidence stages

| Mode | Sequence | Output |
|---|---|---|
| tests | Map issue criteria to tests and collect trusted CI | Suite, commit, conclusion, coverage gaps |
| deep | Test, then run the configured formal verifier when tests pass | Model version, configuration, bounds, result or counterexample |
| ai | Test, then send approved context to an enabled adapter | Findings with evidence pointers and metered usage |

Record both the PR head and the revision actually checked out by CI. A synthetic merge commit and a PR head have different identities. Reuse CI only when trusted workflow provenance, suite configuration and tested revision match the request. For dispatched workflows, bind the run ID and checkout SHA through the trusted workflow before accepting its conclusion. Otherwise dispatch the default-branch test workflow with the resolved SHA. Use a fresh GitHub-hosted runner, read-only checkout credentials with persistence disabled, and no cloud or provider secrets. Test failures report immediately and skip optional stages. A test infrastructure failure, missing evidence, unsupported verification profile and a verifier timeout each receive a distinct outcome.

Start formal verification with one maintainer-owned TLA+/TLC model and a pinned verifier image. Record the invariant and how it relates to code in the diff. A result applies to the explored model and bounds. Cap each job at 20 minutes and use short-lived, object-specific input and output URLs. Keep the verifier identity free of GitHub, AI, and bucket-wide permissions. Store authorized evidence for 30 days.

## AI and follow-up

The versioned provider contract accepts approved diff fragments, issue criteria, test evidence and a usage limit. Return structured findings with file locations, explanations, evidence references and usage. Pilot one approved Codex adapter. Claude and on-premises agents can implement the same contract. Evaluate AGY after confirming its endpoint and terms. Apply repository and file allowlists before transfer. Limit review to defensive findings and remediation.

Publish one Check per run on the exact SHA. Show state, evidence, linked issue coverage and findings in GitHub and the CLI. A maintainer can authorize one candidate patch per run. Validate changed paths, protect workflow and infrastructure files, apply the patch to a bot branch based on the reviewed SHA, rerun the canonical suite at the candidate SHA, and open a draft PR after it passes. When a maintainer requests a fix for failing tests, attach the original failure and the passing rerun to the draft. If tests still fail or the rerun is inconclusive, publish the result and return control to the maintainer. Use a separate credential for branch and draft PR writes. Branch protection controls merge.

Reserve deep runs and hosted calls transactionally before dispatch. Pause optional stages when limits are reached. Monitor queue age, stage duration, errors and spending without logging source or prompts.

## Authorization and recovery

Cloud Run invoker access admits both automated and human requests. Grant fix permission separately to named maintainer identities. Derive the actor from verified credentials. Treat the shared workflow identity as an intake caller. Verify the source head again before creating a bot branch, and open its draft PR against the reviewed source branch. For a detached ref, require the maintainer to select a writable target branch at that SHA.

Reserve usage per run, operation and billable attempt. A review and a later patch request each consume a hosted call. Duplicate deliveries reuse the existing reservation for the same attempt. Use the run ID for the candidate branch name and publication lookup. After a timeout, reconcile existing check runs, branches and draft PRs before retrying writes. If a hosted call has an unknown billing outcome, keep its reservation and require reconciliation before another paid attempt.
