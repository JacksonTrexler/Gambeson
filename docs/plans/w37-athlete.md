# w37-athlete: Con AP, Sprint, Endurance Runner, Load Bearing (Card B)

The user, 2026-12-08c: "Martial general, specialist athlete skill: Constution AP, unlocks Con AP, it's whiteish yellowish and absorbs AP damage: effects that would inorganically reduce a unit's AP act on Con AP first. Sprint: Grants rank dex AP this turn, no AP cost but inflicts more exhaustion than usual for a skill, and still costs energy. Unit loses same amount of AP next turn. ^ Con AP would absorb the penalty next turn for units with good Con. Endurance Runner: Con AP can be used for movement `Movement AP`. Load bearing: Use Con AP to absorb AP penalties of allies within rank tiles".

## As built
- Tree: `Trees/athlete.tres` ("Athlete ??", specialist, made with role.py tree) holds the four skills (tiers 1/2/3/3, Sprint, Load Bearing and Endurance Runner after Constitution AP); `role.py include general_martial athlete` puts them on the Martial general tab too ("Martial general, specialist athlete").
- **Con AP**: `AP.CON` (&"con") pool, 4th in `Unit._pools()` when the Effect stat `con_ap` > 0. Size = `con_ap` (Constitution AP: 1 a rank) x (`ApTuning.con_flat` 1.0 + `con_per_mod` 0.5 x con mod, 0 up). Not spendable AP: `ap_left()`, `full_ap()`, `ap_share()` skip it (`Unit._spendable()`) so the turn-end test, AI and HUD AP row don't count it. HUD unit card AP bar: a 4th segment, `ApTuning.con_color` (#f4eeb4); card C reworks the bar.
- **AP penalty path**: `Unit.dock_ap(n)` -> own Con AP (`absorb_ap`), then the `docking` signal (mutable `d.left`; Battle `_on_docking` asks allies' passives `Behaviour.docking()`: Load Bearing), then the general pool; returns AP lost. Callers: `winded()` (stat winded: Bludgeon, Sprint Debt; was a bare `pay`), Bludgeon's at-once hit, and `refresh()` for a negative `base_ap` (Interdict: `ap_penalty()`; `_pools(false)` is the raw pools, `_pools()` the pure version with own Con AP only, for `full_ap()`/`walk_range()`).
- **Endurance Runner**: Effect stat `movement_ap`, tags name the pools that may walk (`con`). `MoveTuning.efficiency[&"con"]` 1.25. `Unit._walks(p)` gates `move_price`, `move_pools`, `tiles_for`; dex and base need no stat. Pay order cheapest first: dex 1.0, Con 1.25, base 1.5.
- **Sprint** (`Behaviours/sprint.gd`, self_only, tags specialist dex exhausting): rank dex AP appended now; Energy 2 (hand priced 0 AP, 2 cost); `Effects/sprint_debt.tres` (stat winded, bears cc as the forced_test audit demands) at rank = round(rank x `ApTuning.sprint_debt` 1.0), 1 turn: the next refresh docks it through `dock_ap`. `strides()` lets the AI's `_stretch()` use it to close a gap. `winded` added to `Effect.HARMFUL` (it showed as a buff).
- **Load Bearing** (`Behaviours/load_bearing.gd`, `docking` hook, new in Behaviour.gd, in skill.py HOOKS): same faction within rank tiles (`rank_range`), takes from the holder's Con AP after the ally's own.

## Calls (guesses, for ?-questions)
1. Con AP size rank x (1 + 0.5 x con mod); knobs `Tuning/ap.tres`.
2. Con AP walking price 1.25 (between dex 1.0 and base 1.5).
3. Sprint: Energy 2, 0 AP, hand priced; exhaustion = the `exhausting` tag (x4 uses, Exhaustion.EXHAUSTING shared with Ramut's Ire) not a new knob; debt share `sprint_debt` 1.0 (the user: "same amount"); debt is a `winded` status (cleansable, bears cc).
4. Only a negative `base_ap` stat and `winded` count as "inorganic" AP loss; the `ap`/`dex_ap` multipliers (Haste, slows) are organic, not docked.
5. Own Con AP, then allies', then general: the bearer's AP is never touched; a bearer not yet refreshed this turn has last turn's Con AP leftover (nothing refreshes Con AP mid-turn).
6. Names: Constitution AP, Sprint, Endurance Runner, Load Bearing as the user gave (--human); "Athlete ??" tree and "Sprint Debt ??" status are mine.
7. Tiers 1/2/3/3 on the general tab; Athlete tree not on any class's own tab.
8. No Glossary term for Con AP / dex AP (text says them plain).

## Tests
- New `Tests/athlete_test.gd` (4 tests: Con AP absorbs first in each path, Endurance Runner walking, Sprint debt with and without Con AP, Load Bearing range/foe/own-first). `skills_bar_test.test_ap_bar`: a Con segment. Mutations: dock_ap not absorbing fails 5 checks; Load Bearing ignoring range/faction fails 3.
- forced_test cc audit made Sprint Debt bear cc.
- Suite: 14040 checks (baseline 13991), 0 failed.

## Undone
- HUD planned-drain of Con AP walking not shown (card C). Con AP refresh/regain/rest rules untouched. AI never plans around Con AP except via `strides()` for Sprint.
