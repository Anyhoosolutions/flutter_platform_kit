---
created: 2026-12-23T06:28:24.287Z
updated: 2026-12-23T18:46:24.192Z
started: 2026-12-23T17:34:10.038Z
---

# Wire glimpseandnudge staging to the new Firebase project

Staging firebase_options, google-services.json and plist are placeholders; .firebaserc staging hosting targets point at prod sites. Take values from terraform output. Then first staging deploy via anyhoo_deploy, staging Sentry project, and manual steps in terraform/README.md (OAuth client, SHA fingerprints, App Distribution testers). Part of docs/plans/terraform_infrastructure.md; follows PR https://github.com/Anyhoosolutions/flutter_platform_kit/pull/299

## Sub-tasks

- [x] Staging firebase_options and google-services.json from terraform output
- [x] Fix .firebaserc staging hosting targets
- [ ] Staging Sentry project and DSN secret
- [x] First staging deploy (rules, indexes, functions, hosting, Remote Config)
- [ ] Manual steps: Google OAuth client, SHA fingerprints, testers group
- [x] Put the shared Sentry project's DSN into config/prod.json and config/staging.json (staging reuses the prod project, environment = flavor)
- [ ] Staging manual steps left: Google OAuth client (Google sign-in), Android SHA fingerprints, then re-fetch google-services.json

## History

- type: created
  date: 2026-12-23T06:28:24.287Z
  column: Backlog
  fromProgress: 0
  toProgress: 0
- type: moved
  date: 2026-12-23T17:34:10.038Z
  fromColumn: Backlog
  toColumn: In Progress
