## 0.3.0

* **Breaking for apps that include them:** the `collaboration` and `notifications` fragments now ship with their kits
  (`anyhoo_collaboration_models` and `anyhoo_notifications_models`, in `rules/fragments/`). An app that writes
  `// @include collaboration` or `// @include notifications` must have that package resolved, which it does when it
  uses the kit. The marker and the generated output are unchanged. `auth` and `access_ids` stay here.
* Their emulator tests moved into the kits (`rules-tests/`). `npm test` here still runs them all.

## 0.2.0

* The build now also reads fragments from `rules/fragments/` in every package of the app's package config, so a kit can
  ship its own rules fragment. Names stay flat; a name provided by two packages fails the build and can be picked with
  `// @include <package>:<name>`.
* `--list` prints the available fragments and their packages.
* Output for apps that only use the bundled fragments is unchanged.

## 0.1.0

* Fragment bundler: `// @include <name>` markers, `// Needs:` dependencies, `--check` for CI.
