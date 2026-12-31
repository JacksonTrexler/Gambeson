# Gambeson direction: pillars

Read this first, before any design call. Every line here is the user's (Jackson's) own rule, quoted or closely paraphrased, with its source. When a call isn't covered by a rule here, a spec or a plan, decide it by the pillar it serves most. Don't ask (see `autonomy.md`).

Repo home: `docs/direction/pillars.md`. Keep it under 120 lines. Add a pillar only from the user's own words, never from an agent's reading.

## 1. Delight through emergent synergy

> "players should be delighted in finding powerful new synergies and creative approaches to solving problems during their runs, as long as we don't over-abstract." (2026-11-12)
>
> "it's better for unintended interactions to happen compared to sandboxed and boring but tightly coupled systems" (2026-11-12)

- Mechanics talk through **shared tags and generic hooks**, never private counters ("no hoagie token only hoagie skills use").
- A new skill should *interact by default*: it carries the tags other rules already read (its stat, its damage or school, `martial`/`magical`/`specialist`, posture, `cc`, `strike`…).
- An unintended combo is a feature. Write it down in the log; don't sandbox it.
- Don't over-abstract. A component earns its place when 2 or more things use it (`plan-composability.md`, KISS guard).

## 2. Composable or it isn't done

> "if this is difficult to accomplish, that is an indication skills are not sufficiently implemented in a composable manner, and a refactor is necessary." (2026-12-17, on computed skill summaries)
>
> "restrict creep but not anything that alleviates DRY and builds rich systems" (2026-11-19)

- A skill is data first: `Skills/*.tres` built from existing fields, Effect stats and parameterised behaviours.
- New verbs go in `Behaviours/*.gd`, with `apply()` and `describe()` side by side. A new `Skill.gd` field is only for removing duplication or enabling a shared system.
- If a description, forecast or AI score can't be computed from the skill's data, treat that as a bug in the composition, not a reason for fixed text. Log it on the refactor list (`autonomy.md`, "Refactor signals").

## 3. Everything stays useful somewhere

> "Most skills and items should beat their alternatives in some situation or build at any level." (`plan-composability.md`)
>
> "A skill that does not scale well is a signal to parameterize it on rank and stats, not to hand-tune a number." (?152)

- Every skill scales through a priced channel: rank → impact, rank → range, stat → impact, stat → range.
- Low and high investment both have to be viable (the F261 wish). The nightly sweep checks that; you don't guess it.

> "one thing ramut and luun agree on: mortal affairs are more interesting if everyone has a chance" (2026-12-28)

- *No temper, build or side should be a lost cause by design: a pious cleric that leans on its faith may lose more, but it should still win some (tune toward a chance, not toward zero).*
- *A unit plays to win only as far as its wits and composure allow (`Scripts/Disposition.gd`); the rest follow their character.*

## 4. Readable without reading

> "gambeson should be a trpg some playstyles can actualize in without reading. illiterate berserkers can still evaluate what's going on with less finer detail but they only see FX, emotes, the units in front of them, impact etc." (2026-12-13)
>
> "Players are given a limited amount of time to process a large amount of information, let's streamline how information is delivered" (2026-12-12)
>
> "the minutia are a privilege of tacticians and strategists" (2026-12-17)

- The HUD shows what the controlled unit perceives (`docs/plans/perception-ui.md`).
- Default to an icon, an emote, an effect tile, a bar or one number. Text comes last.
- Summaries are full enough for most players: "Goal is fully descriptive skill descriptions 80% of players will fully appreciate, with 20% of power players likely somewhat dissapointed in the lack of detail for their builds" (F285, 2026-12-20). Passives read as what happens: "When <trigger>, it <does>.", or just the effect when always on.
- Every skill has a computed one-line summary in the pattern *verb, range, target, effect, object* ("Curses a nearby enemy, disabling skills"). Range is tinted yellow for rank, the stat colour for mod, and a gradient for a hybrid.
- Exact numbers are earned: int to understand, wis to perceive them on others, cha to share them, or training.
- Animation effort goes into emotes and actions, never facings (2026-12-14: "No facings for this game").

## 5. Numbers are settings, not decisions

> "Choose sensible numbers where none are given; every number stays exposed in the editor." (requirements.md)
>
> "finer skill details such as scaling / early power will be parametized and automatically adjusted" (F261)
>
> "No balancing for now; if a skill is underpowered, tweak its check difficulty." (?152)

- Every number is an `@export` on a `Scripts/*Tuning.gd` resource (`Tuning/*.tres`), on the skill (`Skill.scaling`), or on a behaviour. It is never a literal in logic.
- Testing and the nightly move numbers. People set direction.

## 6. 20/80, lean and verifiable

> "20/80 everything: ship the useful 20%, build the framework that keeps work correct and quick." (?144)

- Ship the useful core of a mechanic, with its seams exposed.
- Lean tests: one test per rule, proven by breaking the rule. Data-only skills are covered by the sweep.
- Determinism holds: one seeded rng, and the soak digest guards refactors.

## 7. The user's words are names; the agents' words are drafts

- A name the user gave goes in as given. An AI-made name gets ` ??` on its shown name until reviewed.
- Draft names by `docs/skill-design.md`: one word, blunt, no prefixes, never a rule word.
- Use the preferred terms in `docs/g-dictionary.md` ("Arcalís").
