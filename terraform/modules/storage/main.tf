variable "project_id" {
  type = string
}

variable "name_prefix" {
  type = string
}

variable "region" {
  type = string
}

# Raw landing zone for ingestion jobs to drop files before they're loaded
# into BigQuery. 90-day lifecycle delete keeps storage cost bounded for a
# demo project — once something is in BigQuery's raw dataset it's the
# durable copy, this bucket doesn't need to be.
resource "google_storage_bucket" "raw_landing" {
  name                        = "${var.project_id}-${var.name_prefix}-raw"
  project                     = var.project_id
  location                    = var.region
  uniform_bucket_level_access = true
  force_destroy               = false

  lifecycle_rule {
    condition {
      age = 90
    }
    action {
      type = "Delete"
    }
  }
}
