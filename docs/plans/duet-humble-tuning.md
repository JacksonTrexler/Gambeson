# duet-humble-tuning

Goal (queue card w86-humble-tuning, ?855): Humble held 65-70% in 3v3 duels, a little over w86's 55-65% target; a number-only look (AP 5 and cost 3 the levers; `cut_share`, `cut_min` stay). The card as handed to this thread read "from ~53% to 65-70%"; measured first: it was not at 53%.
Files: `Skills/humble.tres`; new `Tests/sims/duel.gd` (the w85/w86 scratch duel, now in the repo).
Harness: `Tests/sims/duel.gd -- skill=humble role=warlock n=60 [levels=1,5,10] [set=ap:6] [first=60]`: 3v3 warlocks on the open field, side A's units each also hold the skill, A and B swap columns each seed (Lancin plays first), both sides `level_up()` N-1 times, 30 rounds. Prints `DUEL ... a_wins=% casts=/fight`. Run in the cloud workspace, Godot 4.8-stable.

## Calls
- [T0] `humble.ap` 5 -> 6 (one knob, +20%: inside the 0.5x-2x band and the 25% step). Cost 3 unchanged: cost does not bind (AP 6 at cost 3 and cost 4 gave identical fights; AP 5 at cost 5/6 moved L5/L10 a few points, L1 not at all).
- [T1] Reading of the target: 55-65% from w86 and docs/queue.md. AP 6 lands at 67/58/60: L5/L10 inside 55-65, L1 two points over it and inside the handed card's 65-70. AP 7 not tried (w86: 52/55/47, under 50 at L10).
- [T0] The duel sim joins `Tests/sims/` (not the suite, not the nightly) so the next number look can re-run it; `set=` overrides fields in memory only.
- [T2][taste] No names made up.

## Results (A wins %, L1 / L5 / L10)
| Run | seeds | control (no skill) | Humble AP 5 (before) | Humble AP 6 (after) |
|---|---|---|---|---|
| sweep | 0-59 | 58 / 50 / 42 | 75 / 72 / 62 | 65 / 57 / 58 |
| confirm | 60-179 | - | 70 / 69 / 65 | 68 / 58 / 61 |
| all 180 | | | **72 / 70 / 64** | **67 / 58 / 60** |

Casts/fight (seeds 0-59): AP 5 5.8 / 9.2 / 11.9 -> AP 6 4.4 / 7.1 / 8.6: still cast every fight.
Other sweep points (seeds 0-59): AP 5 cost 5: 75/67/60; AP 5 cost 6: 75/63/63; AP 6 cost 4: 65/57/58 (= cost 3).
Note: w86 measured AP 6 at 48/55/58 with its scratch harness; this harness reproduces its AP 5 row within noise (w86 67/70/65), so the AP 6 gap is the fights since w86, or the harness, not the number. n=180 still carries about +/-3.5 points.

## Suite
Full run: 16277 checks, 2 failed (1613 tests). `ideas_test.test_ideas_budget` (a frame-time budget) fails the same way on origin/main in the cloud workspace; `skills_test.test_wiring` failed only for the new sim's missing `.uid` (now committed; passes). Soak: 16453 checks, 1 failed (the same budget test); digest 1155142943, the same on origin/main (none of the 30 seeds plays Humble). `skill.py check` ok.
