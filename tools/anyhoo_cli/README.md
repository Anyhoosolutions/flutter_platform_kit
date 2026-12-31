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
| `goldens update` / `goldens check` | Regenerates or compares the golden images. |
| `open [name...]` / `open --list` | Opens the project's websites. |
| `doctor` | Checks tools, Java and ports. |
| `kanban list [--all] [--done] [--json]` | The cards of this board, or of every workspace project. |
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

goldens:
  directory: test/goldens        # default when it exists
  tags: golden                   # default

browser_profile: Flutter coding  # Chrome profile for `open` (macOS)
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

`--all` and `project:` use `~/.config/anyhoo/workspace.yaml`:

```yaml
projects:
  - ~/dev/glimpseandnudge
  - ~/dev/hazardplay
```

A project's name is its folder's name.
