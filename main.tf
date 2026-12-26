terraform {
  required_version = ">= 1.3"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.16.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = ">= 6.16.0"
    }
  }
}

data "google_client_config" "current" {}
