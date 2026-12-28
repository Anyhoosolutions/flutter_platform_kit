## 0.2.0

* The build now also reads fragments from `rules/fragments/` in every package of the app's package config, so a kit can
  ship its own rules fragment. Names stay flat; a name provided by two packages fails the build and can be picked with
  `// @include <package>:<name>`.
* `--list` prints the available fragments and their packages.
* Output for apps that only use the bundled fragments is unchanged.

## 0.1.0

* Fragment bundler: `// @include <name>` markers, `// Needs:` dependencies, `--check` for CI.
