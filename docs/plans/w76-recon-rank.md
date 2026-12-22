# w76-recon-rank (card 1 of docs/plans/w76-consolidate.md)

Goal: `Perception.recon_rank(o, tags := [])` = wis mod + `recon` stat (by tags) + `insight`, held per stretch (`Unit.hold`, key `[&"recon_rank", tags]`); wisdom gates read it. Behaviour-neutral: `PerceptionTuning.wis_in_net` (Tuning/perception.tres) false.

## As built
- Perception.gd: `recon_rank`, `net_recon` (the contest's recon: stat alone while wis_in_net off; else max(rank,0)), `inquiry(t)` (inquire + t's tags). net_recon replaces `o.stat(recon, ..)` in unit(), fools(), tile(), Battle._plain. fronts_to and _dim read rank.
- Unit.insightful(): rank > 0. Battle: doubt close (inquire tags), _wary_check (WARY_TAGS, rank >= mod of stat_at(high) = 2), _plain (rank <= -3), _watch / survey reach / _look_ahead (SURVEY_TAGS), is_close (inquiry), perception_range. Mirage.glance reach (survey).
- Tags.PARENT: inquire, survey, evaluate, wary -> recon (hidden: colour only via `mechanic.py color recon`, no Glossary term). Perceptive's tags [recon].
- Test: perception_test.test_recon_rank_table (11 rows x 2). Mutation: rank without `recon` -> 5 fail.

## Calls
1. `recon` parent added by hand in Tags.PARENT + `mechanic.py color recon "#a9c9a0"` (the tool's `tag` always writes a Glossary term; a hidden parent has none). Colour is mine.
2. wis_in_net off also keeps `insight` out of the net (neutral: insight never counted there).
3. Range: `(wis + 2*max(rank - wis mod, 0)) / (1+fog)`: a recon penalty takes no range away (a negative range would read as "no limit" in callers; ai_tactics.test_far_reads pins it).
4. Gates now count recon (an untagged +recon makes a unit insightful, as the doc says): persona_test (test_insight, test_embellish setup) and astral_test.test_strategy set wisdom so rank is 0 where they meant "not insightful". Edited setup only, same assertions.
5. _watch cadence, survey reach and Eyes Forward's reach (Battle ~3108-3185) also read the rank with [survey]: same survey gate as the table's row; not in the table's list.
6. Wary gate: rank >= 2 derived from Difficulty.stat_at(WARY_WIS) (14 -> mod 2); the check_bonus clause stays.
7. Gates use rank rounded (roundi) where an int is needed (survey reach, watch, glance).

## Results
Start: full 15741 checks, 1 failed (pad_test.test_pad_buttons, pre-existing flake; 1433 tests); soak 15917, 0 failed. After: full 15763, 0 failed (1434 tests); soak 15939 checks (+22 new), 0 failed, seed/wave lines identical to baseline.
Undone: HUD/help wording ("awareness"), other recon readers outside the table (card 4).
