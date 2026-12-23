terraform {
  required_version = ">= 1.5"
  required_providers {
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "~> 8.12"
    }
    sentry = {
      source  = "jianyuan/sentry"
      version = "~> 0.19"
    }
  }
}
