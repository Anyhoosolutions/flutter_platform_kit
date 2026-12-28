---
created: 2026-12-23T18:32:54.407Z
---

# Terraform: App Distribution API in the firebase_project module

App Distribution (firebaseappdistribution.googleapis.com) had to be enabled by hand on glimpseandnudge staging; the module has no feature flag for it. Add an app_distribution feature (API only; the tester group stays a CLI step). Needs a new terraform-vN tag after merge. Part of docs/plans/terraform_infrastructure.md

## Sub-tasks

- [ ] Add an app_distribution feature that enables the API
- [ ] Document it and add a tag (terraform-v2)

## History

- type: created
  date: 2026-12-23T18:32:54.407Z
  column: Backlog
  fromProgress: 0
  toProgress: 0
