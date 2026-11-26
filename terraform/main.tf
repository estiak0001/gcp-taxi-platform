provider "google" {
  project = var.project_id
  region  = var.region
}

locals {
  name_prefix = "taxi-${var.environment}"
}

data "google_project" "this" {
  project_id = var.project_id
}

resource "google_project_service" "required" {
  for_each = toset([
    "bigquery.googleapis.com",
    "storage.googleapis.com",
    "billingbudgets.googleapis.com",
    "monitoring.googleapis.com",
  ])
  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

module "storage" {
  source      = "./modules/storage"
  project_id  = var.project_id
  name_prefix = local.name_prefix
  region      = var.region

  depends_on = [google_project_service.required]
}

module "bigquery" {
  source      = "./modules/bigquery"
  project_id  = var.project_id
  name_prefix = local.name_prefix
  region      = var.region

  depends_on = [google_project_service.required]
}

module "iam" {
  source             = "./modules/iam"
  project_id         = var.project_id
  name_prefix        = local.name_prefix
  raw_bucket_name    = module.storage.raw_bucket_name
  raw_dataset_id     = module.bigquery.raw_dataset_id
  staging_dataset_id = module.bigquery.staging_dataset_id
  marts_dataset_id   = module.bigquery.marts_dataset_id
}

# Cost-awareness guardrail: notifies at 50/90/100% of a monthly cap. This is
# an alert, not a spending cutoff — GCP budgets don't disable billing on
# their own. Skipped entirely when billing_account_id is blank, since a
# project's billing account isn't reliably derivable from project_id alone
# without an extra API call and permission this config doesn't assume.
resource "google_monitoring_notification_channel" "budget_email" {
  for_each     = toset(var.budget_alert_emails)
  project      = var.project_id
  display_name = "Budget alert - ${each.value}"
  type         = "email"
  labels = {
    email_address = each.value
  }
}

resource "google_billing_budget" "monthly_cap" {
  count           = var.billing_account_id != "" ? 1 : 0
  billing_account = var.billing_account_id
  display_name    = "${local.name_prefix}-monthly-cap"

  budget_filter {
    projects = ["projects/${data.google_project.this.number}"]
  }

  amount {
    specified_amount {
      currency_code = "USD"
      units         = var.budget_amount_usd
    }
  }

  threshold_rules { threshold_percent = 0.5 }
  threshold_rules { threshold_percent = 0.9 }
  threshold_rules { threshold_percent = 1.0 }

  all_updates_rule {
    monitoring_notification_channels = [for ch in google_monitoring_notification_channel.budget_email : ch.id]
    disable_default_iam_recipients   = length(var.budget_alert_emails) > 0
  }
}
