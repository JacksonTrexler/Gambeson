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
