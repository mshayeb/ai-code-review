resource "google_iam_workload_identity_pool" "github" {
  workload_identity_pool_id = "review-github"
  depends_on                = [google_project_service.api]
}

resource "google_iam_workload_identity_pool_provider" "github" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "github"

  attribute_mapping = {
    "google.subject"          = "assertion.sub"
    "attribute.repository_id" = "assertion.repository_id"
  }

  attribute_condition = join(" && ", [
    "assertion.repository_owner_id == ${jsonencode(var.github_owner_id)}",
    "assertion.repository_id == ${jsonencode(var.github_repository_id)}",
    "assertion.workflow_ref == ${jsonencode(var.github_workflow_ref)}",
    "assertion.event_name in ['pull_request_target', 'workflow_dispatch']"
  ])

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account_iam_member" "github" {
  service_account_id = google_service_account.identity["github"].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository_id/${var.github_repository_id}"
}

output "api_url" {
  value = try(google_cloud_run_v2_service.api[0].uri, null)
}

output "github_identity_provider" {
  value = google_iam_workload_identity_pool_provider.github.name
}

output "github_intake_identity" {
  value = google_service_account.identity["github"].email
}

output "evidence_bucket" {
  value = google_storage_bucket.evidence.name
}

output "image_repository" {
  value = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.images.repository_id}"
}
