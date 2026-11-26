output "raw_bucket_name" {
  description = "GCS bucket for raw landed data"
  value       = module.storage.raw_bucket_name
}

output "raw_dataset_id" {
  description = "BigQuery dataset holding raw, as-landed tables"
  value       = module.bigquery.raw_dataset_id
}

output "staging_dataset_id" {
  description = "BigQuery dataset dbt writes staging models into"
  value       = module.bigquery.staging_dataset_id
}

output "marts_dataset_id" {
  description = "BigQuery dataset dbt writes mart models into"
  value       = module.bigquery.marts_dataset_id
}

output "loader_service_account_email" {
  description = "Service account for the GCS -> BigQuery raw ingestion job"
  value       = module.iam.loader_service_account_email
}

output "dbt_service_account_email" {
  description = "Service account dbt runs as (reads raw, writes staging/marts)"
  value       = module.iam.dbt_service_account_email
}
