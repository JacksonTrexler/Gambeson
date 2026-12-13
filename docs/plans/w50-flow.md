# w50-flow (track G, wave 50)

Card: Pack Hunt, Wolves, turn-flow polish, battle flow review (docs/plans/w50-battle-flow.md), abstraction. Words: docs/agents/answers-2026-12-12b.md.

## Calls (each a question for the host)
- Pack Hunt = a passive reaction (tag `reaction`), user's name (`--human`). Seam: a new reaction trigger `&"struck"` (Battle._struck(): a hostile blow hurt a living target, both cast() exits), not a bespoke counter. Followers get `Battle.grant_interrupt(f, 1, {}, {}, foe)` (Opportunist's `aim`): a free action using their first active, queued, so they strike one after another.
- Packmate = ally with a tag in `PackTuning.tags` (default `pack`, new tag via mechanic.py, `--human`: the user's word) or the holder's pet/keeper (`kept`). Within `reach` 4 tiles of the holder, first active hostile, reaches the foe, payable. Nearest the foe first. Count = `followers_base` 0 + `followers_per_rank` 1 x rank. Each follows once per side turn (`once_per_turn`); a follow-up calls nobody (inside an interrupt). All in Tuning/pack.tres (PackTuning).
- Where: Ranger Forester tree after Sic (pet/companion cluster; prereq Sic). Monsters get it as a unit skill (the Wolf learns it), NOT as a Monster Role option: as an option the summoned monsters' point-spending bought it (monster_test failed: Skeletons buying Pack Hunt is noise). A Monster 'Beasts' path tab is the proper monster tree (backlog; new tab = a name call, ??).
- Wolf: Scenes/wolf.tscn (`--human`), tags beast/predator/pack, level 3, temper coordinated, Strike + Pack Hunt I, faction unaligned (the Meadows summons formations as demons). Placeholder sprite drawn through Util/paperdoll.shade (24x32, three tones + outline, per docs/sprite-design.md), no ??: a placeholder under the user's name.
- Formations/wolf_pack.tres "A wolf pack" (3-5 wolves, weight 0.6) added to the Meadows' formations.
- AI use: the passive fires on any AI cast, so wolves/rangers use it with no planner change; the planner does not yet prefer a blow that calls followers (backlog).
- Pacing: `AI.kin()`/`in_groups()` now count a pack (both bear a pack tag, `PackTuning.as_one`), a pet and keeper both ways and two pets of one keeper as kin: one beat (HUD `_act_alone` already skips the wait between kin).

## Done
1. Pack Hunt + PackTuning + `struck` + Wolf + wolf pack + test (Tests/pack_hunt_test.gd; mutations: reversed order, no tag check, no guard/once-per-turn each failed it).

## Next
turn flow, battle flow review, abstraction notes.

## Update
2. `Battle.free_strike()` lifts Opportunist's and Pack Hunt's duplicated "first active hostile, in reach (and payable)" check into one rule (abstraction note: Opportunist now also needs the strike payable, as the aim cast would fail otherwise). reaction_test.test_joins updated: the Echo passive now also hears `struck` (3 moments, not 2).
3. `AI.kin()`/`in_groups()`: one kin rule via tags (`PackTuning.tags`, `as_one`) in place of "same kind or my pet".
4. docs/plans/w50-battle-flow.md: ranked friction; the HUD-bound wins are specified and backlogged (docs/plans/duet-backlog.md), not built (HUD is track U's).
Baseline: 14760 checks, 0 failed (1330 tests) on dc6843a.
