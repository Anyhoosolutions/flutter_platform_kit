output "slug" {
  value = sentry_project.this.slug
}

output "dsn" {
  description = "Public DSN, the value the app's Sentry init needs. Not a secret, but the provider marks it sensitive."
  value       = data.sentry_key.default.dsn["public"]
}
