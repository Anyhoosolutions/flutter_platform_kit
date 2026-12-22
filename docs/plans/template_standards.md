# Plan: template and standards fixes (no new package)

These belong in the `anyhoo_app_starter` template (repo `anyhoocentral`) and then in each app. They come from the
comparison and are not code sharing, so no kit package is involved. Most were judged by filename only, so check each
one in the app before acting.

## Missing from some apps

- listwhatever lacks the deploy workflow, `.anyhoo/deploy.yaml`, `format_dart.sh`, `mcp.json` and `dart_test.yaml`.
- `docs/quotas.md` is missing in three apps. `docs/remote_config.md` is missing in two.
- glimpseandnudge has no `.cursorignore`. clubstack has no `slang.yaml`. anyhoobeam has no vitest config for rules tests.
- Only glimpseandnudge's CLAUDE.md has the "one task per session / branch" rule that the template has.
- The template's `deploy_*.sh` scripts were dropped in three apps in favour of `.anyhoo/deploy.yaml`; make the
  template match so new apps start from the right one.

## Missing from all apps (judged by filename)

- A PR workflow that runs `flutter analyze` and `flutter test` (shucked has only `manual-tests.yml`).
- `.claude/settings.json` with allowed commands.
- A dependabot config and a PR template.

## Dependency drift

- Sentry: 10.7 (anyhoobeam, glimpseandnudge), 9.29 (listwhatever). `anyhoo_telemetry` (PR #242) fixes this once adopted.
- listwhatever has newer majors of `device_info_plus`, `package_info_plus` and `flutter_secure_storage`; anyhoobeam uses
  `file_picker` 7 (patched under `third_party`). Decide one set of versions and put it in the template.
- Kit pins: three different refs across apps (`7ae79e55`, `caa27b7c`, `96df3c3c`), and listwhatever pins
  `screenshot_kit` and `anyhoo_map` separately. Write a small script (`tool/bump_kit.sh <ref>`) that updates every kit
  dependency in one app together, and put it in the template.

## Steps

1. Work in the template repo; one PR for the template files.
2. Then a PR per app that copies what is missing. Each app's CLAUDE.md says cloud sessions must not edit `.kanbn`.
3. Do not enable a CI workflow that deploys; only analyze and test.
