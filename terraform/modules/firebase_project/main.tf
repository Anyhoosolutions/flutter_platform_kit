locals {
  f = var.features

  # APIs each feature needs. Always-on ones come first.
  services = toset(concat(
    [
      "cloudresourcemanager.googleapis.com",
      "serviceusage.googleapis.com",
      "cloudbilling.googleapis.com",
      "firebase.googleapis.com",
      "firebaseinstallations.googleapis.com",
    ],
    local.f.auth_google || local.f.auth_email || local.f.auth_anonymous ? ["identitytoolkit.googleapis.com"] : [],
    local.f.firestore ? ["firestore.googleapis.com", "firebaserules.googleapis.com"] : [],
    local.f.storage ? ["storage.googleapis.com", "firebasestorage.googleapis.com", "firebaserules.googleapis.com"] : [],
    local.f.hosting ? ["firebasehosting.googleapis.com"] : [],
    local.f.functions ? [
      "cloudfunctions.googleapis.com", "cloudbuild.googleapis.com", "artifactregistry.googleapis.com",
      "run.googleapis.com", "eventarc.googleapis.com", "pubsub.googleapis.com", "cloudscheduler.googleapis.com",
      "secretmanager.googleapis.com",
    ] : [],
    local.f.remote_config ? ["firebaseremoteconfig.googleapis.com"] : [],
    local.f.app_check ? ["firebaseappcheck.googleapis.com"] : [],
    local.f.messaging ? ["fcm.googleapis.com", "fcmregistrations.googleapis.com"] : [],
    local.f.analytics ? ["firebase.googleapis.com", "firebaseinstallations.googleapis.com"] : [],
  ))

  storage_location = coalesce(var.storage_location, startswith(var.firestore_location, "eur") ? "EU" : startswith(var.firestore_location, "nam") ? "US" : upper(var.firestore_location))

  app_check_services = concat(
    local.f.firestore ? ["firestore.googleapis.com"] : [],
    local.f.storage ? ["firebasestorage.googleapis.com"] : [],
    local.f.auth_google || local.f.auth_email || local.f.auth_anonymous ? ["identitytoolkit.googleapis.com"] : [],
  )
}

resource "google_project" "this" {
  provider = google-beta

  project_id      = var.project_id
  name            = var.display_name
  org_id          = var.org_id
  billing_account = var.billing_account

  deletion_policy = var.deletion_protection ? "PREVENT" : "DELETE"

  # The default network is left alone: deleting it needs the Compute Engine API, which new projects do not have on.

  # Firebase and the console add labels of their own.
  lifecycle {
    ignore_changes = [labels, auto_create_network]
  }
}

resource "google_project_service" "this" {
  provider = google-beta
  for_each = local.services

  project            = google_project.this.project_id
  service            = each.value
  disable_on_destroy = false
}

resource "google_firebase_project" "this" {
  provider = google-beta

  project    = google_project.this.project_id
  depends_on = [google_project_service.this]
}

# ---- Apps ---------------------------------------------------------------------------------------------------------

resource "google_firebase_android_app" "this" {
  provider = google-beta
  count    = var.apps.android == null ? 0 : 1

  project         = google_firebase_project.this.project
  display_name    = "${var.display_name} Android"
  package_name    = var.apps.android
  deletion_policy = "DELETE"

  # SHA fingerprints are added from the console / Play signing; names predate the module.
  lifecycle {
    ignore_changes = [sha1_hashes, sha256_hashes, display_name]
  }
}

resource "google_firebase_apple_app" "this" {
  provider = google-beta
  count    = var.apps.ios == null ? 0 : 1

  project         = google_firebase_project.this.project
  display_name    = "${var.display_name} iOS"
  bundle_id       = var.apps.ios
  deletion_policy = "DELETE"

  lifecycle {
    ignore_changes = [display_name, app_store_id, team_id]
  }
}

resource "google_firebase_web_app" "this" {
  provider = google-beta
  count    = var.apps.web ? 1 : 0

  project         = google_firebase_project.this.project
  display_name    = "${var.display_name} Web"
  deletion_policy = "DELETE"

  lifecycle {
    ignore_changes = [display_name]
  }
}

data "google_firebase_web_app_config" "this" {
  provider = google-beta
  count    = var.apps.web ? 1 : 0

  project    = google_firebase_project.this.project
  web_app_id = google_firebase_web_app.this[0].app_id
}

data "google_firebase_android_app_config" "this" {
  provider = google-beta
  count    = var.apps.android == null ? 0 : 1

  project = google_firebase_project.this.project
  app_id  = google_firebase_android_app.this[0].app_id
}

data "google_firebase_apple_app_config" "this" {
  provider = google-beta
  count    = var.apps.ios == null ? 0 : 1

  project = google_firebase_project.this.project
  app_id  = google_firebase_apple_app.this[0].app_id
}

# ---- Firestore ----------------------------------------------------------------------------------------------------

resource "google_firestore_database" "default" {
  provider = google-beta
  count    = local.f.firestore ? 1 : 0

  project                 = google_firebase_project.this.project
  name                    = "(default)"
  location_id             = var.firestore_location
  type                    = "FIRESTORE_NATIVE"
  delete_protection_state = var.deletion_protection ? "DELETE_PROTECTION_ENABLED" : "DELETE_PROTECTION_DISABLED"
  deletion_policy         = var.deletion_protection ? "ABANDON" : "DELETE"

  depends_on = [google_project_service.this]
}

# ---- Storage ------------------------------------------------------------------------------------------------------

# Existing projects: the bucket already exists and is imported as a plain bucket.
resource "google_storage_bucket" "default" {
  provider = google-beta
  count    = local.f.storage && !var.create_default_storage_bucket ? 1 : 0

  project                     = google_firebase_project.this.project
  name                        = "${var.project_id}.firebasestorage.app"
  location                    = local.storage_location
  uniform_bucket_level_access = true
  force_destroy               = !var.deletion_protection

  # Buckets that predate the module may use ACLs or a legacy class; do not flip those on import.
  lifecycle {
    ignore_changes = [uniform_bucket_level_access, storage_class]
  }

  depends_on = [google_project_service.this]
}

resource "google_firebase_storage_bucket" "default" {
  provider = google-beta
  count    = local.f.storage && !var.create_default_storage_bucket ? 1 : 0

  project   = google_firebase_project.this.project
  bucket_id = google_storage_bucket.default[0].name
}

# New projects: Firebase must create the <project>.firebasestorage.app bucket itself; a plain bucket with that name is
# refused.
resource "google_firebase_storage_default_bucket" "default" {
  provider = google-beta
  count    = local.f.storage && var.create_default_storage_bucket ? 1 : 0

  project  = google_firebase_project.this.project
  location = local.storage_location

  depends_on = [google_project_service.this]
}

# ---- Hosting ------------------------------------------------------------------------------------------------------
# The default site (named after the project) is created by Firebase itself; only extra sites are managed here.

resource "google_firebase_hosting_site" "extra" {
  provider = google-beta
  for_each = local.f.hosting ? var.hosting_sites : toset([])

  project = google_firebase_project.this.project
  site_id = each.value
}

# ---- Auth ---------------------------------------------------------------------------------------------------------

resource "google_identity_platform_config" "this" {
  provider = google-beta
  count    = local.f.auth_google || local.f.auth_email || local.f.auth_anonymous ? 1 : 0

  project = google_firebase_project.this.project

  sign_in {
    email {
      enabled           = local.f.auth_email
      password_required = var.auth_email_password
    }
    anonymous {
      enabled = local.f.auth_anonymous
    }
  }

  # Domains are added in the console when a custom domain is connected.
  lifecycle {
    ignore_changes = [authorized_domains, autodelete_anonymous_users, sign_in[0].phone_number]
  }

  depends_on = [google_project_service.this]
}

resource "google_identity_platform_default_supported_idp_config" "google" {
  provider = google-beta
  count    = local.f.auth_google && var.google_oauth_client != null ? 1 : 0

  project       = google_firebase_project.this.project
  idp_id        = "google.com"
  enabled       = true
  client_id     = var.google_oauth_client.client_id
  client_secret = var.google_oauth_client.client_secret

  depends_on = [google_identity_platform_config.this]
}

# ---- App Check ----------------------------------------------------------------------------------------------------

resource "google_firebase_app_check_service_config" "this" {
  provider = google-beta
  for_each = local.f.app_check ? toset(local.app_check_services) : toset([])

  project          = google_firebase_project.this.project
  service_id       = each.value
  enforcement_mode = var.app_check_enforcement

  depends_on = [google_firestore_database.default, google_storage_bucket.default, google_identity_platform_config.this]
}

resource "google_firebase_app_check_app_attest_config" "this" {
  provider = google-beta
  count    = local.f.app_check && var.apps.ios != null ? 1 : 0

  project = google_firebase_project.this.project
  app_id  = google_firebase_apple_app.this[0].app_id
}

# Play Integrity needs the app linked to Google Play first, and reCAPTCHA for web needs a site key from the console,
# so neither is created here. See the README.
