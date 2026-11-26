output "loader_service_account_email" {
  value = google_service_account.loader.email
}

output "dbt_service_account_email" {
  value = google_service_account.dbt.email
}
