---
created: 2026-12-23T06:28:23.485Z
---

# Migrate Sentry alert to sentry_alert

sentry_issue_alert is deprecated in jianyuan/sentry 0.19; move modules/sentry_project to sentry_alert with monitor ids (sentry_project_error_monitor data source). Part of docs/plans/terraform_infrastructure.md; follows PR https://github.com/Anyhoosolutions/flutter_platform_kit/pull/299

## Sub-tasks

- [ ] Write sentry_alert version of the new-issue alert
- [ ] Check against a throwaway Sentry project
- [ ] Bump the provider pin if needed

## History

- type: created
  date: 2026-12-23T06:28:23.485Z
  column: Backlog
  fromProgress: 0
  toProgress: 0
