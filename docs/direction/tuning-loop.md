# Tuning loop: numbers set by testing, not by asking

Repo home: `docs/direction/tuning-loop.md`. Pillar 5: "Numbers are settings, not decisions." The user, F261: "finer skill details such as scaling / early power will be parametized and automatically adjusted such that skills can be considered for a wide variety of builds and situations, with high and low investment."

## 1. Every number is a knob

- **System numbers:** an `@export` on `Scripts/<System>Tuning.gd`, saved in `Tuning/<system>.tres`.
- **Skill numbers:** the skill's own fields and tiers, plus `Skill.scaling` coefficients (`skill.py knob <id> --impact <x>`).
- **Behaviour numbers:** `@export` on the behaviour, set per skill.
- **Declare the safe band** with `@export_range(min, max)` where you can. The band is what the loop may move it within without asking. Without a range, the band is 0.5× to 2× the starting value.
- **Comment every knob:** what it does, its unit, the function that reads it, its precedent, and the user's words if any.
- **Log it:** `[T0] <file>.<knob> = <start> (<precedent>)` in your plan's Calls. The docs keeper copies it to `docs/direction/tuning-log.md`.

## 2. What measures a knob

| Measure | Tool | Runs |
|---|---|---|
| Skill value per AP by rank × investment (low 8 / mid 14 / high 20) in four kinds: damage, heal, buff, cc | `Tests/sims/skill_scaling.gd` | nightly, `PROPOSE` lines |
| Fight length, wipes, stalls, no-damage rounds | `Tests/sims/flow_watch.gd` | on demand, plus nightly (proposed) |
| Win rates by scenario and difficulty, unit build advice | `Tests/sims/meta_sim.gd` → `Tuning/meta.json` | nightly |
| AI cost per unit turn and per `end_turn` | `busy_fight`, `hunt_10v10` | nightly timing |
| Frame cost of a cast | `render_fight` | on demand |
| Determinism | 30-seed soak digest | nightly |

A new mechanic with a knob that none of these measures adds one line to the closest sim (an `ai_sim` scenario, a `flow_watch` case) or files a backlog line saying which measure it needs. It doesn't ask for a number.

## 3. The loop

1. **Nightly (Mac, 3am, `Util/nightly.sh`):** the sweeps run, and `reports/nightly/<date>/summary.md` lists the `PROPOSE` lines. These are report only, as today.
2. **The host's next session, first card:** a `tune-<date>` builder (Sonnet, low effort) applies the proposals that are:
   - inside the knob's band (`@export_range`, or 0.5× to 2×);
   - at most a 25% move from today's value in one night (several nights to travel further);
   - at most 10 knobs a night, taking the largest outliers first.
3. **Gate:**
   - the suite passes;
   - `flow_watch` medians move less than 20%;
   - no scenario's wipe rate moves more than 15 points;
   - AI timing stays within budget.
   - The soak digest *will* change. That's expected for tuning, so record the new digest in the log.
4. **Land** with `land.sh`. Append each change to `docs/direction/tuning-log.md`: date, knob, old → new, the evidence line from `summary.md`.
5. **Anything outside the band** stays a `PROPOSE` line and goes into the weekly digest under "tuning wants to go further". It isn't a question. The user may widen a band in a word.

Reverting is one `git revert` of the tune commit. The log holds the evidence.

## 4. What this replaces

- Questions of the form "is X = 0.3 right?", "should it last 1 or 2 turns?" and "should joiners pay AP?" (when that can be a cost knob). They're Tier 0, and their answer is this loop.
- Hand balancing. "No balancing for now" (?152) still holds for *design* balance. The loop only keeps skills inside the band their peers set.

## 5. Proposed additions (small builder cards; nothing waits on the user)

1. `skill_scaling.gd`: read `@export_range` bands, and print `PROPOSE` with the band and the current value.
2. `Util/tune.py apply reports/nightly/<date>/summary.md [--max 10] [--step 0.25]` writes the knob edits and the tuning-log lines.
3. `flow_watch` in the nightly with a short scenario set, so the gate has numbers.
4. `skill.py check` lists literals in `Behaviours/*.gd` arithmetic that aren't knobs (warn only), to catch new magic numbers.
