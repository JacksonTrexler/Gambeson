# w86-dominance

Goal: Humble (92-95%) and Death (87%) dominate 3v3 level-1 duels (w85-ai-debuffs); tune to ~55-65% held, still used; check levels 5 and 10. Host stamp: T0/T1, no user ask.
Files: `Skills/humble.tres`, `Skills/death.tres`, `Behaviours/humble.gd`, `Behaviours/slay.gd`, `Tests/last_stand_test.gd`, `Tests/sol_test.gd`.
Harness: S/duel86.gd (= w85's duel84.gd + `level=N`: both sides' units `level_up()` N-1 times) via S/duel.sh; same field, role (warlock holds Humble, cleric holds Death), alternating sides, n=60, 3v3, A holds X.

## Calls
- [T0] `death.roll_bonus` 0 -> -7 (check difficulty; the user's rule "tune by check difficulty"). Sweep L1/L5/L10 A wins %: 0: 87/92/93; -4: 73/75/77; -6: 65/65/67; -7: 58/62/63; -8: 50/53/57. Casts/fight 3.0 throughout (one Sweet Nothing each: the reserve, not AP, limits it). AP 6 / cost 6 unchanged.
- [T1] Death's roll read `bonus = req[0]` only: `Skill.roll_bonus` / `roll_per_rank` were ignored for stands_in skills. `slay.gd` takes() and odds() now add `roll_bonus + roll_per_rank x ri` (forecast and roll agree); describe_as shows " - 7". No new Skill field. Level Down (level_drain.gd) not touched (still ignores it). Test `last_stand_test.test_death_roll_bonus` (forecast follows it; -100 never takes, +100 always); mutation: dropping the term from takes() fails the -100/+100 checks.
- [T0] `humble` ap 1 -> 5, cost 0 -> 3, hand-priced (was `costs = "low ap, low cost, flat rank"`: the calculator gave 1 AP / 0 cost because Humble's impactful effect counts 0 points; `skill.py cost humble hand --points 1` shows the calculator's own price for an impactful effect is 4 AP / 3 cost; cost 3 is that, AP is raised one more). AP sweep (cost 3-6, cost barely moves it), L1/L5/L10 A wins %: 1 AP/0: 95/97/100; 4: 65/75/72; 5: 67/70/65; 6: 48/55/58; 7: 52/55/47. 5 AP chosen (6 sat under 50% at L1; 5.5 rounds to 6). Casts/fight (L1/5/10): 9.6/19.5/24.2 -> 6.2/10.0/12.3.
- [T0][T1] Humble's cap: `cut_share` (0.01) and `cut_min` (1) are now `@export` knobs on `humble.gd` (were literals 1% and 1 HP), defaults unchanged, so the cap's "take HP" is numeric, no code branch. Measured at 4 AP / 3 cost: cut 0 and 0 (a pure heal lock that takes none of the foe's HP) wins 20/12/13% - too weak, so the 1 HP cut stays; price was the lever. describe_as follows the knobs. Test `sol_test.test_humble_cut` (no cut: hurt unit capped at its HP, none lost; default: 1 off; text).
- [T2][taste] No names made up.

## Results (duels n=60, A wins %, base -> after)
| X | L1 | L5 | L10 |
|---|---|---|---|
| Humble | 95 -> 67 | 97 -> 70 | 100 -> 65 |
| Death | 87 -> 58 | 92 -> 62 | 93 -> 63 |
Casts/fight: Humble 9.6/19.5/24.2 -> 6.2/10.0/12.3; Death 3.0 -> 3.0 at every level.
Skill-use sim (3 seeds x 6 scenarios, held/cast), base -> after: Death 37/9 -> 50/16; Humble 31/1 -> 35/0. Humble's one base cast was a cheap (1 AP) cast in one row; at rank I its reach is its own tile, the sim rarely has AP + reach + mana (w85 probe) and it was 0 at 4 AP too; the duel casts (above) are its real use. Never-cast list 31 -> 28 (noise: held counts shift with each fight).
Digests: combat soak 1830964173 -> 1830964173; busy_fight 10 n=3 1735063056 -> 1735063056 (neither fights with Humble or Death: none moved).
Suite: 16006 checks, 0 failed (1544 tests; base 15999/1540). skill.py check ok. Existing tests changed: none (sol_test.test_humble and the Death tests still pass as written).
