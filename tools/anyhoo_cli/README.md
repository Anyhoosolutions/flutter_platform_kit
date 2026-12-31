# anyhoo_cli

`anyhoo`: one command line for the everyday tasks of Anyhoo projects.

## Install

```bash
dart pub global activate --source git \
  https://github.com/Anyhoosolutions/flutter_platform_kit \
  --git-path tools/anyhoo_cli
```

## Commands

| Command | What it does |
|---|---|
| `emulator start [--import dir] [--export-on-exit] [-- firebase args]` | Starts the emulators with the project's environment. `--dry-run` prints it. |
| `emulator stop` / `emulator status` | Stops this project's emulators (through the emulator hub) / shows the ports. |
| `emulator host` | Writes `config/emulator.local.json` with this machine's address, for phones. |
| `goldens update` / `goldens check` | Regenerates or compares the golden images. |
| `health [dir...] [--all] [--json] [--min N]` | Anyhoo Central's health score, run from your `anyhoocentral` checkout (listed in your config). Leaves out deploy history and open PRs. |
| `open [name...] [--browser b] [--profile p]` / `open --list` | Opens the project's websites. |
| `doctor` | Checks tools, Java and ports. |
| `data export` / `data import [users\|firestore]` / `data save` | Emulator data as JSON, or with the emulators' own export. |
| `test [suite...]` | `unit`, `functions`, `rules`, `triggers`; `e2e` or `all` when asked. `--list` shows them. |
| `run web\|macos\|android\|ios [-d device]` | Runs the app against the emulators. |
| `script [name]` | The project's own `commands:`. |
| `secrets init` / `encrypt` / `decrypt [--tags] [--config]` | SOPS files listed in `scripts/secrets-config.txt`. A failure leaves files as they were and exits 1. |
| `deploy …` | Everything `anyhoo_deploy` does. |
| `new <folder> …` | An app from the starter template. |
| `each [--shell] <command>` | The same command in every workspace project. |
| `kanban list [--all] [--done] [--exclude column] [--json]` | The cards of this board, or of every workspace project. |
| `kanban move [project:]<code> <column>` | Moves a card. `kanbn` works as an alias. |

## Project config: `.anyhoo/project.yaml`

```yaml
app_directory: apps/app          # where the Flutter app is (default: the root)

emulator:
  project: demo-my-app           # required
  region: us-central1            # default
  java_version: 21               # macOS: sets JAVA_HOME
  env:                           # passed to the emulators as they are
    NODE_ENV: development
  functions:                     # variable: function name, turned into its local URL
    DART_HTTP_FUNCTION_URL: accept-invite
  env_files:                     # written before starting (removes a sibling .env.local)
    functions-triggers/.env.demo-my-app: [DART_HTTP_FUNCTION_URL]
  firebase_tools: 16.0.1         # run this version with npx (default: the installed one)

goldens:
  directory: test/goldens        # default when it exists
  tags: golden                   # default

run:
  target: lib/app/main/main.dart # default
  devices:                       # names for `run android -d <name>`
    pixel: 47051FDAP00524
tests:                           # add or replace a suite
  e2e: scripts/commands/run_patrol_tests.sh
commands:                        # for `anyhoo script`
  golf-courses: dart run scripts/commands/add_golf_courses_json.dart

urls:                            # besides the ones worked out below
  sentry: https://…
```

Ports come from `firebase.json`. `open` also knows the Firebase console of each
flavor in `deploy.yaml` (`console-<flavor>`; `console` is the default flavor),
the `emulator` UI and the pull requests (`prs`).

## Kanban codes

A card's code is the first three letters of a hash of its file name, so it does
not change when other cards are added. Two cards that share them both show four.
Renaming a card's file gives it a new code. `move` calls `kanbn` (or `npx
@basementuniverse/kanbn`) in the repository's main checkout.

## Your own config: `~/.config/anyhoo/config.yaml`

```yaml
browser: chrome            # chrome, firefox, edge, brave, helium or safari (default: the system's)
profile: Default           # as the browser shows it
projects:                  # for `--all`, `project:` and `each`
  - path: ~/dev/glimpseandnudge
    profile: Flutter coding   # browser and/or profile just for this one
  - ~/dev/hazardplay
```

A project's name is its folder's name.
