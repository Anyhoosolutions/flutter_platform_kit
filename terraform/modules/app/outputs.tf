# One object, so `terraform output -json app` is what scripts/render_app_config.sh reads.
output "app" {
  sensitive = true
  value = {
    name           = var.name
    environment    = var.environment
    project_id     = module.firebase.project_id
    project_number = module.firebase.project_number
    hosting_sites  = module.firebase.hosting_sites
    storage_bucket = module.firebase.storage_bucket
    android_app_id = module.firebase.android_app_id
    ios_app_id     = module.firebase.ios_app_id
    web_app_id     = module.firebase.web_app_id
    web_config     = module.firebase.web_config
    sentry_dsn     = var.sentry == null ? null : module.sentry[0].dsn
  }
}
