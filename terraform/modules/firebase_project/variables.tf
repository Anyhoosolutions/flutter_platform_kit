variable "project_id" {
  description = "Google Cloud project id. For an existing project this is its real id (for example clubstack-a1c15)."
  type        = string
}

variable "display_name" {
  description = "Project display name."
  type        = string
}

variable "billing_account" {
  description = "Billing account id. Needed for Functions (Blaze plan). Whoever runs apply needs billing permission."
  type        = string
}

variable "org_id" {
  description = "Organization id for a new project. Leave null for a project without an organization."
  type        = string
  default     = null
}

variable "features" {
  description = <<-EOT
    Which Firebase products the project uses. All keys are required in the object, but the app module fills in defaults,
    so use that unless you call this module directly.
  EOT
  type = object({
    auth_google    = bool # needs google_oauth_client, see below
    auth_email     = bool
    auth_anonymous = bool
    firestore      = bool
    storage        = bool
    hosting        = bool
    functions      = bool
    remote_config  = bool # enables the API only; the template stays a file deployed with the Firebase CLI
    app_check      = bool
    messaging      = bool
    analytics      = bool
  })
}

variable "apps" {
  description = "Bundle ids for the platforms. Leave a platform null to skip it. web = true creates a web app."
  type = object({
    android = optional(string)
    ios     = optional(string)
    web     = optional(bool, false)
  })
}

variable "firestore_location" {
  description = "Firestore location id, for example nam5 or eur3. Cannot be changed afterwards."
  type        = string
  default     = "nam5"
}

variable "storage_location" {
  description = "Cloud Storage bucket location. Defaults to the multi-region matching firestore_location."
  type        = string
  default     = null
}

variable "hosting_sites" {
  description = "Hosting site ids in addition to the default one (which is named after the project)."
  type        = set(string)
  default     = []
}

variable "deletion_protection" {
  description = "True for prod: Firestore delete protection, prevent Terraform from deleting buckets with objects."
  type        = bool
  default     = false
}

variable "google_oauth_client" {
  description = "OAuth client for Google sign-in. Created by hand in the console (Terraform cannot). Only used if features.auth_google."
  type = object({
    client_id     = string
    client_secret = string
  })
  default   = null
  sensitive = true
}

variable "app_check_enforcement" {
  description = "UNENFORCED, ENFORCED or OFF. Start UNENFORCED and look at the metrics before enforcing."
  type        = string
  default     = "UNENFORCED"

  validation {
    condition     = contains(["UNENFORCED", "ENFORCED", "OFF"], var.app_check_enforcement)
    error_message = "app_check_enforcement must be UNENFORCED, ENFORCED or OFF."
  }
}

variable "auth_email_password" {
  description = "Email sign-in requires a password. False means email link only."
  type        = bool
  default     = false
}

variable "create_default_storage_bucket" {
  description = "True for a new project: Firebase creates the default <project>.firebasestorage.app bucket. False when importing an existing bucket."
  type        = bool
  default     = false
}
