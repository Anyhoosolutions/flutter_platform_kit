variable "organization" {
  description = "Sentry organization slug."
  type        = string
}

variable "team" {
  description = "Slug of an existing Sentry team that owns the project."
  type        = string
}

variable "name" {
  description = "Project name and slug, for example \"clubstack\"."
  type        = string
}

variable "platform" {
  description = "Sentry platform id."
  type        = string
  default     = "flutter"
}

variable "alert_first_seen" {
  description = "Create an alert that emails the issue owners when a new issue appears."
  type        = bool
  default     = true
}
