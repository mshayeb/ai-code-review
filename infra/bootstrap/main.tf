terraform {
  required_version = ">= 1.6"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.27"
    }
  }
}

variable "project_id" { type = string }
variable "state_bucket_name" { type = string }

provider "google" {
  project = var.project_id
}

resource "google_storage_bucket" "state" {
  name                        = var.state_bucket_name
  location                    = "US"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  versioning {
    enabled = true
  }

  lifecycle {
    prevent_destroy = true
  }
}

output "state_bucket" {
  value = google_storage_bucket.state.name
}
