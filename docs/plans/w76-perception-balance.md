# w76-perception-balance (card 5 of docs/plans/w76-consolidate.md)

Goal: PerceptionTuning switches on (wis_in_net, cha_in_trick, rank_deceives, one_defeat), measured with big sims, per-rank
amounts tuned, switches and their off-branches removed (PerceptionTuning keeps numbers only), seeds re-baselined, the one-wave
aliases (spy, surveyor, insight) removed.

Start: 15816 checks, 0 failed (1439 tests).

## Sim
`Tests/sims/perception_sim.gd` (new, not in the suite): `godot --headless --path . -s Tests/sims/perception_sim.gd -- [hide] [lie] [front] [fight] [n=4] [rounds=4]`.
- hide: 10 viewers (12 classes in turn, wis W) vs 10 Rogues 4 tiles off, Hide rank R, dex D. unseen = hid before the viewers came;
  watched = re-hides in their sight each round (Battle.investigate() rolls). holds = not located; masked = net < 0. Viewers look
  harder each turn start (_look_harder()).
- lie: 6 Bards, Disguise Self R, cha C vs 6 foes wis W: share deceived, mean over rounds (doubt() each turn start).
- front: Personify R, cha C, viewers foe / ally / ally with the Bard's Conspire on.
- fight: win rate of the trickster side (Rogues Hide III dex 16 vs 10 Rangers; Bards cha 16 Disguise II + Personify II vs 6 Clerics).

## Tables (before = switches off / switches on, untuned / as built)
n=4 seeds, rounds=4 (hide), rounds=2 (lie, front: the fresh disguise, before rank I lapses). Fractions of viewer-liar pairs.

Hide, holds (not located) / masked (net < 0); unseen (hid before the viewers came); watched (re-hides in sight each round):

| Hide | dex | wis | before | switches on | as built |
|---|---|---|---|---|---|
| I | 16 | 10 | 0.00/1.00; 0.00/0.85 | 0.00/1.00; 0.00/0.90 | 0.00/1.00; 0.00/0.90 |
| I | 16 | 14 | 0.00/1.00; 0.00/0.76 | 0.00/0.00; 0.00/0.00 | 0.00/0.00; 0.00/0.00 |
| II | 16 | 10 | 0.00/0.70; 0.00/0.56 | 0.00/0.73; 0.00/0.65 | same |
| II | 16 | 12 | 0.00/0.68; 0.00/0.51 | 0.00/1.00; 0.00/0.90 | same |
| II | 16 | 14 | 0.00/0.68; 0.00/0.52 | 0.00/0.00; 0.00/0.00 | same |
| III | 16 | 10 | 1.00/1.00; 0.89/0.89 | 1.00/1.00; 0.93/0.93 | 1.00/1.00; 0.93/0.93 |
| III | 16 | 12 | 1.00/1.00; 0.87/0.87 | 0.00/0.71; 0.00/0.63 | **1.00/1.00; 0.90/0.90** |
| III | 16 | 14 | 1.00/1.00; 0.84/0.84 | 0.00/1.00; 0.00/0.89 | 0.00/0.67; 0.00/0.56 |
| III | 10 | 12 | 1.00/1.00; 0.76/0.76 | 0.00/0.70; 0.00/0.62 | same (no knack at dex 10) |
| III | 10 | 14 | 1.00/1.00; 0.74/0.74 | 0.00/1.00; 0.00/0.80 | same |
(dex 10 ranks I-II as dex 16.) Wis 14 sees through I-II fully (masked 0.00, was 1.00/0.67); Hide III by a dex-16 holds against wis 10-12
(1.00), is placed but not identified by wis 14.

Lies (Disguise Self, foes; before / switches on / as built):

| Disguise Self | cha | wis 8 | wis 10 | wis 12 | wis 14 |
|---|---|---|---|---|---|
| I | 14 | 0.21 / 1.00 / 0.99 | 0.21 / 1.00 / 0.77 | 0.16 / 0.98 / 0.17 | 0.15 / 0.66 / 0.00 |
| II | 14 | 0.84 / 1.00 / 1.00 | 0.81 / 1.00 / 0.99 | 0.79 / 1.00 / 0.77 | 0.73 / 0.98 / 0.17 |
| III | 14 | 1.00 / 1.00 / 1.00 | 0.99 / 1.00 / 1.00 | 0.99 / 1.00 / 0.99 | 0.98 / 1.00 / 0.77 |
| I | 16 | 0.23 / 1.00 / 1.00 | 0.21 / 1.00 / 0.99 | 0.21 / 1.00 / 0.77 | 0.16 / 0.98 / 0.17 |
| II | 16 | 0.88 / 1.00 / 1.00 | 0.84 / 1.00 / 1.00 | 0.81 / 1.00 / 0.99 | 0.79 / 1.00 / 0.77 |
| III | 16 | 1.00 / 1.00 / 1.00 | 1.00 / 1.00 / 1.00 | 0.99 / 1.00 / 1.00 | 0.99 / 1.00 / 0.99 |

| Personify I front | cha | viewer | wis 8 | wis 10 | wis 12 | wis 14 |
|---|---|---|---|---|---|---|
| I | 12 | foe | 0.00 / 1.00 / 0.18 | 0.00 / 1.00 / 0.00 | 0.00 / 0.14 / 0.00 | 0.00 / 0.00 / 0.00 |
| I | 12 | ally | 1.00 / 1.00 / 1.00 | 1.00 / 1.00 / 0.00 | 0.00 / 1.00 / 0.00 | 0.00 / 0.00 / 0.00 |
| I | 14 | foe | 0.00 / 1.00 / 0.75 | 0.00 / 1.00 / 0.18 | 0.00 / 0.64 / 0.00 | 0.00 / 0.14 / 0.00 |
| I | 14 | ally | 1.00 / 1.00 / 1.00 | 1.00 / 1.00 / 1.00 | 0.00 / 1.00 / 0.00 | 0.00 / 1.00 / 0.00 |

Fights (trickster side's win rate / standing difference, n=4): Rogues (Hide III, dex 16) vs 10 Rangers wis 10: 0.25 / 0.75 / 0.75;
wis 14: 0.00 / 0.00 / 0.00. Bards (cha 16, Disguise II + Personify II) vs 6 Clerics wis 10: 1.00 / 1.00 / 1.00; wis 14: 0.75 / 0.75 / 0.75
(standing +2.5 / +3.2 / +2.0).

## Calls
1. PerceptionTuning.deceive_margin = 2 (new number; Perception.outwits()): a lie fools when Trickery rank >= Recon rank + 2. At 0 (the
   switches as designed) a cha-10 front fooled every wis-10 foe, cha-14 Disguise I fooled wis-14 foes 0.66, and combat seeds 0-7 ran to 100
   turns. 2 gives dim 0.99-1.00, wise 0.00-0.17 at cha 14-16 rank I (cha 14 rank II 0.17).
2. Twist is measured from the margin's edge: (trick - margin) / (2 x recon rank), so the edge of fooling is half twisted, as the tie was.
3. PerceptionTuning.net_floor (0) floors the wis mod only, not the rank: a recon penalty (Fog) still costs an average eye. The design said max(rank, 0).
4. Hide: + concealment 0.333 x dex mod from rank III (data: Effect per_mod dexterity, min_rank 3). Dex 14-18 Hide III = 4; dex 10 stays 3.
   Ranks I-II unchanged. Vanishing Act (cha) left alone: no sim covers it.
5. Disguise Self, Conspire's ally share (card 2 call 4) and the rest unchanged: the margin did the work. Open: wise viewers are still
   fooled by cha-16 Disguise II (0.77) and by any Disguise III (0.77-0.99); read as rank III's payoff, not "rarely". Lower Disguise
   Self's per rank (0.67?) if the user wants wise eyes to win more.
6. Personify's rank adds nothing to the Trickery rank (card 2 design: a front only makes lies() true): Personify I and III read the same
   in the front sim. Question for the user.
7. Conspire with no front or trickery no longer fools allies (lies() gate); stance_test.test_conspire gives the unit a front.
8. trick_rank floors at 0, so a bare front fools any viewer of recon rank <= -2 (wis <= 7; was wis mod <= -3): lure_test.test_gullible.
9. Finding (not changed): net -1 shows no hint, so nothing is inspected: Hide II holds better against wis 12 (masked 1.00) than wis 10 (0.70).
10. A rank II illusion (Trickery rank 2.5) no longer fools a wis-12 viewer (illusion_test: the fooled one is wis 10).
11. Aliases spy, surveyor, insight: no data used them (Skills, Items, Effects, Races, Terrain); mechanic.py has no remove, so out of
    Effect.gd's enum and docs by hand, then mechanic.py check ok.

## Tests re-based (behaviour change, not bugs)
- Villagers are wis 12 (recon rank 1, now a level deeper into concealment): Test.average_eyes() (wis 10) where the subject is
  concealment; Test.wise_checks(u, w) where a test cranks wisdom to win a check but reads as written (recon offset on evaluate, grass,
  trap); sharp() adds recon 2 on evaluate/inquire (sees through the Siren's rank 6). Files: ai_tactics bio command coordinate evidence
  hud marks path perception prep specialist stealth suspicion trap vanish watch.
- Lies by rank and margin (liars given cha 12-14 or viewers recon): hud, perceive, persona, stance, lure, warlock, specialist, suspicion,
  vanish, aquatic, illusion, stars, perception (siren_fools, tonefoolery, twist, ai_spares_beloved, deceived_by_rank).
- Switch tests folded into the one rule: perception_test (recon_rank_table, trick_rank_table, deceived_by_rank, defeated_one_count).
- Aliases: recall_test, judgement_test (recall [force]), persona_test (recon).
- sweep_test: an effect with min_rank above the cast rank isn't expected on the target.
- fogbank_test: a con-1 save retried up to 3 times (rng draws moved). lure_test.test_ramuts_ire: wis 8, up to 40 turns (cha 60 in the rank).
- ai_tactics_test.test_approach_weighs_opportunist: its retreat leg has 1 tile of walk, not 2 (with wisdom in the net its 2-tile walk found
  a far tile out of her reach; bisected to wis_in_net alone).
## Next
- see report

## Progress (WIP)
- Switches removed (Perception.gd, Battle.doubt(), PerceptionTuning now numbers: net_floor 0, deceive_margin 2); aliases spy/surveyor/insight
  removed (Effect enum, Memories.recall_of, Perception.recon_rank, WordsTuning, Glossary; tests moved to recall [tag] / recon).
- Hide: + concealment 0.333 x dex mod from rank III (Effect per_mod, min_rank 3): dex 14-18 Hide III = 4.
- Sweep: an effect with min_rank above the cast rank isn't expected on the target.
- Tests: Test.average_eyes() (villagers wis 12 -> 10: recon rank 0, as tests were written) on tests whose subject is concealment.
- Sim outputs: S/hide-off.txt hide-on.txt psim-after1-*.txt, psim-{off2,on2,after2}-{lie,front}.txt (rounds=2).

## As built
- Suite: start 15816 checks, 0 failed (1439 tests); end 15571 checks, 0 failed (1439 tests) (fewer checks: the switch-off columns and
  alias rows folded away). Soak: 15747 checks, 0 failed (1439 tests, soak).
- Mutation: outwits() without the margin -> perception_test.test_deceived_by_rank fails 3. The Hide knack is data (sweep casts it).
- Checks: mechanic, skill, tile, item, role, unit ok; launch log clean (only "resources still in use").

## Review pass (host, 2026-12-21)
1. **Host stamp:** Disguise Self's trickery is 1, +1 from rank II (two flat effects, min_rank 2; was 1 a rank). Rank III buys its length
   (2 turns a rank), not more lie. Wise (wis 14) fooled at rank III: cha 14 0.77 -> 0.17, cha 16 0.99 -> 0.77; cha-16 rank II stays 0.77;
   dim (wis 8) 1.00. Cha-16 rank III can't go under 0.3 while cha-16 rank II stays at 0.77: a rank III never lies worse than its rank II.
2. Personify lends trickery 0.5 a rank (data, no new field: the stat its rank already counts through, as Hide's concealment). Front
   sim, foes: cha 14 Personify I -> III, wis 10 0.20 -> 0.79, wis 12 0.00 -> 0.20; allies wis 12 0.00 -> 1.00. Cha 12: I 0.00, III 0.20 (wis 10 foe).
3. Fights, 8 seeds (before / as built): Rogues (Hide III dex 16) vs Rangers wis 10 0.25 -> 0.62 (standing -1.2 -> +0.1), wis 14
   0.00 -> 0.38; Bards vs Clerics wis 10 1.00 -> 1.00, wis 14 0.88 -> 0.62. The 4-seed "unchanged" compared switches-on to as-built; the
   swing from before is real: Hide III at dex 16 is concealment 4 (the knack), unplaceable by wis 10. Both moved toward 0.5; within 8-seed
   noise of it, so not nudged.
4. Vanishing Act III, cha 16, vs wis 12 (one row, not tuned): unseen holds 1.00 -> 0.00, masked 1.00 -> 0.20 (watched 0.89 -> 0.17
   masked). It has no knack: concealment 3 against recon rank 1. A cha knack like Hide's would mirror it: a question.
5. Re-based: stars_test (the Princess's Personify III, Trickery rank 3.5: the starman takes recon 3). astral_test.test_envoy's seeded
   battle ends sooner, so the suite counts fewer checks (15571 -> 15336; per-turn checks). origin/main had not moved: nothing to merge.
   Suite 15336 checks, 0 failed (1439 tests); soak below.
   Soak: 15512 checks, 0 failed (1439 tests, soak)
