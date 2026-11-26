variable "project_id" {
  type = string
}

variable "name_prefix" {
  type = string
}

variable "region" {
  type = string
}

# Three datasets, matching the medallion split used elsewhere in this
# portfolio (see retail-lakehouse): raw (append-only, as-landed), staging
# and marts (both owned by dbt — Terraform only creates the datasets, dbt
# creates/manages the tables/views inside staging and marts).
resource "google_bigquery_dataset" "raw" {
  project     = var.project_id
  dataset_id  = replace("${var.name_prefix}_raw", "-", "_")
  location    = var.region
  description = "Raw, as-landed taxi trip data. Append-only — cleaning happens downstream in dbt staging models, never here."
}

resource "google_bigquery_dataset" "staging" {
  project     = var.project_id
  dataset_id  = replace("${var.name_prefix}_staging", "-", "_")
  location    = var.region
  description = "dbt staging models: cleaned, typed, de-duplicated. Managed by dbt, not hand-edited."
}

resource "google_bigquery_dataset" "marts" {
  project     = var.project_id
  dataset_id  = replace("${var.name_prefix}_marts", "-", "_")
  location    = var.region
  description = "dbt marts: dimensional model + daily aggregates. Managed by dbt, not hand-edited."
}

# Partitioned by pickup_datetime (day) and clustered by pickup_location_id —
# almost every query against raw trip data filters by date range and/or
# pickup zone, so this is what actually gets pruned/scanned less.
resource "google_bigquery_table" "raw_trips" {
  project    = var.project_id
  dataset_id = google_bigquery_dataset.raw.dataset_id
  table_id   = "yellow_tripdata"

  time_partitioning {
    type  = "DAY"
    field = "pickup_datetime"
  }

  clustering = ["pickup_location_id"]

  schema = jsonencode([
    { name = "vendor_id", type = "STRING", mode = "NULLABLE" },
    { name = "pickup_datetime", type = "TIMESTAMP", mode = "REQUIRED" },
    { name = "dropoff_datetime", type = "TIMESTAMP", mode = "NULLABLE" },
    { name = "passenger_count", type = "INT64", mode = "NULLABLE" },
    { name = "trip_distance", type = "FLOAT64", mode = "NULLABLE" },
    { name = "pickup_location_id", type = "INT64", mode = "NULLABLE" },
    { name = "dropoff_location_id", type = "INT64", mode = "NULLABLE" },
    { name = "payment_type", type = "STRING", mode = "NULLABLE" },
    { name = "fare_amount", type = "FLOAT64", mode = "NULLABLE" },
    { name = "tip_amount", type = "FLOAT64", mode = "NULLABLE" },
    { name = "total_amount", type = "FLOAT64", mode = "NULLABLE" },
  ])

  deletion_protection = false
}
