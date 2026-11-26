terraform {
  required_version = ">= 1.5"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }

  # No remote backend configured — state is local by default. Once the GCS
  # bucket this config provisions exists, migrate to a GCS backend (`terraform
  # init -migrate-state` after adding a `backend "gcs" {}` block here) so
  # state isn't just a file on one laptop.
}
