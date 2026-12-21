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

## Next
- [ ] before/after tables, tune, remove switches, re-baseline, aliases

## Progress (WIP)
- Switches removed (Perception.gd, Battle.doubt(), PerceptionTuning now numbers: net_floor 0, deceive_margin 2); aliases spy/surveyor/insight
  removed (Effect enum, Memories.recall_of, Perception.recon_rank, WordsTuning, Glossary; tests moved to recall [tag] / recon).
- Hide: + concealment 0.333 x dex mod from rank III (Effect per_mod, min_rank 3): dex 14-18 Hide III = 4.
- Sweep: an effect with min_rank above the cast rank isn't expected on the target.
- Tests: Test.average_eyes() (villagers wis 12 -> 10: recon rank 0, as tests were written) on tests whose subject is concealment.
- Sim outputs: S/hide-off.txt hide-on.txt psim-after1-*.txt, psim-{off2,on2,after2}-{lie,front}.txt (rounds=2).
