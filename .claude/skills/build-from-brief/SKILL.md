---
name: build-from-brief
description: Build a Gambeson skill, status, tile or mechanic from a one-line or one-paragraph description, without stopping to ask. Writes its own spec from the direction docs, composes it from existing building blocks, makes every number a tuning knob, logs every call by tier, and builds through the new-* tools. Use whenever a host card or the user gives a mechanic in words rather than a finished spec.
---

# Build from a brief

You have a description, not a spec. Your job is to finish it the way the user would, without asking. Read these in order (they're short):
1. `docs/direction/pillars.md`: what the game values, in the user's words.
2. `docs/direction/autonomy.md`: the four tiers. Only Tier 3 is ever asked.
3. `docs/direction/building-blocks.md`: what to build from, highest row first.

Then follow the steps. Each one ends in something you can check.

## 1. Find the user's words (2 min)
`grep -rn -i "<key word>" docs/agents/answers-*.md requirements.md docs/plans/ | head`. Quote what you find, verbatim, in the brief. Also look for any earlier answer on the same kind of question, and follow it.

## 2. Find the precedent (3 min)
Find the 1 to 3 closest existing skills or mechanics: the same tree, family word (Strike, Bracing…), behaviour or tags.
`grep -ln "<tag>" Skills/*.tres | head`, then `python3 Util/skill.py terms <id>`.
The precedent sets your defaults: cost shape, range band, duration, tier and naming family.

## 3. Write the brief
Copy the template from `docs/direction/mechanic-brief.md` into `docs/plans/<branch>.md` and fill it in. Rules:
- The summary line (section 2) must be expressible from data. If it isn't, change the design toward blocks that make it expressible, or add a refactor-list line.
- Sections 5 and 6 hold every number and reading, each with its tier and its alternative.
- Section 7 (asks) is usually empty. An ask needs a Tier 3 test from `autonomy.md` that you can name.

## 4. Build it with the tools
- Mechanic pieces first, through `.claude/skills/new-mechanic` (`mechanic.py tag/effect/stat`).
- Then the skill through `.claude/skills/new-skill` (`skill.py new … --cost "…" --behaviour …`).
- Items, units, tiles, classes through their own `new-*` skill.
- Numbers go into tuning: an existing `Scripts/*Tuning.gd` `@export` (with `@export_range` and a comment), or the behaviour's `@export`. `tuning-loop.md` has the rules.
- If the shape matches a planned stage-B component (`building-blocks.md`, section 5), build to that shape and mark it `# stage-B: <name>`.

## 5. Make it usable
- The AI: `foresee()` or a valuation, so it gets picked. If it can't be done now, add a backlog line.
- Describe: `describe()` from data. Check the summary line reads in the user's pattern.
- Visible: an icon at its fixed path, and a status or tile mark. Placeholders are fine.

## 6. Check against the bars
Go through `docs/direction/quality-bars.md`, both lists. Fix anything that fails, or log why it can't be fixed.
Run every touched tool's `check`, `python3 Util/skill.py check`, then the suite (`godot --headless --path . -s Tests/run.gd`). Break your rule once to see the test fail.

## 7. Report
Use the report shape in `quality-bars.md`. List the knobs you added with their starting values. Calls go by tier: a T0 count, then the T1 and T2 lines, then T3 asks. Never phrase a T0 or T1 as a question.

## If you're stuck
- **Two readings and no precedent:** build the seam (an enum, setting or tag) with the reading closer to the pillars as the default. Log the other reading. Carry on.
- **It needs a core edit (Battle/Unit/HUD):** a hook or a signal payload is fine. A skill-named branch isn't. Use `legacy` plus a refactor-list line only if there's no other way.
- **It needs a new `Skill.gd` field:** Tier 3. Build everything else, put the field on the sheet, and stub the behaviour so the field becomes data later.
- **Out of context or budget:** commit, update the brief's "done / next", and stop. The brief is your memory.
