---
created: 2026-12-26T14:10:35.043Z
started: 2026-12-26T14:10:35.043Z
updated: 2026-12-26T14:30:51.928Z
completed: 2026-12-26T14:30:51.928Z
---

# Expose collaboration function handlers (functions seam)

Kits expose plain HTTP handlers and the app keeps a literal onRequest per function, because firebase_functions builds functions.yaml from the app's own source only. First kit: collaboration (acceptInviteHandler, syncCollaborationAccessHandler); internalOnly and readJson in anyhoo_functions_core. See docs/feature-kit-anatomy.md.

PR: https://github.com/Anyhoosolutions/flutter_platform_kit/pull/308

## Sub-tasks

- [x] Create anyhoo_functions_runtime with FunctionsContext, AnyhooFunctions and a test fake
- [x] Add AppVersionFunctions
- [x] Add CollaborationFunctions in anyhoo_collaboration_functions
- [x] Tests, README and changelogs
- [ ] Pilot in glimpseandnudge (separate step, asks first)
- [x] Rework to plain handlers (no anyhoo_functions_runtime)

## History

- type: created
  date: 2026-12-26T14:10:35.043Z
  column: In Progress
  fromProgress: 0
  toProgress: 0
- type: moved
  date: 2026-12-26T14:16:46.762Z
  fromColumn: In Progress
  toColumn: Review
- type: moved
  date: 2026-12-26T14:30:51.928Z
  fromColumn: Review
  toColumn: Done
