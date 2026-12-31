# Changelog

## 0.10.4

- `package:anyhoo_deploy/secrets.dart`: encrypt and decrypt in Dart, used by `anyhoo secrets`. Deploys still run
  the decrypt script, which now exits 1 when a file fails to decrypt instead of carrying on with an empty one.

## 0.10.3

- `package:anyhoo_deploy/cli.dart` exposes `runAnyhooDeploy`, so `anyhoo deploy` (tools/anyhoo_cli) runs the same
  code. No behaviour change.

## 0.10.2

- Deploy worktrees are no longer reused. `build` and `release` remove a
  leftover worktree and create a fresh one, and `release` / `deploy` remove it
  again after a successful run. `build` keeps it so `deploy` can upload its
  output; a failed run keeps it for inspection. The cost is a cold
  `.dart_tool` / `build/` on every deploy.

## 0.10.1

- Says where it deploys: `plan` / `--dry-run` print a `Deploys:` line (the
  worktree path and commit, "created on first use" if it is new, or the current
  directory with `--in-place`) and add a `deployFrom` object to the JSON plan.
  A real run starts with a `log` event carrying the same path, so it lands in
  the deploy log. Dry runs create nothing and now accept `--commit`; under
  GitButler without it the plan notes that `--commit` is needed.

## 0.10.0

- `build`, `deploy` and `release` now deploy from a **separate git worktree**
  by default (`<repo parent>/.anyhoo-worktrees/<repo>`), checked out at one
  commit. A deploy no longer collides with a running Firebase emulator, whose
  `build_runner watch` holds the lock on `.dart_tool` in the main checkout,
  and it never includes uncommitted changes. The worktree is reused, so
  `.dart_tool` and `build/` stay cached.
  - `--commit <hash|branch|tag>` picks the commit (default `HEAD`). Under
    GitButler `HEAD` is the workspace merge, so `--commit` is required there;
    a branch tip includes the branches it is stacked on and nothing from other
    applied branches.
  - `--in-place` deploys the current directory as before. CI (`CI=true`),
    `plan` and `--dry-run` always do.
  - `--worktree-dir` chooses another folder. `deploy` (upload only) uses the
    existing worktree where `build` ran.
- Age key lookup for the worktree, which has only committed files: `age-key.txt`
  in the checkout, `SOPS_AGE_KEY` / `SOPS_AGE_KEY_FILE`, `secrets.age_key_file`
  (new, optional), `age-key.txt` in the main checkout, then
  `~/.config/anyhoo/<project>-age-key.txt`. Each project has its own key, so
  there is no shared default. A warning lists what was searched if none exists.

## 0.9.0

- New `macosTestflight` target (config section `macos_testflight`): `flutter
  build macos`, `xcodebuild archive`, a check that the archive kept the
  plain build's exported symbols, `xcodebuild -exportArchive` for a signed
  `.pkg`, then `xcrun altool --upload-package --type macos`. Local only
  (rejected in `tag_deploys`), same `ASC_KEY_ID` / `ASC_ISSUER_ID` and build
  number lookup as `testflight`.

## 0.8.0

- `testflight` looks up the latest TestFlight build number through the App
  Store Connect API (same `ASC_KEY_ID` / `ASC_ISSUER_ID` / `.p8` as altool) and
  uses `max(latest, pubspec) + 1`; `--build-number` is now optional, and is
  checked against the latest when given. If the lookup is impossible and no
  number is given, the deploy stops instead of guessing.
  **Config change:** `testflight.bundle_id` is now required.

## 0.7.0

- New `testflight` target: `flutter build ipa --export-options-plist ...`, then
  `xcrun altool --upload-app` to App Store Connect. Local only (rejected in
  `tag_deploys`). Needs `ASC_KEY_ID` / `ASC_ISSUER_ID` and `--build-number N`
  (App Distribution cannot number TestFlight builds). `testflight.build_env`
  (`KEY=value` list) is set for the build so an Xcode project can switch to its
  App Store provisioning profiles.

## 0.6.0

- New `macos` target: `flutter build macos`, then install the `.app` into
  `macos.install_dir` (default `/Applications`), replacing any installed copy.
  Local only; not allowed in `tag_deploys`. `macos.flavor` selects an Xcode
  flavor so a staging app can sit beside prod.

## 0.5.0

- New stamp `APP_COMMIT_SHORT`.
- `backend.stamp_file`: a Dart file the backend deploy overwrites with the
  version stamp (`const deployedVersion = {...}`) right before `firebase
  deploy` and restores with `git checkout` right after, even when the deploy
  fails. For Dart functions, which the Firebase CLI compiles itself and which
  therefore cannot take `--dart-define`.

## 0.4.0

- Every deploy (success or failure) is also recorded as a **GitHub
  Deployment** in the environment `<flavor>-<target>` (e.g. `prod-android`),
  with the commit, version label, record tag, CI run link and, for hosting, the
  site URL. GitHub's Deployments page / API then answers "what is live where,
  since when". Best effort: a missing `gh` login, token or permission only adds
  a warning. Turn off with `github_deployments: false`.
  Locally it uses your `gh` login; in CI it needs `deployments: write`.

## 0.3.0

- Backend: `backend.functions:` is a list of codebases (`path`, `install`,
  `build`) and `backend.experiments` enables Firebase CLI experiments
  (e.g. `dartfunctions`). **Config change:** replaces the single
  `functions_path/install/build` keys.
- `flutter.pub_get` (default true) and `before_build:` hook commands.
- `--firebase-force` passes `--force` to the backend deploy.
- Deploy record includes the deployed `url` (hosting).
- `matrix` entries carry runner, Flutter version/channel, java and node flags.
- New reusable workflow `reusable-anyhoo-deploy.yml`.

## 0.2.0

- `build`, `deploy` and `release` commands (+ `--dry-run`, `--json` events,
  `--force`), a build manifest, and a deploy record written for successes *and*
  failures. `matrix` emits the GitHub Actions job matrix.
- Mobile build numbers resolved from App Distribution (service account REST
  API) with the previous fallback rules.
- New `remoteconfig` target with a guard against overwriting console changes.
- More build stamps: flavor, Firebase project, dirty flag, build source, CI run
  id, release id, tool version.
- Hosting deploys use an isolated one-target `--config`.
- **Config change:** `secrets.decrypt_script` is replaced by `secrets.decrypt`
  and `secrets.config_file`; the shared `sops_secrets/decrypt-secrets.sh` is
  used (no per-repo copy).
- `sops_secrets/decrypt-secrets.sh`: `--tags` and `--config`, and an optional
  tags column in `secrets-config.txt`.

## 0.1.0

- Initial version: `.anyhoo/deploy.yaml` schema v1 with validation, version
  and build-number resolution, trigger/record tags, release notes, and the
  `validate`, `plan`, `version`, `notes` and `tag` commands.
