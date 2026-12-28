# anyhoo_deploy

Build, deploy, roll back and record Anyhoo Flutter apps from **one config file**
(`.anyhoo/deploy.yaml`), so the terminal, the Anyhoo Central app and GitHub
Actions all run the same code.

> **Status: steps 1-2 of the rollout.** Config, versions, tags, release notes,
> `plan`, and the executing commands `build`, `deploy` and `release` work.
> GitHub Deployments records work (0.4.0). Rollback, the health score and the
> template come next; see [Roadmap](#roadmap).

## Install

```bash
dart pub global activate --source git \
  https://github.com/Anyhoosolutions/flutter_platform_kit \
  --git-path tools/anyhoo_deploy
```

Pin a tag or commit in CI (`--git-ref`) rather than following `main`.

## Deploying from a worktree

On a developer machine `build`, `deploy` and `release` deploy a **commit**, from
a separate git worktree, not the folder you are standing in:

```
anyhoo_deploy release -t backend -f prod                 # HEAD of the current branch
anyhoo_deploy release -t backend -f prod --commit 1a2b3c4 # any hash, branch or tag
anyhoo_deploy release -t backend --in-place               # this directory, as it is
```

Why: with the emulators running, `build_runner watch` holds the lock on
`.dart_tool`, so a deploy's own `build_runner build` waits for it forever. A
worktree has its own `.dart_tool`, so you can keep the emulators (and their
data) running while you deploy. It also means uncommitted work never ships by
accident.

- The worktree lives in `<repo parent>/.anyhoo-worktrees/<repo>`. Every
  `build` / `release` starts from a fresh one (a leftover is removed first, so
  no cached `.dart_tool` or `build/` carries over). `release` and `deploy`
  remove it again once they succeed; `build` keeps it for the `deploy` that
  uploads its output, and a failed run keeps it to look at. Change the folder
  with `--worktree-dir`.
- `--commit` takes a hash, branch or tag. A stacked branch's tip includes the
  branches below it. **Under GitButler `HEAD` is the workspace merge of every
  applied branch, so `--commit` is required;** pass the branch you want, and
  nothing from the other applied branches is included.
- `deploy` only uploads what an earlier `build` made, so it uses the existing
  worktree as it is, and rejects `--commit`.
- CI, `plan` and `--dry-run` use the current directory (`--in-place`).
- The plan (`Deploys:` line, `deployFrom` in `--json`) and the first line of a
  run say which worktree and commit will be deployed. A dry run creates nothing.
- Uncommitted changes are reported and left out. Only commits are deployed.
- Files that are git-ignored and not produced by the decrypt step are not in
  the worktree. Put anything the deploy needs in `secrets-config.txt`.

### The age key

The worktree has only committed files, so `anyhoo_deploy` finds the project's
key and exports `SOPS_AGE_KEY_FILE` for the decrypt step. In order:

1. `age-key.txt` in the checkout (what the decrypt script reads itself)
2. `SOPS_AGE_KEY` or `SOPS_AGE_KEY_FILE` in your environment
3. `secrets.age_key_file` in `.anyhoo/deploy.yaml` (`~` and paths relative to
   the main checkout work)
4. `age-key.txt` in the main checkout, git-ignored
5. `~/.config/anyhoo/<project>-age-key.txt`, `<project>` being the main
   checkout's folder name

Every project has its own key, so there is deliberately no shared default
file. If nothing is found you get a warning that lists the places searched.

## Commands

| Command | What it does |
|---|---|
| `validate` | Checks `.anyhoo/deploy.yaml` and lists *every* problem (unknown keys, missing fields, leftover `<FILL_IN>`). |
| `plan -t <target>` | Prints the exact steps and commands a deploy would run. Executes nothing. |
| `build -t <target>` | Decrypts secrets, builds the artifact, writes `.anyhoo/build/manifest.json`. |
| `deploy -t <target>` | Uploads/publishes what `build` made (checking its sha256), tags the commit, records the result. |
| `release -t <target>` | `build` + `deploy` + record in one go. |
| `matrix --tag v1.2.3` | Emits the GitHub Actions job matrix for a tag or `--targets`. |
| `version [--bump major\|minor\|patch]` | Shows or bumps the semver in the app's `pubspec.yaml`. |
| `notes -t <target>` | Release notes: first-parent changes since the last deploy of that target + flavor. |
| `tag <tag>` | Explains what a trigger tag would deploy. |

Targets: `android`, `ios`, `testflight`, `macosTestflight`, `macos`, `web`, `backend`, `widgetbook`, `remoteconfig`.
Common options: `--root` (repo root), `--config`, `-f/--flavor`, `--tag`,
`--version`, `--build-number`, `--notes`/`--notes-file`, `--force`, `--json`.

`--dry-run` (on `build`, `deploy`, `release`) prints the plan and executes
nothing. It still does the real, read-only lookups it can (the App Distribution
build number, when the service account is present); otherwise the build number
is shown as unresolved.

`--json` prints the plan (dry run) or **one JSON event per line** while running
(`stepStarted`, `log`, `stepFinished`, `finished`); the Anyhoo Central app
renders those. In GitHub Actions a summary is appended to the run page.

Exit codes: `0` success, `1` failure (the failed step is named), `64` usage.

### Build, deploy, release

```
build    →  prepare + build            (decrypt secrets, flutter build…, manifest)
deploy   →  prepare + deploy + record  (release notes, upload/publish, tag, record)
release  →  all of it
```

`deploy` reads the manifest instead of recomputing anything, so a retried
upload ships **the same binary with the same build number**, and the deploy tag
points at the **built commit** even if HEAD has moved. Backend and Remote Config
have nothing to build and deploy straight from the tree.

Failures are recorded too: the record step always runs, writes
`.anyhoo/build/record.json` with `status: failed` and the failed step, and no
deploy tag is pushed.

### GitHub Deployments

After the record step, each deploy is also created as a GitHub **Deployment**
(environment `<flavor>-<target>`, e.g. `prod-android`, `prod-web`) with a
`success` or `failure` status. It carries the built commit, version label,
record tag, CI run link and (hosting) the site URL, so the repo's *Deployments*
page and `gh api repos/OWNER/REPO/deployments` show what is live where, and
since when. `record.json` stays a local/CI file; this is the durable record.

It is best effort: no `gh` login, no token with `deployments: write`, or an
unpushed commit only adds a warning to the record. Locally it uses your `gh`
login; in CI the reusable workflow passes `GITHUB_TOKEN` (the calling workflow
needs `permissions: deployments: write`). Disable with
`github_deployments: false`.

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

  | Define | Meaning |
  |---|---|
  | `APP_VERSION` | semver (`1.2.3`) |
  | `APP_BUILD_NUMBER` | mobile only |
  | `APP_COMMIT`, `APP_BRANCH` | what was built |
  | `APP_DIRTY` | `true` if built from uncommitted changes (not reproducible from the commit) |
  | `APP_BUILD_DATE` | UTC ISO-8601 |
  | `APP_FLAVOR`, `APP_FIREBASE_PROJECT` | which environment this build talks to |
  | `APP_BUILD_SOURCE` | `local` or `ci` |
  | `APP_CI_RUN_ID` | GitHub Actions run id (CI only) |
  | `APP_RELEASE_ID` | the deploy's record tag, e.g. `deployed/android/prod/1.2.3+46` |
  | `APP_TOOL_VERSION` | `anyhoo_deploy` version that built it |

  ```dart
  const version = String.fromEnvironment('APP_VERSION');
  const dirty   = bool.fromEnvironment('APP_DIRTY');
  ```

  Everything stamped ships inside the binary, and for web that is public, so
  nothing private goes in (no hostnames, user names, paths or repo URLs; only
  the run *id*, not its URL).

## Remote Config

`remoteconfig` is its own target, not a backend product: it changes live app
behaviour immediately.

- Publishing (`firebase deploy --only remoteconfig`) **replaces the entire live
  template**. Parameters, conditions or groups that exist only in the console are
  removed.
- So `deploy` first **compares the live template with the template as of the
  last deploy** (found via the `deployed/remoteconfig/<flavor>/*` tag). If
  someone edited the console since, it stops and lists what would be lost.
  Pull those changes into the template, or pass `--force` to overwrite (the
  overwritten changes are recorded as a warning).
- Each flavor can have its own template file (`flavors.<f>.remoteconfig.template`),
  since staging and prod are separate Firebase projects. A generated one-file
  `firebase.remoteconfig-deploy-<flavor>.json` points the CLI at it.
- Not yet: `rollback` (Remote Config keeps its own version history, so rollback
  will use `firebase remoteconfig:rollback`).

## TestFlight

`anyhoo_deploy release -t testflight` builds an IPA with the configured
`export_options_plist` and uploads it with `xcrun altool`. Set `ASC_KEY_ID` and
`ASC_ISSUER_ID` (the `.p8` key lives in `~/.private_keys`). The build number is
`max(latest TestFlight upload, pubspec build) + 1`, read from App Store Connect
by `testflight.bundle_id`; pass `--build-number N` to override (it must beat the
latest). With no credentials and no `--build-number` the deploy stops.
`build_env` is passed to the build, e.g. `SIGNING_PROFILE_KIND=appstore`, which a
project can use in `PROVISIONING_PROFILE_SPECIFIER` to choose App Store over
ad-hoc profiles. Local only, like `macos`.

`anyhoo_deploy release -t macosTestflight` does the same for the Mac app, using
the `macos_testflight` section (`bundle_id`, `export_options_plist`, `flavor`;
optionally `scheme` and `configuration`, default `Release`). It runs
`flutter build macos`, `xcodebuild archive`, checks that the archive kept every
global symbol the plain build exports, runs `xcodebuild -exportArchive` for a
signed `.pkg`, and uploads that with `xcrun altool --upload-package --type macos`.
Build numbers are looked up the same way, across both platforms of the app.

The symbol check exists because archiving strips global symbols, and plugins
that find their native code with `dlsym` (e.g. `desktop_drop`) then crash on
launch, but only in the TestFlight build. If it fails, set
`STRIP_STYLE = "non-global"` on the Runner target's Release configurations.
The app record needs the macOS platform added in App Store Connect first.

## macOS

`anyhoo_deploy release -t macos` builds the app and copies it into
`macos.install_dir` (default `/Applications`), quitting and replacing any
installed copy. It runs on your Mac only: a CI runner cannot install into your
`/Applications`, so `macos` is rejected in `tag_deploys` and has no trigger tag.
It has no build number (like web, the version label is date + commit), and it
still tags and records the deploy.

For a staging app that installs beside prod, give the flavor an Xcode scheme and
build configurations (`Debug-staging`, `Release-staging`, …) with their own
`PRODUCT_BUNDLE_IDENTIFIER` and `PRODUCT_NAME`, then set `macos.flavor: staging`.
A different bundle id is what lets macOS treat them as two apps.

## Secrets

Decryption uses the kit's shared script (`tools/sops_secrets/decrypt-secrets.sh`),
located next to this package. **There is no copy in your repo**, and it is
never fetched from a branch. Your repo only holds the mapping, normally
`scripts/secrets-config.txt`, as `|file|dir|` lines with an optional third
column of tags:

```
|firebase_service_account.json|.|
|GoogleService-Info.plist|apps/app/ios/Runner|ios|
|google-services.json|apps/app/android/app|android|
|GoogleService-Info.plist|apps/app/macos/Runner|macos|
```

A deploy passes the platform it needs (`--tags android`), so an Android build
on Linux skips the iOS files; untagged lines are always decrypted. If the
package was compiled (not run through `dart`), set `ANYHOO_SOPS_DECRYPT` to the
script's path.

## Tags

**Trigger tags** are a human's intent to deploy:

| Tag | Deploys |
|---|---|
| `v1.2.3` | everything in `tag_deploys` |
| `android_v1.2.3`, `ios_v…`, `web_v…`, `backend_v…`, `widgetbook_v…`, `remoteconfig_v…` | only that platform's `tag_deploys` entries |
| `ios_v1.2.3+99` | …with build number 99 (must beat the latest release) |

**Record tags** are written by the tool after a deploy and never trigger
anything: `deployed/<target>/<flavor>/<version>`. They mark the last deployed
commit (for release notes) and are what rollback will use.

Release notes use first-parent history, so both squash merges (`Title (#12)`)
and merge commits (`Merge pull request #12`) give one line per PR.

## Firebase CLI notes

- Hosting deploys use a generated one-target config next to `firebase.json`
  (`firebase.hosting-deploy-<target>.json`). The CLI otherwise validates every
  site's `public` directory, so deploying one site fails when another site's
  build output is missing. Add `firebase.*-deploy-*.json` and `.anyhoo/build/` to
  `.gitignore`.
- `firebase` (firebase-tools) and `flutter` must be on `PATH`.
- A pushed tag needs a remote called `origin` that you can push to; in GitHub
  Actions give the job `contents: write`.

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
2. ✅ `build`, `deploy`, `release`, `--dry-run`, `--json` events, `matrix`,
   App Distribution lookup, Remote Config target, extra build stamps, shared
   decrypt script with platform tags.
   *Still to do from this step:* slim the kit's reusable workflows onto the CLI
   (they need a real GitHub run to verify).
3. Move shucked and anyhoocentral onto it; retire the old scripts.
4. `rollback`, health score. (GitHub Deployments records: done in 0.4.0.)
5. iOS in CI.
6. Starter-template config and workflows.
7. Play Store, App Store, TestFlight.
