resource "google_cloud_run_v2_job" "verifier" {
  count               = length(var.images) == 0 ? 0 : 1
  name                = "review-verifier"
  location            = var.region
  deletion_protection = false
  depends_on          = [google_project_service.api]

  template {
    template {
      service_account = google_service_account.identity["verifier"].email
      timeout         = "1200s"
      max_retries     = 0

      containers {
        image = var.images["verifier"]
        resources {
          limits = {
            cpu    = "2"
            memory = "2Gi"
          }
        }
      }
    }
  }
}

resource "google_cloud_run_v2_job_iam_member" "start_verifier" {
  count    = length(var.images) == 0 ? 0 : 1
  location = var.region
  name     = google_cloud_run_v2_job.verifier[0].name
  role     = "roles/run.jobsExecutorWithOverrides"
  member   = google_service_account.identity["orchestrator"].member
}

locals {
  common_env = {
    GOOGLE_CLOUD_PROJECT     = var.project_id
    REVIEW_DATABASE          = google_firestore_database.runs.name
    REVIEW_TASK_QUEUE        = google_cloud_tasks_queue.review.id
    REVIEW_TASK_IDENTITY     = google_service_account.identity["tasks"].email
    REVIEW_REPOSITORY_ID     = var.github_repository_id
    REVIEW_MONTHLY_DEEP_RUNS = tostring(var.monthly_deep_runs)
    REVIEW_MONTHLY_AI_CALLS  = tostring(var.monthly_hosted_calls)
  }

  orchestrator_env = {
    REVIEW_EVIDENCE_BUCKET = google_storage_bucket.evidence.name
    REVIEW_VERIFIER_JOB    = try(google_cloud_run_v2_job.verifier[0].id, "")
  }
}

resource "google_cloud_run_v2_service" "orchestrator" {
  count               = length(var.images) == 0 ? 0 : 1
  name                = "review-orchestrator"
  location            = var.region
  ingress             = "INGRESS_TRAFFIC_INTERNAL_ONLY"
  deletion_protection = false

  template {
    service_account = google_service_account.identity["orchestrator"].email
    timeout         = "60s"

    scaling {
      max_instance_count = 3
    }

    containers {
      image = var.images["orchestrator"]
      dynamic "env" {
        for_each = merge(local.common_env, local.orchestrator_env)
        content {
          name  = env.key
          value = env.value
        }
      }
    }
  }
}

resource "google_cloud_run_v2_service" "api" {
  count               = length(var.images) == 0 ? 0 : 1
  name                = "review-api"
  location            = var.region
  deletion_protection = false

  template {
    service_account = google_service_account.identity["api"].email
    timeout         = "60s"

    scaling {
      max_instance_count = 3
    }

    containers {
      image = var.images["api"]
      dynamic "env" {
        for_each = merge(local.common_env, {
          REVIEW_ORCHESTRATOR_URL = google_cloud_run_v2_service.orchestrator[0].uri
        })
        content {
          name  = env.key
          value = env.value
        }
      }
    }
  }
}

resource "google_cloud_run_v2_service_iam_member" "dispatch" {
  count    = length(var.images) == 0 ? 0 : 1
  location = var.region
  name     = google_cloud_run_v2_service.orchestrator[0].name
  role     = "roles/run.invoker"
  member   = google_service_account.identity["tasks"].member
}

resource "google_cloud_run_v2_service_iam_member" "reviewers" {
  for_each = length(var.images) == 0 ? toset([]) : setunion(var.review_invokers, toset(["serviceAccount:review-github@${var.project_id}.iam.gserviceaccount.com"]))
  location = var.region
  name     = google_cloud_run_v2_service.api[0].name
  role     = "roles/run.invoker"
  member   = each.value

  depends_on = [google_service_account.identity]
}
