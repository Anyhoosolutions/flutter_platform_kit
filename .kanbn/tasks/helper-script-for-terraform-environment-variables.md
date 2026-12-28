---
created: 2026-12-23T06:28:24.059Z
updated: 2026-12-23T17:34:08.874Z
completed: 2026-12-23T17:34:08.875Z
---

# Helper script for Terraform environment variables

One command that sets GOOGLE_PROJECT=anyhoo-infra and SENTRY_AUTH_TOKEN (read from sops) and runs init/plan/apply, so nobody has to remember the exports. Part of docs/plans/terraform_infrastructure.md; follows PR https://github.com/Anyhoosolutions/flutter_platform_kit/pull/299

## Sub-tasks

- [x] terraform/scripts/tf.sh wrapper (init, plan, apply with saved plan)
- [ ] Read the Sentry token from sops without printing it
- [x] Document in README

## History

- type: created
  date: 2026-12-23T06:28:24.059Z
  column: Backlog
  fromProgress: 0
  toProgress: 0
- type: moved
  date: 2026-12-23T16:49:05.219Z
  fromColumn: Backlog
  toColumn: Review
- type: moved
  date: 2026-12-23T17:34:08.874Z
  fromColumn: Review
  toColumn: Done
