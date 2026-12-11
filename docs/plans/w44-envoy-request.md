# w44-envoy-request (card A; user 2026-12-10d "Request")

## Readings
- "Envoy" = the Astral Princess (`Scenes/astral_princess.tscn`, the Astral Envoy scenario's boss, "she"; her `summons` Probe is the Regeneration Probe, unrelated). Request goes on her `learned`.
- Drones are new units (not the Regeneration Probe): ids `drone_probe|jammer|scanner|interdictor`, shown Probe, Jammer, Scanner, Interdictor (user's names, --human).
- Existing passive skill "Drone" (command-limit permit) is a different thing; no clash (unit vs skill).
- Cap: `Game.difficulty` if > 0 (Gamut's Tower pick) else the scene's `Battle.difficulty`; cap = max(1, ceil(d)): 0.5 and 1 -> 1, 1.5 -> 2.
- New request at cap retires the oldest drone (Battle.release), so the AI can swap jobs.
## As built
- Units (unit.py, `--human`, faction astral, tags construct/astral/drone/summon, level 6): `drone_probe` (Observe 3, timid), `drone_jammer` (Jam 3, aggressive), `drone_scanner` (Evaluator, Inquisitor, Read the Room 3, Detective 3, trait Perceptive; timid), `drone_interdictor` (Strike, Obstruct 3, Interdict 2; stoic). Node names DroneProbe etc. (Units/Probe.png belongs to the Regeneration Probe), shown nick Probe/Jammer/Scanner/Interdictor. Placeholder colour sprites.
- Tag `drone` (user's word, no ??; parent `summon`; Glossary kind target) via mechanic.py.
- Skill `request` (human): `Behaviours/request.gd` extends summon_per_rank (like Theseus): choices = kind labels (shared HUD picker, `_pick_choice`), tile cast. Hand price 5 AP, 4 cost; tag `exhausting` (counts as 4 uses). Princess learns it (`Scenes/astral_princess.tscn`).
- Cap: `Request.limit(b)` = max(1, ceil(Game.difficulty if > 0 else Battle.difficulty)); past it the oldest drone is `Battle.release`d (`overflow`).
- AI: new generic hook `Behaviour.worth(c, now)` (choice -> HP); `AI._summon` uses it when a skill has choices (value = best choice, needs no foe in view, cast with that choice); `Situation.read` (hidden, channels, unreadable, converging); `DroneKind.fits` (signal -> HP) are data in `Skills/request.tres`; `DroneTuning` (`Tuning/drone.tres`) the read's knobs. Net = worth - AP/cost - wear as every summon; a kind already out is worth 0; at the limit a new kind must beat the oldest's worth + `swap_margin`.
- Tests: `Tests/request_test.gd` test_limit (cap follows difficulty, oldest retired, exhausting), test_ai_choice (table + AI turns: channel -> Jammer, 3 melee -> Interdictor, trick -> Scanner, hidden -> Probe, calm none, swap rules), test_drones_act. Mutations: limit forced to 1 fails 4; Jammer fit 0 fails 4.
## Calls (guesses; questions)
1. "Envoy" read as the Astral Princess (she), Request is on her `learned`. Not on any tree/class.
2. Drone ids/nodes `drone_*`, shown nicks the user's names; the Regeneration Probe untouched.
3. "Difficulty level" = ceil of the area difficulty (0.5 gentle and 1 standard: 1 drone, 1.5 harsh: 2); Game.difficulty (Gamut's Tower pick) else the scene's.
4. A Request past the limit retires the oldest drone (not refused), so the AI can swap jobs.
5. Cost 5 AP, 4 Energy, `exhausting` (4 uses): hand priced; no rank growth (flat), drones level 6, HP 12 to 28.
6. Fits (HP per signal unit): Probe hidden 6, Jammer channels 12, Scanner unreadable 5, Interdictor converging 5. Situation: converge 6 tiles, melee_reach 2, caster_weight 0.25, unread_weight 0.25, hidden_cap 6, swap_margin 3.
7. Scanner's "edge against illusions and persona fronts": Detective 3 (sleuth bonus when it grows suspicious, and what it finds spreads to its side), Inquisitor 3 (inquire checks, Inquisitions at advantage), Evaluator 3, Read the Room 3, Perceptive 3; no new aura sharing it to the Envoy.
8. Jammer is `aggressive` (walks to foes and Jams what it picks; it does not seek channelers first); Interdictor `stoic` holds the tile it was called on (nearest the nearest foe).
9. Drone tag `drone` has parent `summon` (and units carry `summon` directly, as Skeleton does).
## Undone
- No HUD screenshot (only the shared picker, unchanged). Drone art placeholder colours. The AI does not spend the Scanner's preps; Jammer does not prefer channelers.
