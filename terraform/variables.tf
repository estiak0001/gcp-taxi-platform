variable "project_id" {
  description = "GCP project ID to deploy into"
  type        = string
}

variable "region" {
  description = "Default GCP region for all resources"
  type        = string
  default     = "us-central1"
}

variable "environment" {
  description = "Deployment environment label, used as a resource name prefix"
  type        = string
  default     = "dev"
}

variable "billing_account_id" {
  description = "Billing account ID to attach a budget alert to (e.g. 016658-D359B0-84FE6A). Leave empty to skip creating a budget alert — not discoverable from project_id alone without an extra lookup/permission, so it's passed explicitly."
  type        = string
  default     = ""
}

variable "budget_amount_usd" {
  description = "Monthly budget cap in USD. This is a cost-awareness alert, not a hard spending limit — GCP budgets notify, they don't cut off billing."
  type        = number
  default     = 10
}

variable "budget_alert_emails" {
  description = "Email addresses notified at 50%/90%/100% of the monthly budget"
  type        = list(string)
  default     = []
}
