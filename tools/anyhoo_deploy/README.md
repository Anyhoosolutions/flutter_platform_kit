# anyhoo_deploy

Build, deploy, roll back and record Anyhoo Flutter apps from **one config file**
(`.anyhoo/deploy.yaml`), so the terminal, the Anyhoo Central app and GitHub
Actions all run the same code.

> **Status: step 1 of the rollout.** Config, versioning, build numbers, tags,
> release notes and `plan` (dry run) work. Commands that execute a plan
> (`build`, `deploy`, `release`, `rollback`) come next; see
> [Roadmap](#roadmap).

## Install

```bash
dart pub global activate --source git \
  https://github.com/Anyhoosolutions/flutter_platform_kit \
  --git-path tools/anyhoo_deploy
```

Pin a tag or commit in CI (`--git-ref`) rather than following `main`.

## Commands

| Command | What it does |
|---|---|
| `validate` | Checks `.anyhoo/deploy.yaml` and lists *every* problem (unknown keys, missing fields, leftover `<FILL_IN>`). |
| `plan -t <target> [-f <flavor>]` | Prints the exact steps and commands a deploy would run. Executes nothing. `--json` for machines. |
| `version [--bump major\|minor\|patch]` | Shows or bumps the semver in the app's `pubspec.yaml`. |
| `notes -t <target> [-f <flavor>]` | Release notes: first-parent changes since the last deploy of that target + flavor. |
| `tag <tag>` | Explains what a trigger tag would deploy. |

Targets: `android`, `ios`, `web`, `backend`, `widgetbook`.
All commands take `--root` (repo root) and `--config` (default `.anyhoo/deploy.yaml`).

## Config

See [`example/deploy.yaml`](example/deploy.yaml). The repo owns its setup:
flavors (usually `prod` and `staging`), per-platform Firebase app ids, hosting
targets, tester groups and which targets a plain version tag deploys. Typos are
errors, not silently ignored. Fields a generator could not fill in are written
as `<FILL_IN>`; `validate --allow-placeholders` accepts them for a fresh file.

## Versions

- **Semver** comes from the app's `pubspec.yaml` (`version: 1.2.3+45`); use
  `version --bump minor` to move on.
- **Mobile build number** = `max(latest in App Distribution, pubspec build) + 1`.
  An explicit `+N` (on a tag or `--build-number`) must be higher than the
  latest release. If App Distribution can't be read, it falls back to
  `pubspec build + run number` and says so. *(The App Distribution lookup
  arrives with the executing commands; until then pass `--latest-build`.)*
- **Web / backend / widgetbook** have no build number; they are identified by
  UTC minute + commit: `1.2.3+202612070509.abc1234`.
- The build is stamped with `--dart-define` (no file is rewritten):

  ```dart
  const version = String.fromEnvironment('APP_VERSION');
  const build   = String.fromEnvironment('APP_BUILD_NUMBER'); // mobile only
  const commit  = String.fromEnvironment('APP_COMMIT');
  const branch  = String.fromEnvironment('APP_BRANCH');
  const built   = String.fromEnvironment('APP_BUILD_DATE');
  ```

## Tags

**Trigger tags** are a human's intent to deploy:

| Tag | Deploys |
|---|---|
| `v1.2.3` | everything in `tag_deploys` |
| `android_v1.2.3`, `ios_v…`, `web_v…`, `backend_v…`, `widgetbook_v…` | only that platform's `tag_deploys` entries |
| `ios_v1.2.3+99` | …with build number 99 (must beat the latest release) |

**Record tags** are written by the tool after a deploy and never trigger
anything: `deployed/<target>/<flavor>/<version>`. They mark the last deployed
commit (for release notes) and are what rollback will use.

Release notes use first-parent history, so both squash merges (`Title (#12)`)
and merge commits (`Merge pull request #12`) give one line per PR.

## Development

```bash
dart pub get
dart analyze
dart test
```

This package is intentionally **outside** the repo's melos workspace so it
resolves without a Flutter SDK.

## Roadmap

1. ✅ Config, versions, build numbers, tags, release notes, `plan`.
2. `build`, `deploy`, `release` (+ `--dry-run`), `matrix`, App Distribution
   lookup, `--json` event stream; slim the reusable workflows onto it.
3. Move shucked and anyhoocentral onto it; retire the old scripts.
4. Records (record tags, GitHub Deployments, failures), `rollback`, health score.
5. iOS in CI.
6. Starter-template config and workflows.
7. Play Store, App Store, TestFlight.
