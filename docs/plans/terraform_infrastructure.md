# Plan: Terraform for Firebase and Sentry (`terraform/` in the kit)

This is **not a Flutter or Dart package**. It is a folder of Terraform modules in this repo that each app calls from
a small `infra/` folder of its own. It follows the same routine as the packages: apps pin one kit commit.

> **Status (2026-12-22):** modules built (`firebase_project`, `sentry_project`, `app`). glimpseandnudge prod is imported
> (plan clean, not applied) and glimpseandnudge staging was created with them. How to write, plan, apply and import is
> in `terraform/README.md`, with the manual steps. Left: CI, `sentry_alert` migration, `template_standards` infra
> folder, a helper script for the environment variables.

## Why

- Every app is on Firebase and uses it nearly the same way: Auth, Firestore, Storage, Hosting, Functions, Remote
  Config, Analytics/Crashlytics. Setting up a project is a series of console clicks that nobody can review or repeat.
- Apps already run against two projects. clubstack's `.firebaserc` has `prod` (`clubstack-a1c15`) and `staging`
  (`clubstack-staging`), plus a `demo-` project for the emulators. Making staging a faithful copy of prod is exactly
  what Terraform is good at.
- Sentry projects are a smaller manual step but the same story, and the DSN has to end up in each app's secrets.

## What Terraform can and cannot do here

Researched on 2026-12-22. The first two points are from the docs, the rest need checking against the registry pages
before relying on them (that is Step 1).

- **Firebase is supported through the `google-beta` provider**, with `google_firebase_project` and per-platform app
  resources such as `google_firebase_android_app` ([Firebase: get started with Terraform](https://firebase.google.com/docs/projects/terraform/get-started)).
  Auth is set up with `google_identity_platform_config` (same page's Thai variant).
- **Sentry has a provider**, `jianyuan/sentry` (MIT, sponsored by Sentry), with `sentry_project`, `sentry_key` and a
  `sentry_key` data source that returns `dsn_public`; projects can be imported with `org-slug/project-slug`
  ([registry docs](https://registry.terraform.io/providers/jianyuan/sentry/latest/docs), announcement:
  [Sentry blog](https://blog.sentry.io/introducing-terraform-for-sentry)). Check the version before pinning; older
  forks have a different schema. So yes, Sentry can be done in Terraform.
- **Probably not, or not worth it, in Terraform:** rules, indexes, Cloud Functions code and Hosting content (the
  Firebase CLI deploys them and `anyhoo_deploy` already drives it), the Remote Config *template* (stays a JSON file in
  the app, deployed as today; confirm there is no stable resource), Google and Apple sign-in OAuth clients and the
  Apple Developer side (console or `tools/apple_setup`), and anything needing a real device. Confirm for each.
- **Billing:** Functions need the Blaze plan. Terraform can attach a billing account to a project (`billing_account`
  on `google_project`, or `google_billing_project_info`); it needs a person with billing permissions to run once.

So Terraform owns *what exists* (projects, apps, enabled services, auth providers, buckets, sites, Sentry projects
and alerts). The Firebase CLI keeps owning *what is deployed into it*.

## Design

### Layout

```
terraform/
  modules/
    firebase_project/   # project, billing, API enablement, web/android/ios apps, Firestore db, Storage bucket,
                        # Hosting sites, Identity Platform config, optional App Check and Messaging
    sentry_project/     # sentry_project, sentry_key, default alert rule, outputs the DSN
    app/                # thin wrapper: one Firebase project + one Sentry project for one environment
  README.md
  examples/minimal/     # a throwaway example the PR can `terraform validate`
```

An app has `infra/` with one directory per environment (`staging/`, `prod/`), each a few lines:

```hcl
module "app" {
  source = "github.com/Anyhoosolutions/flutter_platform_kit//terraform/modules/app?ref=<kit commit>"

  name            = "clubstack"
  environment     = "staging"                 # drives project id, hosting site names, Sentry environment
  billing_account = var.billing_account
  features = {
    auth_google = true
    auth_apple  = true
    auth_email  = false
    firestore   = true
    storage     = true
    hosting     = true
    functions   = true
    remote_config = true
    app_check   = false     # see anyhoo_app_check
    messaging   = false     # see anyhoo_notifications
    analytics   = true
  }
  firestore_location = "nam5"
  apps = { android = "com.anyhoo.clubstack", ios = "com.anyhoo.clubstack", web = true }
}
```

**The `features` map is the answer to "easy way of deciding which features are needed"**: one object with a fixed
set of keys, validated by `variable` validation so a typo fails at `plan`. Each key switches a group of resources
and the APIs they need on or off. Defaults are the standard Anyhoo shape, so a new app only lists exceptions.

### Environments

- One Firebase project per environment (`<name>-staging`, `<name>-prod`; existing prod ids differ, for example
  `clubstack-a1c15`, so `project_id` is an input and prod is **imported**, not created).
- The module outputs what the app needs: project id, app ids per platform, hosting site names, and the Sentry DSN.
  These map to `.firebaserc` aliases, `FirebaseOptionsResolver.forFlavor`, and `secrets/`. See "Outputs to the app".
- Staging and prod differ only through variables (for example Firestore deletion protection on in prod, Sentry
  alert routing, custom domains), never through different resources.

### State

- A GCS bucket for remote state, in a separate, hand-made "anyhoo-infra" project, with versioning on. One prefix per
  app and environment. State holds the Sentry keys, so the bucket is private and not in any app project.
- Credentials: a service account for CI later; locally `gcloud auth application-default login`. Sentry auth token in
  an environment variable, never in `tfvars`. Secrets stay in the existing sops flow (`tools/sops_secrets`).
- The local machine has Terraform 1.5.7. Decide whether to require `>= 1.9` (or OpenTofu) in `versions.tf`; 1.5.7 is
  fine for everything above, so set `required_version = ">= 1.5"` unless a feature needs more.

### Outputs to the app

`terraform output -json` is the single source. A small script in the kit (`terraform/scripts/`, or a `anyhoo_deploy`
step) turns it into: the `.firebaserc` project aliases, the Sentry DSN for the secrets file, and the values the
app's `firebase_options_*.dart` need. Whether `firebase_options` can be generated from Terraform alone (the app
resources have config data sources) or `flutterfire configure` stays in the loop is a Step 1 question; keep
`flutterfire configure` if Terraform cannot give every field.

## Steps

One PR for the modules, then one adoption PR per app, in the app's repo. Nothing here touches a real project until the
last step.

1. **Verify the unknowns** against the registry and write the answers at the top of `terraform/README.md`: which
   Firebase products have resources (Auth providers, Storage, Hosting sites, Remote Config, App Check, Messaging),
   current provider versions, whether `firebase_options` can be derived, what needs a manual step.
2. **`modules/sentry_project`** first: smallest, and `terraform import` on an existing project proves the model
   without risk. Plan against clubstack's real Sentry project (read-only `terraform plan`); expect no changes after
   import.
3. **`modules/firebase_project`** with `features`. Validate with `terraform validate` and `terraform plan` against a
   **throwaway** Google Cloud project created for the purpose (ask before creating one, it needs a billing account).
   `apply` there, check the console, then destroy.
4. **`modules/app` and `examples/minimal`**, outputs, and the script that produces `.firebaserc` and secrets.
5. **Document the import of an existing prod project** step by step (`terraform import` list, expected plan diff), and
   try it on clubstack's *staging* project (the lowest-stakes real one) as a `plan` only.
6. README, plus a `docs/` page: "Create a new app: run this, then this". Update `template_standards` with an `infra/`
   folder in the app template.
7. Adopt per app, staging first, then prod via import. CI (`terraform fmt`, `validate`, `plan` on PR) as a follow-up.

## Out of scope

- Running `apply` against any existing project, or any project creation, without asking first.
- Deploying rules, functions, indexes or hosting content (Firebase CLI and `anyhoo_deploy` stay).
- Replacing the Remote Config template file or the Apple/Google OAuth setup.
- Terraform Cloud or other hosted state. A GCS bucket is enough for one person.
- Changing the app side: flavors and `FirebaseOptionsResolver` already support two projects.

## Risks

- **Destroying production data.** Prod is imported, never created. Set `deletion_protection` on Firestore and
  `prevent_destroy` in lifecycle blocks for prod resources, and review every `plan` for `destroy` or `replace`
  before applying. A Firestore database cannot be recreated with its data.
- **Beta provider drift.** Firebase resources are in `google-beta`; pin the version and expect breaking changes.
- **Import mismatches.** Projects created by hand have settings the module does not model. The first `plan` after
  import will show diffs; each one is decided by hand (adopt into the module, or `ignore_changes`). Do not "just
  apply".
- **Sensitive state.** Sentry DSNs and keys land in state. Private bucket, no state in git.
- **Limited payoff for one person.** The value is a repeatable new-app setup and a faithful staging. If Step 1 shows
  most products are not supported, scope the module down to project, apps, Firestore, Storage, Auth and Sentry rather
  than half-supporting everything.
