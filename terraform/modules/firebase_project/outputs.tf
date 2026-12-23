output "project_id" {
  value = google_project.this.project_id
}

output "project_number" {
  value = google_project.this.number
}

output "hosting_sites" {
  description = "All Hosting site ids, the default one first."
  value       = local.f.hosting ? concat([var.project_id], sort(keys(google_firebase_hosting_site.extra))) : []
}

output "firestore_location" {
  value = local.f.firestore ? var.firestore_location : null
}

output "storage_bucket" {
  value = !local.f.storage ? null : var.create_default_storage_bucket ? "${var.project_id}.firebasestorage.app" : google_storage_bucket.default[0].name
}

output "android_app_id" {
  value = var.apps.android == null ? null : google_firebase_android_app.this[0].app_id
}

output "ios_app_id" {
  value = var.apps.ios == null ? null : google_firebase_apple_app.this[0].app_id
}

output "web_app_id" {
  value = var.apps.web ? google_firebase_web_app.this[0].app_id : null
}

output "web_config" {
  description = "Values for the web FirebaseOptions. These are public identifiers."
  value = var.apps.web ? {
    api_key             = data.google_firebase_web_app_config.this[0].api_key
    auth_domain         = data.google_firebase_web_app_config.this[0].auth_domain
    storage_bucket      = data.google_firebase_web_app_config.this[0].storage_bucket
    messaging_sender_id = data.google_firebase_web_app_config.this[0].messaging_sender_id
    measurement_id      = data.google_firebase_web_app_config.this[0].measurement_id
  } : null
  sensitive = true
}

output "android_config_json" {
  description = "Contents of google-services.json."
  value       = var.apps.android == null ? null : data.google_firebase_android_app_config.this[0].config_file_contents
  sensitive   = true
}

output "ios_config_plist" {
  description = "Contents of GoogleService-Info.plist."
  value       = var.apps.ios == null ? null : data.google_firebase_apple_app_config.this[0].config_file_contents
  sensitive   = true
}
