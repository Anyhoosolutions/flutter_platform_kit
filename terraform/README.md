# Terraform for Firebase and Sentry

Modules an app calls from its own `infra/<environment>/` folder. Plan: `docs/plans/terraform_infrastructure.md`.
Terraform owns **what exists** (projects, apps, APIs, Firestore, Storage, Hosting sites, Auth, App Check, Sentry).
The Firebase CLI keeps owning **what is deployed** (rules, indexes, functions, hosting content, Remote Config template).

```
modules/
  firebase_project/   project, billing, APIs, apps, Firestore, Storage, Hosting sites, Auth, App Check
  sentry_project/     project, default key (DSN), optional "new issue" alert
  app/                one Firebase project for one environment (use this one; add sentry_project next to it)
examples/minimal/     `terraform validate` / `plan -refresh=false` target, never applied
scripts/tf.sh                  init / plan / apply with the shared setup (project, Sentry token), see below
scripts/render_app_config.sh   turns `terraform output -json app` into .firebaserc / DSN / options values
```

Working examples: glimpseandnudge `infra/prod` (an existing project, imported) and `infra/staging` (a new project).

## One-time setup (per machine)

- Terraform `>= 1.5`, `gcloud`, `jq`.
- `gcloud auth application-default login` with an account that can create projects and use the billing account.
- A Sentry token, only if the app uses Sentry. One shared token for all apps: an internal integration (Organization
  Settings, Developer Settings, Custom Integrations) with Project: Admin, Team: Read, Organization: Read, Alerts:
  Read & Write. It lives on your machine only, **not** in any app's sops `.env` (a new app has no `.env.enc` yet, and
  the token is an org-wide admin secret that should not reach every repo's CI). Keep it in
  `~/.config/anyhoo/sentry-token`, and make that directory root-only if you like:
  ```bash
  sudo mkdir -p ~/.config/anyhoo && sudo chown root ~/.config/anyhoo && sudo chmod 700 ~/.config/anyhoo
  sudo sh -c 'cat > ~/.config/anyhoo/sentry-token' && sudo chmod 600 ~/.config/anyhoo/sentry-token   # paste, then Ctrl-D
  ```
  `scripts/tf.sh` reads it (with `sudo` when you cannot read it directly) and exports `SENTRY_AUTH_TOKEN` for that one
  run. Never put it in a `.tfvars` file.

Shared pieces that already exist, hand made (not in Terraform):

| What | Id |
|---|---|
| Project that holds Terraform state and is the API quota project | `anyhoo-infra` |
| State bucket (private, versioned) | `gs://anyhoo-infra-tfstate`, one prefix per app and environment |
| Billing account used for new projects | `01216C-07D71C-7BA626` (the other one is at its project limit) |

## Writing the Terraform files in an app

Each environment is its own folder with one `main.tf` and its own state:

```
<app>/infra/
  prod/main.tf
  staging/main.tf
```

`infra/staging/main.tf` for a new project:

```hcl
terraform {
  required_version = ">= 1.5"

  backend "gcs" {
    bucket = "anyhoo-infra-tfstate"
    prefix = "<app>/staging"          # unique per app and environment
  }

  required_providers {
    google-beta = { source = "hashicorp/google-beta" }
  }
}

provider "google-beta" {
  user_project_override = true
  billing_project       = "anyhoo-infra"   # must already exist, so never the project being created
}

variable "billing_account" {
  type    = string
  default = "01216C-07D71C-7BA626"
}

module "app" {
  # Pin a kit tag (terraform-vN), never a branch. Bump it on purpose, see "Versions and tags".
  source = "github.com/Anyhoosolutions/flutter_platform_kit//terraform/modules/app?ref=terraform-v1"

  name            = "<app>"
  environment     = "staging"                      # staging or prod; prod gets deletion protection
  project_id      = "<app>-staging"
  display_name    = "<app> staging"
  billing_account = var.billing_account

  features = {                                     # list every key you set; the rest keep the Anyhoo default
    auth_google    = false                         # true only with google_oauth_client, see "Manual steps"
    auth_email     = true
    auth_anonymous = true
    firestore      = true
    storage        = true
    hosting        = true
    functions      = true
    remote_config  = true
    app_check      = false
    messaging      = false
    analytics      = true
  }
  auth_email_password = true

  apps = {
    android = "com.example.app.staging"            # cannot be changed later, only deleted and recreated
    ios     = "com.example.app.staging"
    web     = true
  }

  firestore_location            = "nam5"           # cannot be changed later
  storage_location              = "US-CENTRAL1"
  create_default_storage_bucket = true             # new projects only; leave out when importing an existing bucket
  hosting_sites                 = ["<app>-staging-widgetbook"]   # extra sites; the default site exists already
}

output "app" {
  value     = module.app.app
  sensitive = true
}
```

Rules of thumb:

- **One folder per environment, one state per folder.** Staging and prod differ only in variables.
- **Sentry is separate.** Add `provider "sentry" {}` and a `module "sentry"` (`modules/sentry_project`) only when the
  app uses it. The Sentry provider checks its token when it starts, so every run in that folder then needs
  `SENTRY_AUTH_TOKEN`.
- **`features` is validated.** A typo in a key fails at `plan`. A switched-off feature also leaves its APIs alone.
- **Quota project.** `user_project_override` sends API calls through `anyhoo-infra`, so any API Terraform calls
  must also be enabled there. When a new feature fails with "API has not been used in project anyhoo-infra", run
  `gcloud services enable <api> --project anyhoo-infra` and retry (waiting does not help).
- **Existing projects are imported, never created.** See below.

## Versions and tags

Apps pin a kit **tag**, `?ref=terraform-vN`, never `main` (a branch changes under you: the same app code would plan
differently next month) and not a bare commit hash from a PR branch (those disappear when the branch is deleted).
Tags are named `terraform-v1`, `terraform-v2`, and so on, one per released change to anything under `terraform/`.

**When you change anything under `terraform/` in the kit:**

1. Merge the PR into `main` first. Never tag a commit from a branch: a squash merge makes a new commit, and the
   branch commit is not in `main`'s history.
2. Create the next tag on the merge commit. A tag is never moved or deleted once apps use it.
   ```bash
   git fetch origin && git tag terraform-vN <merge-commit> && git push origin terraform-vN
   # or, without a local checkout:
   gh api repos/Anyhoosolutions/flutter_platform_kit/git/refs -f ref=refs/tags/terraform-vN -f sha=<merge-commit>
   ```
3. Add a line to the list below: the tag, what changed, and whether an existing app can plan differently
   (a changed resource, a new required input).

**To take a new tag in an app:** change the `?ref=` in `infra/<env>/main.tf`, run `tf.sh init -upgrade` and
`tf.sh plan` in **staging first**, read the plan (it should show no changes unless you want some), then the same for
prod. Do it in its own PR, so the module diff and the plan are reviewed together. `terraform init` caches the module
in `.terraform/`, so the new ref only takes effect after `init`.

| Tag | Commit | What it contains |
|---|---|---|
| `terraform-v1` | `4078f87` | `firebase_project`, `sentry_project`, `app` modules, `tf.sh`, `render_app_config.sh` |

## Run the plan and apply

Use the helper script from the environment folder. It sets `GOOGLE_PROJECT=anyhoo-infra`, loads the Sentry token when
the folder uses Sentry, saves the plan, prints one line per change, and refuses to apply a plan that destroys or
replaces anything (unless `ALLOW_DESTROY=1`).

```bash
cd <app>/infra/staging
TF=<kit>/terraform/scripts/tf.sh
$TF init            # first time, and after changing the module ref (add -upgrade)
$TF plan            # read-only; saves tfplan
$TF apply           # applies exactly the saved tfplan, then checks that a new plan says "No changes"
```

The same by hand:

```bash
export GOOGLE_PROJECT=anyhoo-infra
export SENTRY_AUTH_TOKEN=...          # only if the folder uses Sentry
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

Read the plan before anything else:

- Look at the last line (`Plan: N to add, N to change, N to destroy`).
- Stop on any `destroy`, `must be replaced` or `is tainted`. Do not apply.
- `tf.sh plan` ends with a short list, one line per change. Without the script:
  `terraform show -json tfplan | jq -r '.resource_changes[] | select(.change.actions != ["no-op"]) | "\(.change.actions | join(","))\t\(.address)"'`

Apply exactly what you reviewed (`tf.sh apply` does this and the final check for you).

For prod, apply in small pieces with `-target`, then run a full plan until it says "No changes".

If an apply fails halfway, run `terraform plan` before anything else. A resource that was created but failed
afterwards is marked **tainted** and the next apply would destroy and recreate it. A project id cannot be reused after
deletion, so run `terraform untaint <address>` first when the real thing is fine.

Get the values the app needs:

```bash
terraform output -json app | jq .                    # ids, bucket, web config (sensitive)
<kit>/terraform/scripts/render_app_config.sh options # web FirebaseOptions as JSON
```

## Importing an existing project (prod)

Existing projects are imported before the first plan, then each diff is decided by hand (adopt into the module, or
`ignore_changes`). Do not "just apply".

```bash
P=<project-id>
M=module.app.module.firebase
terraform import $M.google_project.this projects/$P
terraform import $M.google_firebase_project.this projects/$P
terraform import "$M.google_firestore_database.default[0]" "projects/$P/databases/(default)"
terraform import "$M.google_storage_bucket.default[0]" "$P/$P.firebasestorage.app"
terraform import "$M.google_firebase_storage_bucket.default[0]" "projects/$P/buckets/$P.firebasestorage.app"
terraform import "$M.google_firebase_android_app.this[0]" "projects/$P/androidApps/<full app id>"
terraform import "$M.google_firebase_apple_app.this[0]" "projects/$P/iosApps/<full app id>"
terraform import "$M.google_firebase_web_app.this[0]" "projects/$P/webApps/<full app id>"
terraform import "$M.google_firebase_hosting_site.extra[\"<site>\"]" "projects/$P/sites/<site>"
terraform import "$M.google_identity_platform_config.this[0]" "projects/$P/config"
# every API that is already on, so the plan does not list them as adds:
terraform import "$M.google_project_service.this[\"firestore.googleapis.com\"]" "$P/firestore.googleapis.com"
terraform import module.sentry.sentry_project.this <org-slug>/<project-slug>   # if Sentry is used
```

Leave `create_default_storage_bucket` out (false) so the bucket stays a plain, imported one. The region of an
existing bucket must be passed as `storage_location`. Set `features` to what the project really uses first (for
example Auth email with password), so the plan does not turn things off. The module already ignores fields that are
managed outside Terraform: Android SHA fingerprints, app display names, bucket access mode and class, labels,
authorized domains.

## Manual steps (not Terraform)

| Step | Where | Why |
|---|---|---|
| Billing account must have room for another project | Cloud console, Billing | an account has a project limit; new projects fail to link |
| Google sign-in OAuth client (id and secret) | Cloud console, APIs and Services, Credentials | the Identity Platform provider needs them; pass them as `google_oauth_client` (sensitive) and set `auth_google = true` |
| Apple sign-in | Apple Developer, `tools/apple_setup` | needs a generated client secret; not modelled |
| Android SHA-1/SHA-256 fingerprints | Firebase console, Project settings | Google sign-in and App Check; Terraform ignores them |
| Play Integrity link, reCAPTCHA site key | Play Console, Cloud console | App Check providers need them; the module only sets service enforcement and App Attest |
| Google Analytics property link | Firebase console, Integrations | no Terraform resource; the module only enables the API |
| Authorized domains for Auth | Firebase console, Authentication | added when a custom domain is connected; ignored by Terraform |
| Custom domains for Hosting | Firebase console, Hosting | |
| **App Distribution testers and groups** | Firebase CLI or console | the provider has no App Distribution resources. Use `firebase appdistribution:group:create <name> --project <id>` and `firebase appdistribution:testers:add --group-alias <name> a@b.com` |
| Sentry token (one shared, root-only file) | Sentry organization settings | see One-time setup |
| Deploy rules, indexes, functions, hosting, Remote Config template | `anyhoo_deploy` / Firebase CLI | Terraform only creates the empty project |
| `firebase_options`, `google-services.json`, plist in the app and its sops secrets | the app | take values from `terraform output -json app`; `flutterfire configure` can still be used for the native files |

## What the modules cover

| Thing | Terraform? | Notes |
|---|---|---|
| Project, billing | yes | `google_project` + `billing_account`; the default network is left alone (deleting it needs the Compute API) |
| Enable Firebase, APIs | yes | `google_firebase_project`, `google_project_service` |
| Android, iOS, web apps | yes | config data sources return `google-services.json`, the plist and the web config |
| Firestore database | yes | location cannot change afterwards; delete protection on in prod |
| Rules, indexes | no | the CLI deploys them |
| Storage bucket | yes | new projects: `google_firebase_storage_default_bucket`; existing: imported plain bucket |
| Hosting sites | extra sites | the default site is created by Firebase; content is deployed by the CLI |
| Auth: email, anonymous | yes | `google_identity_platform_config` |
| Auth: Google | partly | needs the hand made OAuth client |
| Auth: Apple | no | manual |
| Remote Config template | resource exists, not used | the app deploys `remoteconfig.template.json` with the CLI; two owners would fight; only the API is enabled |
| App Check | partly | service enforcement and App Attest |
| Messaging (FCM), Analytics, Crashlytics | API only | no resources |
| App Distribution | no | not in the provider |
| Sentry project, DSN | yes | `sentry_issue_alert` is deprecated in provider 0.19; migrate to `sentry_alert` later |

Provider versions checked 2026-12-22: google-beta 8.12, jianyuan/sentry 0.19.

## Gotchas learned

- A Sentry provider with a bad or missing token fails every run, even without Sentry resources. Keep it out of
  folders that do not use Sentry.
- Creating the Identity Platform config on a project that only used plain Firebase Auth upgrades it to Identity
  Platform.
- Imported prod resources show diffs from fields the module does not model; the module ignores the known ones.
- Local Terraform is 1.5.7; do not rely on newer language features.
