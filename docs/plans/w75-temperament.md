# w75-temperament
Goal: six stat one-liners (user, 2026-12-21, verbatim bar "wherwithal" -> "wherewithal"); computed temperaments psychopathic / anxious.

## Calls
- One-liners: `StatScale.MEANING` (one source). Shown as the hover on each StatHexagon icon (hexagon had no tooltip; the user's 2026-12-12 "no 'high' tooltip" stands: only the icon hover, nothing elsewhere) and under `## Abilities` in docs/help/character.md (a test checks the page holds them).
- Temperaments are tags: `Unit.has_tag(&"psychopathic"/&"anxious")` asks `Temperament` (Scripts/Temperament.gd), computed from cha/wis, cached in `Unit.hold()` (the per-stretch effects cache, dirtied with the effects/stat inputs) - no new per-unit dirty list. Tags made with `mechanic.py tag --human` (user's names, no ??), kind condition.
- Thresholds: Tuning/temperament.tres, `high`/`low` words -> Difficulty.stat_at (14 / 8), both inclusive.
- Psychopathic: anti-social weights x1.5 (Social.factor, after the clamp; so past `most`). Trust call: a charming liar reads as MORE trustworthy to the dim, LESS to the wise: Perception.trickery adds clamp(-viewer wis mod x 0.5, +-2) (trickery = how far its tale is believed; no other "trust" read existed).
- Anxious: unease gain x1.5 (Anxiety.eased, new `worry()`); bonded slack: each Bonds.mod rung of the best bond with a friendly unit within Bonds.NEAR takes 0.25 off the extra; 2 rungs -> 1.0.
- `Anxiety.eased` gained an optional `bonds` arg; callers inside Anxiety pass battle.bonds.

## Tests (Tests/temperament_test.gd)
thresholds table; anxious gain + slack; psychopath anti-social weight; trickery by viewer wis; one-liners in help. Mutations (each failed the test, reverted): `>=`->`>` in fits; worry removed; anti_social_x removed; trust term zeroed.
