# w41-strategies (card A; F188)
Goal: army general election by suitability; generals order their leaders, leaders their reports; strategies are data (Strategies/*.tres) applied to commanded units; one shared exposure estimate.

## Design (calls in "Calls")
- `Strategy` (Scripts/Strategy.gd, Strategies/*.tres): knobs, no per-strategy code. Tile price = engage x dist(goal foe) + anchor leash + standoff + exposure + poke; `suits` (kind / comp / temper -> affinity) and an odds curve make AI generals pick; `tempers`/`lead` lend behaviours (Unit.tempered / temper).
- `Generalship` (Scripts/Generalship.gd): suitability(), elect(), issue() (the one shared "issue strategy" call B's skills use), plan() (general -> leaders -> reports, once per army per side turn), stand() (best tile), want().
- `Exposure` (Scripts/Exposure.gd): foes()/at() = threatened-by count + expected damage on a tile; Anticipation's replies read it too.
- Unit: `army` (key of the army it musters from, Squad.explode), `order` (Dictionary: strategy, weight, by, cell, target, lead, lent).
- AI: act() plans; `_full` stations a unit whose strategy holds (stand()); `_hunted` adds Generalship.want(); `_ordinary`/`_calm` skip shortcuts for an ordered unit.
## Calls
1. Spelling: the user wrote "Subjigate"; built as **Subjugate** (Strategies/subjugate.tres).
2. Suitability = 1 x level (a unit's rank) + 2 x command cha mod + 1 x (strategy + tactics stats) + tags (general 6, commander 3, leader 3). All guesses, StrategyTuning. Election is among leader-tagged able units, else any; no separate source check: an army only ever fields its source's units (w38-tuning 593 `source_<id>` tags).
3. `Unit.directive` (not `order`: shadowed a local in Unit.gd) and `Unit.army` (key of Squad.army, set in Squad.explode) are the only Unit changes; Unit.temper() lends `lead`, tempered() lends `tempers`.
4. Strategy numbers (Strategies/*.tres) are all guesses: engage, exposure, leash, standoff, poke, fallback, odds_best/spread, suits. Lead tempers: Blitz aggressive, Mission brave; added tempers: Turtle stoic, Logistics helpful, Harass opportunistic.
5. Tactical never lands on a unit: issue() gives each unit the part its squad is best at (fit by squad makeup and temper); Mission is on offer only with a target. AI general's Mission target = the most suitable foe leader it has located (Generalship.mission_for).
6. Strategy pick: Gaussian odds curve (own army strength / located foes' strength, log) x odds_weight + suits (army makeup by kind and comp, general's temper) x suits_weight; a standing pick changes only past `switch` 0.4.
7. General keeps general_weight 0.5 of a strategy's pull (it leads from behind); reports and leaders 1.0.
8. AI orders re-issue each side turn but keep a unit's order (and its post) if the strategy is unchanged; a person's order (ai false) is never replaced by the AI.
9. Turtle's "rotation" is approximated: below fallback 0.5 HP a unit backs off its foe and the anchor pull makes fresh neighbours fill; no explicit swap.
10. Exposure = {count, damage} by ply from Exposure.foes/at (the foes' reach + walk x ply and AI._blow); Anticipation now reads it. Cost in tiles: count_tiles 1, damage_tiles 4 per full HP.
11. Units under a directive skip the herd, far and drill shortcuts (AI._ordinary, _calm) and play a full turn.
## As built
Built as designed: Scripts/{Strategy,StrategyTuning,Generalship,Exposure}.gd, Strategies/*.tres (9), Tuning/strategy.tres, Army.kind_of/comp_of (lifted from profile), AI hooks (act plan, _station, _hunted want, _ordinary/_calm), Unit.army/directive, Squad.explode sets army.
Tests: Tests/strategy_test.gd (table of strategies, exposure, election and orders), army_test.test_encounter (+2 checks: an exploded army's units are ordered). Mutations (failed, reverted): engage term removed (3 rows fail), Exposure.at ignoring ply (2), election ignoring leader tags (2).
Undone: B (Order, Compel, Marshal, Muster, Heel, picker HUD); orders not saved; no Glossary entries for the strategies; no Anxiety hook; Quash's post is where the unit stood when first ordered.
