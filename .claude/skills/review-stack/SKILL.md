---
name: review-stack
description: Turn a big change into a stack of small, separately reviewable PRs with a reading guide, and verify every level against main. Use when a branch or PR is too big to review comfortably (roughly more than 400 changed lines of real code, or more than ~30 files), when the user asks to split, stack or "make this easier to review", or before opening a large PR.
---

# Review stack

Goal: a reviewer can read each PR in one sitting, in an order that follows the flow of the change, and knows what to read, skim or skip. Reviewers see the diff alphabetically on GitHub; this skill fixes that with small PRs, written guides and checked levels.

## 1. Decide the levels

1. Read the whole diff first. List what changes by *purpose*, not by file.
2. Cut it into 4–9 levels, ordered so each level only depends on earlier ones (models, then storage and rules, then UI, then new features). Target 100–600 changed lines of real code per level.
3. Pull these out as their own level, whatever their size:
   - generated files, mass renames and data (JSON, fixtures): label them **skip/skim** so they never hide real code;
   - docs and plans;
   - anything risky (security rules, migrations, deletes): a small level of its own.
4. **Every level must build and pass the checks on its own.** Fix stale tests in the level that breaks them, not in a later one. Do not leave "fix" commits or merge commits that a reader has to combine with an earlier level.
5. Linear history: replay onto `main` commit by commit (cherry-pick). Never rewrite history someone else already reviewed or pushed; build the stack on new branches, and say so.

Branches: `<topic>-1-<name>` … `<topic>-N-<name>`. Level 1 is based on `main`, level N on level N-1.

## 2. Verify every level against main

Run `verify_stack.py` (Flutter repos: `tools/review_stack/` in flutter_platform_kit; needs a one-time `.review-stack.json`). It checks `main` first as the **baseline**, then each level in its own git worktree, and prints one quiet table:

| Level | New issues | New failures | Passed | Failed (also on main) |

- Only **new** problems versus `main` count; failures that already exist on `main` are listed as the baseline, not blamed on the stack.
- Output stays one table plus the names of new problems. Never print full analyzer or test logs; they go to files under `.review-stack/logs/`. This keeps long runs cheap.
- The run can take an hour: run it in the background, in parallel worktrees, and do not poll it.
- Say plainly in the PRs what was **not** run (emulator tests, device, integration tests).

## 3. Write the PRs

Every PR description uses the same shape:

```
Stack: PR 3 of 8 · overview and merge order in #<last PR> · previous #<n> · next #<n>

## What and why        (2–4 sentences, plain language)
## Read / Skim / Skip  (table: area, files, lines, how to treat it)
## Reading order       (numbered; link to the code, not the diff, with the exact lines to read)
## Before and after    (behaviour a user or caller would notice; omit if none)
## Where to look hardest (risks, ranked)
## Verified            (the table row for this level, plus what was not run)
- [ ] checklist of steps (tick as done)
```

Rules:
- **Overview lives in the last PR**, not in an extra PR. It adds a stack map (one row per PR: purpose, size, risk, merge order) and the combined risks. Every other PR links to it in its first line.
- Link to code at a commit SHA (`blob/<sha>/path#Lnn`), never to a moving branch.
- Exact line counts come from `git diff --shortstat`, not estimates.
- One PR per purpose. Do not reference several commits for one topic.
- End with the attribution lines the repo or harness requires.

## 4. Open and merge

1. Push all branches, open **draft** PRs, each with base = the previous level's branch.
2. **Tell the reviewer the merge order up front**: bottom-up. Merging the top PR only merges it into its own base branch, not into `main`. After each merge, retarget the next PR to `main` (or rely on the head-branch auto-delete that retargets it). Do not squash-merge level 1 if later levels extend files it created: that causes add/add conflicts. Use merge commits or rebase-merge for stacks.
3. If a PR got merged out of order, do not undo it. Merge `main` into the affected branch with `-s ours` only when the trees are known identical (check with `git diff <tested tip> main`), then retarget.
4. Review answers: reply on the thread; keep follow-ups that need a code change in one small cleanup PR on top of `main`.
5. Never merge or approve for the user.

## 5. What good looks like

- The reviewer never has to combine two commits to understand one change.
- Every table row says what to do (read / skim / skip), and the "Skip" rows are really safe to skip because a test ties them to the source (for example, a test that asserts catalog JSON equals the compiled data).
- Every level has a verified table row and an honest list of what was not run.
