locals {
  project_id   = coalesce(var.project_id, "${var.name}-${var.environment}")
  display_name = coalesce(var.display_name, "${var.name} ${var.environment}")
  is_prod      = var.environment == "prod"
}

module "firebase" {
  source = "../firebase_project"

  project_id          = local.project_id
  display_name        = local.display_name
  billing_account     = var.billing_account
  org_id              = var.org_id
  features            = var.features
  apps                = var.apps
  firestore_location  = var.firestore_location
  storage_location    = var.storage_location
  hosting_sites       = var.hosting_sites
  deletion_protection = local.is_prod # the only difference between environments

  google_oauth_client   = var.google_oauth_client
  app_check_enforcement = var.app_check_enforcement
}

module "sentry" {
  source = "../sentry_project"
  count  = var.sentry == null ? 0 : 1

  organization = var.sentry.organization
  team         = var.sentry.team
  name         = "${var.name}-${var.environment}"
}
