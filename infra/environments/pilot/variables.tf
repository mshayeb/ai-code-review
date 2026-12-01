variable "project_id" { type = string }
variable "billing_account" { type = string }
variable "evidence_bucket_name" { type = string }
variable "github_owner_id" { type = string }
variable "github_repository_id" { type = string }
variable "github_workflow_ref" { type = string }

variable "region" {
  type    = string
  default = "us-central1"
}

variable "review_invokers" {
  type    = set(string)
  default = []
}

variable "images" {
  type    = map(string)
  default = {}

  validation {
    condition = length(var.images) == 0 || (
      toset(keys(var.images)) == toset(["api", "orchestrator", "verifier"]) &&
      alltrue([for image in values(var.images) : can(regex("@sha256:[a-f0-9]{64}$", image))])
    )
    error_message = "Provide all three immutable image references, or an empty map for setup without workloads."
  }
}

variable "budget_usd" {
  type    = number
  default = 75
}

variable "retention_days" {
  type    = number
  default = 30
}

variable "monthly_deep_runs" {
  type    = number
  default = 20
}

variable "monthly_hosted_calls" {
  type    = number
  default = 25
}
