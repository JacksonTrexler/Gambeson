# w37-neutral-bonds (card F, F149): attacking neutrals costs bond; a pushed side turns hostile by temperament
User (answers-2026-12-08c F149): "attacking neutrals should result in negative bond. push a side hard enough depending on their temperament and yes they should turn hostile. whether or not the entire side turns against a faction should depend on the unit temperaments themselves: individualist / more selfish behaviors".

## Readings
- w32 aloof provoke: any damaging blow (Unit.wrongs) made striker's side and the aloof unit/side foes at once (`Battle.grudge`, static). Replaced, wrongs kept for vindictive (AI._grudge).
- "Neutral" = `Faction.aloof` (peaceable); Starmen (neutral, hunting) are not touched.
- Bonds were allies-only; now a pair may be striker + neutral unit (symmetric number, same rungs/emotes/HUD float).

## Calls (each a ?-question)
1. Hook: `Bonds._on_used` (dealt > 0 on an aloof non-friend) -> `Bonds.provoke`: striker loses `wrong` 15 with the struck unit, and `wrong x witness` (0.5) with each living unit of its side within 4 tiles. A rung is 25, so ~2 blows a rung. GUESSES.
2. Turn: `Bonds.turned(n, faction)`: n has lost `limit(n)` rungs with any unit of that faction. Limit by temper (Tuning/neutral.tres, quickest of its tempers): aggressive/vindictive/brave 1, loyal 2, timid/stoic/compliant/helpful 3, default 2. GUESS.
3. Whole side: n also turns once `side_share` (0.5) of its side's living units have personally turned, unless n is an individualist (opportunistic, power_hungry, flippant, defiant, hungry, flirty): those turn only on their own bond and the side never takes them. GUESS: list and share.
4. Scope: turning is against the striker's faction (every unit of it becomes a foe both ways), not just the striker. Third sides stay left be. A change from w32, where only the striker was a foe (test updated).
5. Grudge no longer instant: first blow on an aloof unit leaves it ignoring the striker; a brave/aggressive one turns on the second.
6. `Battle.grudge` now an instance method (reads `bonds`). Answers cached per bond change and per turn (`_turned`), since `_read` asks it constantly.
7. Tuning in `NeutralTuning` / `Tuning/neutral.tres` (new class, not a Skill field). No new names.

## Done
Scripts/NeutralTuning.gd, Tuning/neutral.tres, Bonds.gd (provoke, turned), Battle.gd (grudge), Faction/Read comments, Tests/olent_test.gd (aloof test updated to the bond rule; new test_side_splits).
Mutations (each failed test_side_splits, reverted): individualists empty; witness 0.

## Undone / open
- Witnesses ignore sight (any side-mate within range); no gossip/soothing to restore a bond (Gossip? Sing?) beyond Bonds' usual positive gains (a neutral never gains: no shared fights).
- Bonds with neutrals aren't kept past the battle (only roster pairs are).
