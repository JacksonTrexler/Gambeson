# w79-luun: Luun's identity in play (card 3 of `gods-luun-garbulon.md`)

Brief: card 3; reading from `w79-gods.md` Next. Luun "takes great joy in the complications and complexities of life. Patron of stall comps, odd-makers, and 'complicated' characters"; "Rich exploration and exploitation of Gambeson mechanics ought to be a reward in itself, and rewarded *in* itself." (the user, 2026-12-17).
Baseline: the first full run went in mid-build (stubs in): 15483 checks, 8 failed, all from this card's stubs; the base had 0 failed.

## Built (as built)
- `Unit.complexity()` / `Unit.complexity_of(effects)`: distinct conditions on a unit (`Effect.conditions()`: by label, so Haste's two effects count once), good and bad. The one count for any rule rewarding or punishing "a lot going on".
- `Battle.round_now()`: the battle's round (`rounds_since(0)`), the one reading of fight length.
- **Intricacy ??** (`Skills/intricacy.tres`, `Behaviours/intricacy.gd`, passive, magical dark int): each hit it lands +`per_condition` (1) per condition on the target and (`counts_self`) itself, up to rank. `striking` hook; AI via `forecasting`.
- **Long Night ??** (`Skills/long_night.tres`, `Behaviours/long_night.gd`, passive, magical dark con): each hit taken −`per_step` (1) per `rounds_per_step` (2) rounds, up to rank, never below `least` (1). `hurt` hook.
- **Complicate ??** (`Skills/complicate.tres`, data only, magical dark cha curse): wis save (ranked), range 3 + rank; fret 1 (unease each turn) and luck −rank for 2 + rank turns; "low ap" (2 AP, 1 cost). Two conditions: feeds Intricacy, anyone's.
- Tree `Trees/luun.tres`: Pray → Intricacy → Long Night; Pray → Complicate.
- Glossary term **Complexity** (condition, #8f7fd6), linked from Intricacy; `docs/help/generated/*` regenerated (`help.py gen`; the committed pages had empty definitions: fixed by the regen).

## Calls
- [T1] Ramut's Wrath isn't in the code (only named in the brief), so there was nothing to lift; `Unit.complexity()` is where Wrath should read from when built.
- [T1] "A lot going on" = distinct conditions in `timed` (statuses others or skills put on it), not passives, toggles, gear or Reserves.
- [T1] Intricacy counts holder + target ("complicated characters" and the fight's complications), capped at rank; damage-only (heals untouched).
- [T1] Moon theme = flavour only: Long Night's steps grow by round ("waxing"); no phase cycle, no night tiles.
- [T2][taste] Stall reward as damage taken down per hit (hurt hook), not regen or Defense: works vs every hit, floor 1.
- [T1] Skills on Luun's own tree, not a new tab.
- [T1] HUD forecast doesn't show Intricacy's target-dependent bonus (striking isn't in `damage_range()`); the AI sees it via forecasting.
- [T1] AI reads the target's true statuses in forecasting (Forecast has no Read): minor omniscience, as Heavy Strike's.
- [T0] per_condition 1, counts_self true; rounds_per_step 2, per_step 1, least 1; Complicate fret 1, luck −1/rank, turns 2 + 1/rank, range 3 + 1/rank, "low ap"; Complexity colour #8f7fd6.
- [T1] Name "Complexity" from the user's words ("complexities"): no ??.
- [T3] ASK: none new (Luun's pronoun still open from w79-gods).

## Tests (by seam; mutation spot-checks)
- `Tests/intricacy_test.gd`: `test_complexity_counts_conditions` (mutation: count raw effects -> 2 fail); `test_intricacy_adds_per_condition` (mutation: striking adds 0 -> 3 fail).
- `Tests/long_night_test.gd`: `test_long_night_grows_by_round` (mutation: steps ignore round -> 2 fail).
- Complicate: data only, sweep covers.

## Done
Suite 15508 checks, 0 failed (1486 tests); skill/mechanic/help checks ok; launch clean (only the known resources line).

## Next
- Ramut's Wrath, when built, reads `Unit.complexity()`.
- HUD forecast of Intricacy (a forecast hook for passives on the HUD side), if wanted.
