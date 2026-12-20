---
created: 2026-12-19T02:14:34.570Z
started: 2026-12-19T02:14:34.570Z
updated: 2026-12-19T02:16:21.306Z
---

# Make anyhoo_models a pure Dart package

Remove leftover Flutter SDK dependency from anyhoo_models; it only holds plain data models.

PR: https://github.com/Anyhoosolutions/flutter_platform_kit/pull/241

## Sub-tasks

- [x] Edit pubspec to drop flutter, use lints
- [x] Verify dart pub get, analyze and build_runner
- [x] Check dependents still resolve

## History

- type: created
  date: 2026-12-19T02:14:34.570Z
  column: In Progress
  fromProgress: 0
  toProgress: 0
- type: moved
  date: 2026-12-19T02:16:21.306Z
  fromColumn: In Progress
  toColumn: Review
