# Claude instructions

## Task tracking (kanbn)

Every project keeps its tasks on a kanbn board in `.kanbn/`. Anyhoo Central's **Kanban** page reads the board
of every project (plus its GitHub pull requests) so I can see what is in progress across all my work.
Keep the board accurate as you work. This section is written to be copied into any project's `CLAUDE.md`
(or `~/.claude/CLAUDE.md`).

Columns, in order: `Backlog`, `Planned`, `In Progress`, `Review`, `Done`. Anyhoo Central matches titles that
contain "plan", "progress" or "review", so keep those words if a project renames a column.

Skip all of this for questions, research and trivial one-off edits. Do not create commits just for board changes.

### Local sessions (on my machine)

Run `kanbn` from the **main checkout** of the repo, not from a git worktree or a branch copy: board changes made
elsewhere are invisible until merged. The main checkout is the first path in `git worktree list`.
If `kanbn` is not installed, use `npx @basementuniverse/kanbn` instead.

**Starting work**
1. Read `.kanbn/index.md` and look for a task that fits (Planned, Backlog or already In Progress).
   If the repo has no board yet, create one first:
   `kanbn init -n "<project name>" -c Backlog -c Planned -c "In Progress" -c Review -c Done`
2. If one fits: `kanbn move <task-id> -c "In Progress"`. Add steps with `kanbn edit <task-id> -s "<step>"`.
3. If none fits, create one already in progress, with a checklist of concrete steps:
   `kanbn add -n "<short title>" -d "<one-line goal>" -c "In Progress" -s "<step 1>" -s "<step 2>"`
4. Tick each step as soon as it is really done, not in a batch at the end:
   `kanbn edit <task-id> -s "[x] <exact step text>"`. Add steps you discover along the way the same way.

**Ready for my review**
1. Open a draft PR. Put a plain-language summary in its description: what changed, why, how to verify,
   anything risky.
2. Add the PR link to the task. `kanbn edit -d` replaces the whole description, so read the current one first and
   send it back with the link appended: `kanbn edit <task-id> -d "<existing description>

   PR: <url>"`
3. `kanbn move <task-id> -c "Review"`, then tell me it is waiting for review.

**After that**
- If I send review comments, move the task back to `In Progress` while you address them, then to `Review` again.
- Move a task to `Done` only when I tell you the PR is merged or approved. Never on your own.
- If you are blocked on a question for me, add a `BLOCKED: <question>` line to the task description and leave it in
  `In Progress`.
- If `kanbn move` says `Column "<name>" doesn't exist`, add a `## <name>` heading to `.kanbn/index.md` in the right
  place (this is the one case where editing `index.md` by hand is fine), then move the task.
- If `kanbn add` fails with `ENOENT` for a file under `.kanbn/tasks/`, the folder is missing (git does not keep empty
  folders): run `mkdir -p .kanbn/tasks` and retry.

### Cloud and remote sessions (not on my machine)

Anyhoo Central cannot see the files of a cloud session, so do **not** edit `.kanbn/index.md` on your branch.
Parallel branches would conflict on it. Central reads the pull request instead:

1. Open a **draft PR as soon as you have pushed your first commit**, not at the end. A draft PR shows as
   `In progress`.
2. Put a summary and a checklist (`- [ ] step`) in the PR description and tick items as you finish them, by
   updating the description.
3. When you want my review, mark the PR **ready for review** (it then shows as `Review`) and tell me.
4. A merged PR shows as `Done`. Nothing else for you to do.

## Terraform modules (`terraform/`)

Apps pin a kit tag (`?ref=terraform-vN`). After any change under `terraform/` is merged to `main`, create the next
`terraform-vN` tag on the merge commit and add it to the table in `terraform/README.md` ("Versions and tags"). Never
move or delete a tag, and never tag a PR branch commit (a squash merge makes a new commit). Say in the PR description
that a tag is needed.
