---
name: coordinate
description: Run Gambeson work as a host session that delegates - split a request (or the ready queue in docs/queue.md) into builder tasks, run each in its own git worktree on a cheaper model, then merge, verify, push and record the calls as questions. Use for any multi-part build request, "continue", "delegate", or a fresh session picking up the backlog.
---

# Coordinate: the host session

The host plans, briefs, merges and judges. It does not build, wait or read transcripts. Builders and docs keepers do the work in their own worktrees and report back. The user's standing instructions behind this:
- "aggressively delegate to sonnets / opus mediums / do *not* spend fable tokens waiting";
- "use delegates at appropriate cost, context, and configuration for each todo task";
- "ideally agents would be working until close to next session limit".

To hand a whole prompt to one delegate that runs this loop (the master stays asleep), see `floater.md`. `land.sh` lands branches in one step; `metrics.sh` logs each delegate to `docs/agents/metrics.csv`.

## Set up (once a session)

- `S` = your session scratchpad (the absolute path from your environment). Worktrees go in `S/wt-<branch>`, never inside the repo.
- Copy the helpers: `cp .claude/skills/coordinate/{t.sh,verify.sh,union.py,land.sh,metrics.sh,brief-common.md} $S/`. Builders read `S/brief-common.md` and run `S/t.sh`. Put S's real path into its `S =` line.
- The trunk is `origin/main` (user, 2026-11-22: consolidate branches so several machines and sessions can work). Builders branch from it in worktrees and land by `git fetch`, merge `origin/main`, verify, `git push origin HEAD:main` (fast-forward only, never force; if rejected, fetch, merge, re-verify, retry). `adventurer-skills` is retired: do not branch from or push to it. Never run a git command that writes in `/Users/jtrex/projects/Gambeson` (checkout, merge, add, commit, reset): the user and other sessions work there, and its untracked files are theirs. Delete no remote branch; list stale ones for the user.
- The AI sim harness is `Tests/sims/ai_sim.gd` plus `Tests/sims/sweep.sh`, for tuning AI constants outside the suite.
- Read `docs/queue.md` for the ready tasks and `todo.md`'s "next is N" for the next question number.
- First card each session: if `reports/nightly/<latest>/summary.md` has PROPOSE lines, launch a `tune-<date>` builder by `docs/direction/tuning-loop.md` section 3.

## Pick and size the work

| Kind | Model / effort |
|---|---|
| A new system, a design call, a logic lift, a hard merge | `opus` / `medium` |
| A contained feature, AI tweaks, HUD bundles, bug bundles, sweeps | `sonnet` / `high` |
| Small HUD or settings items, table tests, mechanical moves | `sonnet` / `medium` |
| Docs keeper (questions, todo upkeep) | `sonnet` / `low`-`medium` |

- Run 2-3 builders at once, split by file area so they don't collide (3-6 only when nearly all are tiny). Name every sibling's area in each prompt.
- Give each builder only the plans it needs (`docs/plans/<x>.md`).
- Anything still in the user's court stays out. That covers designs they haven't given (stub trees, new resources) and open questions marked as needing them. Note these in the queue instead.

## The builder prompt (keep it short; the common brief carries the rules)

```
You are a Gambeson builder (Godot 4.7 GDScript tactics game). Branch `<b>`, worktree `S/wt-<b>`
(already created from the current tip, .godot copied), where S = <absolute scratchpad>.
Read `S/brief-common.md` first and follow it exactly, including "Lean tests". Your plan and calls go
in `docs/plans/<b>.md`. Battle.gd, HUD.gd, Unit.gd and AI.gd are huge: grep and read ranges.
Task: <what, from which plan/todo lines; the user's words verbatim if new>.
<any reading to make and record; acceptance: tests by seam + mutation spot-checks>
Sibling branches: <each branch: its area>. Stay out of them.
Commit early and often. Report in <N> words or fewer: what was built, every call, tests changed, files
touched, the suite's final line (and the starting count), commit hashes, what's undone.
```

Create the worktree first:

`git fetch -q && git worktree add -q -b <b> $S/wt-<b> origin/main && cp -R $S/godot-template $S/wt-<b>/.godot` (`S/godot-template` is a copy of any worktree's `.godot`)

Launch with `run_in_background: true`, then end the turn. Never poll; reports arrive as messages.

## When a builder reports: the merge gate

1. In its worktree, run `git fetch -q && git merge -q --no-edit origin/main`.
   - If the only conflicts are sections both sides appended (plans, glossary, var lists), keep both: `python3 $S/union.py <files>`.
   - Otherwise read the hunks and keep both sides' behaviour. For a big merge, send it back to the builder: it has the context.
2. Run `caffeinate -dims $S/verify.sh $S/wt-<b>` in the background. It needs every tool `check` ok, `N checks, 0 failed`, and a clean launch log (only "resources still in use at exit" is known).
3. From the worktree, never the main tree: `git push origin HEAD:main`. On rejection (someone landed first): fetch, merge `origin/main`, re-verify, retry. Then `git worktree remove $S/wt-<b> && git branch -D <b>` (local only). `land.sh` does 1 to 3.
4. Batch clean merges where you can. For example, merge two finished branches into one worktree and verify once.
5. When main moves under a running builder that shares files with it, tell it (SendMessage): merge main before reporting.

## Docs keeper (after each batch of merges)

Builders never edit `todo.md`, `docs/todo/`, `CLAUDE.md` or `.claude/`. A docs keeper does the docs, in its own worktree. Numbered `?NNN` entries stay as the build record, but are no longer questions unless tagged T3. Its prompt:

> Record the merged branches exactly the way commit <last docs commit> did (`git show` it): a numbered question per piece in todo.md, a section in the right docs/todo file with the builder's calls and choices, close the matching `[ ]` items, turn not-done lists into `[ ]` items tagged with the number, docs/done entries, docs/plan.md rows, "next is" note. Also update `docs/queue.md`: remove what was built, add the follow-ups that need no user input.

Fast-forward its commit like any other (docs-only: no suite needed).

## Lighter-model practice (the user, 2026-11-22: "20/80 and have delegates make liberal use of .md files to keep track of their work with limited context space, have them use compact language / follow best practices for lighter model efficiency and efficacy")
- One card per builder. Briefs are compact: what to do, the exact files, the acceptance check; no prose padding.
- Each builder keeps `docs/plans/<branch>.md` in its worktree (goal, files, decisions, done, next), updates it after each step and re-reads it after any interruption.
- Grep and read ranges, not whole files. Stop and write notes before context runs out; commit them.
- Sonnet medium for contained cards; Opus for design-heavy ones.

## Usage limits

Builders hit the session or weekly limit often, and the error names the reset time.
- Brief them to commit early; committed work survives.
- After the reset, resume each one with SendMessage ("limit reset; commit what you have first, then continue"). A resumed agent keeps its context; a fresh one starts cold.
- To keep agents busy up to the limit, queue the next wave as soon as a slot frees. If the host goes idle, a one-shot `CronCreate` at the reset time can resume them.
- Be mindful of the limit (the user, 2026-11-16: "use delegate sessions mindful of session limits"):
  - run 2-4 builders at once, not 6+. A wide wave dies all at once at the limit and loses uncommitted work;
  - default to Sonnet, keeping Opus for design-heavy work;
  - tell builders to commit after each step;
  - tune by simulation on the default 8 seeds and `soak` only once to confirm;
  - batch docs passes, one keeper per several merges.

## House rules every brief carries (see brief-common.md)

- **Composability:** shared tags and generic hooks over bespoke counters ("no hoagie tokens"), but don't over-abstract (`docs/plan-composability.md`).
- **Lean tests:** extend `Tests/sweep_test.gd` and table tests, one test per seam, mutation spot-checks. Delete a stub test file the sweep covers.
- **Behaviours, not flags.** New verbs go in `Behaviours/*.gd`. A new `Skill.gd` field is allowed only when it removes duplication or enables a shared system (user, 2026-11-19); it is raised with `python3 Util/skill.py ceiling "<field: why>"` and listed as a question for the user. `FLAG_CEILING` is a creep alarm, not a ban; the host lowers it after field-removing merges.
- **Names.** An AI-made name gets " ??"; a name the user gave goes in with the tools' `--human`.
- **Calls.** Every judgement call goes in the builder's plan by tier (`docs/direction/autonomy.md`). The docs keeper files T0 in `docs/direction/tuning-log.md`, T1 in `docs/direction/decisions-log.md`, T2 in the weekly digest, and T3 on the next decision sheet (at most 7 groups, defaults stated). Only T3 is a question.

## Reporting to the user

Short status lines between merges:
- what landed, with its hash and suite line;
- what's running;
- what's waiting on them.

When they ask for follow-ups, list them grouped as: running, queued, needs your call (the open decision sheet's groups, D1…D7).
