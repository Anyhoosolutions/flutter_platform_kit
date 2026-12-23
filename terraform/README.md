# Terraform for Firebase and Sentry

Modules an app calls from its own `infra/<environment>/` folder. Plan: `docs/plans/terraform_infrastructure.md`.
Terraform owns **what exists** (projects, apps, APIs, Firestore, Storage, Hosting sites, Auth, App Check, Sentry).
The Firebase CLI keeps owning **what is deployed** (rules, indexes, functions, hosting content, Remote Config template).

```
modules/
  firebase_project/   project, billing, APIs, apps, Firestore, Storage, Hosting sites, Auth, App Check
  sentry_project/     project, default key (DSN), "new issue" alert
  app/                one Firebase project + optional Sentry project for one environment (use this one)
examples/minimal/     `terraform validate` / `plan -refresh=false` target, never applied
scripts/render_app_config.sh   turns `terraform output -json app` into .firebaserc / DSN / options values
```

## Step 1 findings (verified 2026-12-22 against the provider schemas, google-beta 8.12, jianyuan/sentry 0.19)

| Thing | Terraform? | Notes |
|---|---|---|
| Project, billing | yes | `google_project` + `billing_account` (needs someone with billing rights) |
| Enable Firebase, APIs | yes | `google_firebase_project`, `google_project_service` |
| Android, iOS, web apps | yes | `google_firebase_{android,apple,web}_app`; config data sources return `google-services.json`, the plist and the web config |
| Firestore database | yes | `google_firestore_database`; location cannot change afterwards |
| Rules, indexes | no | CLI deploys them (resources exist but would fight the CLI) |
| Storage bucket | yes | `google_storage_bucket` named `<project>.firebasestorage.app` + `google_firebase_storage_bucket` |
| Hosting sites | yes, extra sites | the default site is created by Firebase; content is deployed by the CLI |
| Auth: email link, anonymous | yes | `google_identity_platform_config` |
| Auth: Google | partly | the IdP config is Terraform, but the OAuth client id/secret are made by hand and passed as `google_oauth_client` |
| Auth: Apple | no | needs a generated client secret JWT; stays manual / `tools/apple_setup` |
| Remote Config template | resource exists, **not used** | the app deploys `remoteconfig.template.json` with the CLI; two owners would fight. Only the API is enabled |
| App Check | partly | service enforcement and App Attest are created. Play Integrity (needs Play linking) and reCAPTCHA (needs a site key) are manual |
| Messaging (FCM) | API only | there is no FCM resource; enabling the APIs is all there is |
| Analytics / Crashlytics | API only | linking a Google Analytics property is a console step |
| Sentry project, DSN, alert | yes | `sentry_issue_alert` is deprecated in 0.19 in favour of `sentry_alert` (monitor based); migrate when the old one is removed |
| `firebase_options_*.dart` | web yes, native partly | Terraform gives app ids, api key and bucket; keep `flutterfire configure` for the native files until a generator is worth it |

## Use it

```hcl
# infra/staging/main.tf
terraform {
  required_version = ">= 1.5"
  required_providers {
    google-beta = { source = "hashicorp/google-beta" }
    sentry      = { source = "jianyuan/sentry" }
  }
  backend "gcs" {
    bucket = "anyhoo-infra-tfstate"
    prefix = "<app>/staging"
  }
}

provider "google-beta" { user_project_override = true }
provider "sentry" {}                 # SENTRY_AUTH_TOKEN from the environment

module "app" {
  source = "github.com/Anyhoosolutions/flutter_platform_kit//terraform/modules/app?ref=<commit>"
  name   = "<app>"
  environment = "staging"
  # ...
}
```

Credentials: `gcloud auth application-default login` (needs Owner on the project or org rights to create it) and
`export SENTRY_AUTH_TOKEN=...`. Never put tokens in `.tfvars`.

### Existing project (import, do not create)

Prod projects already exist, so import first and read the plan before anything else:

```
terraform import module.app.module.firebase.google_project.this projects/<project-id>
terraform import module.app.module.firebase.google_firebase_project.this projects/<project-id>
terraform import 'module.app.module.firebase.google_firestore_database.default[0]' projects/<project-id>/databases/(default)
terraform import 'module.app.module.firebase.google_storage_bucket.default[0]' <project-id>/<bucket>
terraform plan
```

The first plan after an import shows diffs. Decide each one by hand (adopt into the module, or `ignore_changes`).
Look for `destroy` and `replace` and do not apply while there is one. `deletion_protection` is on for `prod`.
Apps and extra Hosting sites also need importing (`projects/<id>/androidApps/<app-id>` and so on, see the provider
docs for each resource).

## Not done yet

- State bucket (`anyhoo-infra`) is a hand-made prerequisite.
- CI (`fmt`, `validate`, `plan` on PR).
- Identity Platform: creating the config on a project that only uses plain Firebase Auth upgrades it to Identity
  Platform. Check the plan on an imported project before applying.
