terraform {
  required_version = ">= 1.6"
  backend "gcs" {}
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.27"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

data "google_project" "pilot" {}

resource "google_project_service" "api" {
  for_each = toset([
    "artifactregistry.googleapis.com", "billingbudgets.googleapis.com",
    "cloudtasks.googleapis.com", "firestore.googleapis.com",
    "iam.googleapis.com", "iamcredentials.googleapis.com",
    "run.googleapis.com", "secretmanager.googleapis.com", "sts.googleapis.com"
  ])
  service            = each.key
  disable_on_destroy = false
}

resource "google_service_account" "identity" {
  for_each   = toset(["api", "orchestrator", "verifier", "tasks", "github"])
  account_id = "review-${each.key}"
  depends_on = [google_project_service.api]
}

resource "google_artifact_registry_repository" "images" {
  location      = var.region
  repository_id = "review"
  format        = "DOCKER"
  depends_on    = [google_project_service.api]
}

resource "google_firestore_database" "runs" {
  name            = "review"
  location_id     = var.region
  type            = "FIRESTORE_NATIVE"
  deletion_policy = "ABANDON"
  depends_on      = [google_project_service.api]
}

resource "google_storage_bucket" "evidence" {
  name                        = var.evidence_bucket_name
  location                    = var.region
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  lifecycle_rule {
    action {
      type = "Delete"
    }
    condition {
      age = var.retention_days
    }
  }
}

resource "google_cloud_tasks_queue" "review" {
  name       = "review"
  location   = var.region
  depends_on = [google_project_service.api]

  rate_limits {
    max_concurrent_dispatches = 5
    max_dispatches_per_second = 5
  }

  retry_config {
    max_attempts = 8
    min_backoff  = "5s"
    max_backoff  = "300s"
  }
}

resource "google_secret_manager_secret" "credential" {
  for_each  = toset(["github-reporting", "github-patching", "hosted-ai"])
  secret_id = "review-${each.key}"

  replication {
    auto {}
  }

  depends_on = [google_project_service.api]
}

resource "google_secret_manager_secret_iam_member" "orchestrator" {
  for_each  = google_secret_manager_secret.credential
  secret_id = each.value.id
  role      = "roles/secretmanager.secretAccessor"
  member    = google_service_account.identity["orchestrator"].member
}

locals {
  project_grants = {
    api_state          = ["api", "roles/datastore.user"]
    orchestrator_state = ["orchestrator", "roles/datastore.user"]
  }
}

resource "google_project_iam_member" "runtime" {
  for_each = local.project_grants
  project  = var.project_id
  role     = each.value[1]
  member   = google_service_account.identity[each.value[0]].member
}

resource "google_cloud_tasks_queue_iam_member" "enqueue" {
  for_each = toset(["api", "orchestrator"])
  name     = google_cloud_tasks_queue.review.name
  location = var.region
  role     = "roles/cloudtasks.enqueuer"
  member   = google_service_account.identity[each.key].member
}

resource "google_service_account_iam_member" "task_dispatch" {
  for_each           = toset(["api", "orchestrator"])
  service_account_id = google_service_account.identity["tasks"].name
  role               = "roles/iam.serviceAccountUser"
  member             = google_service_account.identity[each.key].member
}

resource "google_storage_bucket_iam_member" "orchestrator" {
  bucket = google_storage_bucket.evidence.name
  role   = "roles/storage.objectUser"
  member = google_service_account.identity["orchestrator"].member
}

resource "google_service_account_iam_member" "sign_evidence" {
  service_account_id = google_service_account.identity["orchestrator"].name
  role               = "roles/iam.serviceAccountTokenCreator"
  member             = google_service_account.identity["orchestrator"].member
}

resource "google_billing_budget" "pilot" {
  billing_account = var.billing_account
  display_name    = "Review pilot - ${var.project_id}"

  budget_filter {
    projects = [data.google_project.pilot.id]
  }

  amount {
    specified_amount {
      currency_code = "USD"
      units         = tostring(var.budget_usd)
    }
  }

  dynamic "threshold_rules" {
    for_each = toset([0.5, 0.8, 1])
    content {
      threshold_percent = threshold_rules.value
    }
  }

  depends_on = [google_project_service.api]
}
