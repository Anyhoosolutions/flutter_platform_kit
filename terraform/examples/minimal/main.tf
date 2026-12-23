terraform {
  required_version = ">= 1.5"
  required_providers {
    google-beta = { source = "hashicorp/google-beta" }
    sentry      = { source = "jianyuan/sentry" }
  }
}

provider "google-beta" {}

# Reads SENTRY_AUTH_TOKEN from the environment.
provider "sentry" {}

variable "billing_account" {
  type = string
}

module "app" {
  source = "../../modules/app"

  name            = "example"
  environment     = "staging"
  billing_account = var.billing_account
  apps            = { android = "com.example.app", ios = "com.example.app", web = true }
  hosting_sites   = ["example-staging-widgetbook"]
}

# Optional. Needs SENTRY_AUTH_TOKEN; apps without Sentry leave this out (and the sentry provider).
module "sentry" {
  source = "../../modules/sentry_project"

  organization = "my-org"
  team         = "my-team"
  name         = "example-staging"
}

output "app" {
  value     = module.app.app
  sensitive = true
}
