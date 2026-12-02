# w28-memory-locales (Card 13, F132)

Goal: units remember places (special tiles, Locales) up to wis mod + int mod, forces (squads/units) up to wis mod + cha mod, roughly; Brain Drain removes them; Spy / Surveyor add rank to slots + detail. No per-unit explored map.

## Calls (guessed; for questions)
- Store: `Unit.recalls` (separate from lesson list `Unit.memories`); entries {kind place|force, key, name, cell, since, detail, count, share}. `Memories.take(b,u)` at side's turn end (next to `_watch`); zero slots = no work.
- Slots = max(0, mods) + Surveyor/Spy rank (stats `surveyor`, `spy`, made via mechanic.py, --human). Average (10) units remember nothing.
- Special tile = trap, effects/afflicts/at_end, or power source (`Memories.special`); read through `known_ground` (hidden traps unread). Adjacent same-name tiles within fuzz merge into one place.
- Detail = rank: fuzz 3 - rank tiles (FUZZ), count rounded to 4 - rank (COUNT_STEP; under that counted), condition to 1/(2+rank) (CONDITION_STEPS).
- Locale = Resource (name, area Rect2i, tags) in `Battle.locales` export; a unit that sees any cell remembers it whole (centre). Squad = `Unit.squad` StringName export; empty = squad of one. Forces = non-friend units in side sight (`in_range>=1`).
- Spy: new, Scout tree tier 2 + Rogue, Ranger options. Surveyor already existed (prep): added `surveyor` effect; added to Scout tree, Ranger, Berserker options (had Druid, Fighter, Specialist).
- Brain Drain: `_on_forgetting` sets recalls aside, merges back under new ones.
- Not done: nothing reads recalls yet (AI/HUD), no maps declare Locales or squads.

## Tests
`Tests/recall_test.gd` (one test; mutation: dropping set_aside fails it).
