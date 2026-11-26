variable "project_id" {
  type = string
}

variable "name_prefix" {
  type = string
}

variable "raw_bucket_name" {
  type = string
}

variable "raw_dataset_id" {
  type = string
}

variable "staging_dataset_id" {
  type = string
}

variable "marts_dataset_id" {
  type = string
}

resource "google_service_account" "loader" {
  project      = var.project_id
  account_id   = "${var.name_prefix}-loader"
  display_name = "Taxi platform: GCS -> BigQuery raw loader"
}

resource "google_service_account" "dbt" {
  project      = var.project_id
  account_id   = "${var.name_prefix}-dbt"
  display_name = "Taxi platform: dbt transform runner"
}

# Loader can write to the raw landing bucket and the raw BigQuery dataset —
# nothing else. A compromised or misconfigured loader credential can't
# touch staging/marts.
resource "google_storage_bucket_iam_member" "loader_bucket_writer" {
  bucket = var.raw_bucket_name
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${google_service_account.loader.email}"
}

resource "google_bigquery_dataset_iam_member" "loader_raw_editor" {
  project    = var.project_id
  dataset_id = var.raw_dataset_id
  role       = "roles/bigquery.dataEditor"
  member     = "serviceAccount:${google_service_account.loader.email}"
}

resource "google_project_iam_member" "loader_job_user" {
  project = var.project_id
  role    = "roles/bigquery.jobUser"
  member  = "serviceAccount:${google_service_account.loader.email}"
}

# dbt can read raw and write staging/marts — it is never granted write
# access to the raw dataset, since dbt should never be able to mutate the
# append-only landing layer it's supposed to be transforming from.
resource "google_bigquery_dataset_iam_member" "dbt_raw_viewer" {
  project    = var.project_id
  dataset_id = var.raw_dataset_id
  role       = "roles/bigquery.dataViewer"
  member     = "serviceAccount:${google_service_account.dbt.email}"
}

resource "google_bigquery_dataset_iam_member" "dbt_staging_editor" {
  project    = var.project_id
  dataset_id = var.staging_dataset_id
  role       = "roles/bigquery.dataEditor"
  member     = "serviceAccount:${google_service_account.dbt.email}"
}

resource "google_bigquery_dataset_iam_member" "dbt_marts_editor" {
  project    = var.project_id
  dataset_id = var.marts_dataset_id
  role       = "roles/bigquery.dataEditor"
  member     = "serviceAccount:${google_service_account.dbt.email}"
}

resource "google_project_iam_member" "dbt_job_user" {
  project = var.project_id
  role    = "roles/bigquery.jobUser"
  member  = "serviceAccount:${google_service_account.dbt.email}"
}
