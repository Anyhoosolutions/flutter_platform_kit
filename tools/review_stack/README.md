# review_stack

Quiet verification for a stack of PRs (see the `review-stack` skill). It checks the base branch as a baseline, then every level in its own git worktree, and prints one table of **new** analyzer issues and **new** test failures.

    python3 tools/review_stack/verify_stack.py --base main level-1 level-2 level-3

Put a `.review-stack.json` in the repo root (copy `review-stack.flutter.json` and change the paths). Each check command prints one line per problem and an optional `PASSED <n>` line; `$REVIEW_STACK_DIR` is the directory of these scripts. Full logs go to `.review-stack/logs/` (add it to `.gitignore`); stdout stays one table.

- Use the Flutter SDK that `pubspec.lock` requires. A newer one can fail `pub get`.
- Golden-image tests that fail outside the CI image fail on the baseline too, so they are never counted as new.
- Exit code is 1 when any level has new problems.
