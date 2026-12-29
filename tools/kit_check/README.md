# kit_check

Checks that every feature kit package meets the kit standard in `docs/feature-kit-anatomy.md`. Standard library
Python, no install step.

```
python3 tools/kit_check/kit_check.py               # fail on any gap that is not waived
python3 tools/kit_check/kit_check.py --no-waivers  # list every gap, including waived ones
python3 -m unittest discover -s tools/kit_check    # test the checker
```

CI runs it in `.github/workflows/kit_standard.yml` on pull requests that touch `packages/`.

## Layout and moving packages

A kit's members live in `packages/kits/<kit>/<member>` (`models`, `functions`, `flutter`); the checker finds them from
`kits.json`. `kit_paths.py` knows that layout:

```
python3 tools/kit_check/kit_paths.py map                         # package name -> directory
python3 tools/kit_check/kit_paths.py rewrite-repo                # fix path dependencies in this repo after a move
python3 tools/kit_check/kit_paths.py rewrite-consumer FILE...    # fix `path: packages/<name>` git dependencies in an app
```

`rewrite-consumer` is for apps that depend on this repo by git: run it in the commit that bumps `ref` to a commit with
the kit layout. It only touches `path:` lines under a `flutter_platform_kit` git `url:`, and running it twice is safe.

## What is checked

`kits.json` lists each kit and its members: `models`, `functions` and `flutter`. A kit only lists the members it has.

| Rule | Applies to | Passes when |
|---|---|---|
| `entry-file` | every member | `lib/<package>.dart` exists and exports the public API |
| `readme` | every member | `README.md` exists |
| `readme-section:<title>` | see below | the README has a `##` or `###` heading starting with the title |
| `tests` | every member | `test/` has at least one `*_test.dart` |
| `fakes` | `flutter` | every `abstract class *Repository` has a `Fake*` or `InMemory*` class implementing it in `lib/` |
| `seam` | `flutter`, `functions` | `flutter`: a class extends `AnyhooFeature`. `functions`: an exported `Future<Response> Function(Request) <name>Handler(...)` |
| `rules-fragment` | kit's `rules` list | each named fragment exists in `anyhoo_firestore_rules/fragments/` or in the models package's `rules/fragments/` |

README sections: every member needs **What is in it** and **Using it**. `flutter` and `functions` members also need
**What the app must supply** (interfaces to implement, config values). `models` members also need **Collections**
(which Firestore collections the kit owns; write "None" if it owns none).

## Waivers

A gap that is known and not fixed yet goes in `kits.json` with a reason:

```json
"waivers": { "anyhoo_settings": { "seam": "Not an AnyhooFeature yet.", "readme-section:*": "README predates the standard sections." } }
```

A rule ending in `*` covers every rule with that prefix. The check fails if a waiver is no longer needed, so
fixing a gap means deleting its waiver in the same PR. The waivers are the list of remaining work.

## Adding a kit

Add it to `kits.json` and make it pass, or waive what is missing with a reason. Do not widen a waiver to hide a new gap.
