# w80-sim-maps: map scenarios for the skill-use sim

Goal: the 12 skills + 6 Star skills `docs/plans/w79-ai-unused.md` triaged "(b) needs a map/situation" get one in `Tests/sims/skill_use.gd`; analytics keeps per-scenario and overall views. Sims, Util/ and docs only (no Scripts/Behaviours/Skills/AI.gd).

## As built
- `skill_use.gd -- scenarios=a,b|all` (default `open`, unchanged draws), `SCENARIOS` const: `open`; `choke` (void wall x 11-12, gap y 9-10; Snare, Flamewall, Fogbank, Shields Up!, Gank; 20 rounds); `water` (pond x 9-14 with a shallows ford and edge, tall grass banks; Well Up, Flamewall, Fogbank, Beastshape, Snare; 30 rounds); `long` (units start 40-80% HP, 40 rounds; Pray, Humble, Beastshape, Shields Up!; a unit holding Pray gets god eros); `fog` (150 foliage/tall grass cells, nobody pre-sighted; Clairvoyance, Brain Drain, Darkstone, Gank, Snare); `stars` (astral void x 10-13, lit startile + 4 panes on each island, units learn Powerful and start full of Power, 6 draws; the six Star skills).
- Each scenario: `focus` skills drawn first by a unit whose class offers them, `bias` chance a unit's class is one that does (0.5 default; `long` 0.7, `stars` 0.9). Funding check as before.
- Output `ai_skill_use.<tag>.<scenario>.jsonl`; no scenario in the name = `open` (old files read as before). Row schema unchanged.
- `analytics.py`: `load()` adds `scenario`; `by_scenario()`; "Never used" sums held/cast over every scenario, so a skill is never used only if cast in none where it is held; per-scenario table and "cast only on a map" line; summary csv has a `scenario` column (`all` first). Self-test covers both.
- `nightly.sh`: open n=6 (`ANALYTICS_N`) + two of five maps by day of year, n=3 each (`ANALYTICS_SC_N`), second step `skill_use_maps.log`. Measured per 3 seeds: open 18 s, choke 60, water 48, long 12, fog 27, stars 32 s: worst night about 145 s, mean about 105 s; the old step was 16 open seeds, about 95 s. Each map is in about 2 nights of 5.
- Tests: no change needed (`analytics_test` keys count and `analytics.py check` pass).

## Run (3 seeds each, tag w80, all scenarios): 200 s total
Now cast: Startile 35, Starbridge 1 (stars), Gank 1 (fog). Still never cast (held, 0 casts, all scenarios): Snare, Shields Up!, Darkstone, Fogbank, Well Up, Flamewall, Pray, Beastshape, Clairvoyance, Humble, Brain Drain, Starpanel, Starnest, Generator, Starway.
Real AI gaps for a later card, one-line diagnoses (read from AI.gd, not yet traced per skill):
- Snare, Fogbank, Well Up, Flamewall, Darkstone: no AI path lays a trap or zone (Behaviour zone/lay/terrain skills carry no worth in score()/_pick); a choke point is never read as a place to hold.
- Shields Up!: `_defend` exists but the guard skill never wins (held 108 turns): a facing stance has no worth against ranged or approaching foes.
- Pray: self_only god skill; no AI path calls it (no `prays` use in AI.gd), worth needs reading the god's effect.
- Beastshape: self transform; `_self_buff` excludes it (no stat gain it can price).
- Clairvoyance: `_scry` fires only while the faction has no `last_seen` foe; the fog scenario still gives a first sighting within a turn or two, so it is held where no scrying is wanted: gap is a worth for scouting a far or hidden foe, or the scenario needs a bigger/denser map.
- Humble, Brain Drain: hostile debuffs of a foe's max HP / memories: `_debuff` prices effect debuffs only; no worth for healers or readers.
- Starpanel, Starnest, Generator, Starway: `_spans` limits the AI to Startile and Starbridge ("the rest of Starbuilding is for players", AI.gd) - by design, not a bug.
- Starbridge 1 of 273 held turns: needs a powered far tile in reach; fine.
(Also never cast, not on the list, under a few seeds' held: Igna, Sting, Flamedance, Flamecharm, Burning Bag, Stun, Ramut's Ire, Spike, Megaheal, Judgement, Pratfall, Solar, Haluca, Lurch, Interdict: the w79 triage covers most.)

## Calls
- [T1] reading: the 6 Star skills were "no Power" in the open sim; the lever is the Powerful passive (Energy is Power), not Starpower (Starpower is a Mana view: `power_pool()` stays null, so the AI's `_spans` never runs).
- [T1] reading: walls are cells off the map but the star gap is painted astral_void: `_span` looks for the `void` terrain tag.
- [T0] scenario knobs (rounds, bias, skills, xs, map sizes) as listed; the open scenario's draws are untouched.
- [T2][taste] scenario names are plain words, no `??`; file tag order `<tag>.<scenario>`.
- [T2][taste] gods: a Pray holder with none gets eros in non-open scenarios only.
