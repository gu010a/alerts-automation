terraform {
  required_version = ">= 1.6"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
  backend "gcs" {
    bucket = "tfstate-alerts-automation-001"
    prefix = "bootstrap"
  }
}

provider "google" {
  project                     = "alerts-automation-001"
  region                      = "asia-northeast1"
  impersonate_service_account = "terraform-runner@alerts-automation-001.iam.gserviceaccount.com"
}
