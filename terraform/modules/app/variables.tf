variable "name" {
  description = "App name, lowercase, for example \"clubstack\"."
  type        = string
}

variable "environment" {
  description = "staging or prod."
  type        = string

  validation {
    condition     = contains(["staging", "prod"], var.environment)
    error_message = "environment must be staging or prod."
  }
}

variable "project_id" {
  description = "Google Cloud project id. Defaults to <name>-<environment>. Set it for an existing project with another id."
  type        = string
  default     = null
}

variable "display_name" {
  description = "Defaults to the name with the environment appended."
  type        = string
  default     = null
}

variable "billing_account" {
  type = string
}

variable "org_id" {
  type    = string
  default = null
}

variable "features" {
  description = "Switch Firebase products on or off. Only list the exceptions to the standard Anyhoo shape."
  type = object({
    auth_google    = optional(bool, true)
    auth_email     = optional(bool, false)
    auth_anonymous = optional(bool, false)
    firestore      = optional(bool, true)
    storage        = optional(bool, true)
    hosting        = optional(bool, true)
    functions      = optional(bool, true)
    remote_config  = optional(bool, true)
    app_check      = optional(bool, false)
    messaging      = optional(bool, false)
    analytics      = optional(bool, true)
  })
  default = {}
}

variable "apps" {
  type = object({
    android = optional(string)
    ios     = optional(string)
    web     = optional(bool, false)
  })
}

variable "firestore_location" {
  type    = string
  default = "nam5"
}

variable "hosting_sites" {
  description = "Extra Hosting site ids, for example the widgetbook site."
  type        = set(string)
  default     = []
}

variable "google_oauth_client" {
  type = object({
    client_id     = string
    client_secret = string
  })
  default   = null
  sensitive = true
}

variable "app_check_enforcement" {
  type    = string
  default = "UNENFORCED"
}

variable "storage_location" {
  description = "Cloud Storage bucket location. Defaults to the multi-region matching firestore_location. Set it when importing a bucket in a single region (for example US-CENTRAL1)."
  type        = string
  default     = null
}

variable "auth_email_password" {
  type    = bool
  default = false
}

variable "create_default_storage_bucket" {
  description = "True for a new project: Firebase creates the default <project>.firebasestorage.app bucket. False when importing an existing bucket."
  type        = bool
  default     = false
}
