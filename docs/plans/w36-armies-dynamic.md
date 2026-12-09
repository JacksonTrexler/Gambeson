# w36-armies-dynamic (Card C)
Goal: armies draw members by tag query over all unit scenes; weighted picks; Hexbound Host -> Hexbinder; Olentian Incursion in Gamut's Tower.
## Calls (guesses)
- Tags `general`, `commander` (user's words, no ??) on witch_general/reach_paladin/ranger_general/olent_warden and olent_mage/knight/void_tamer/brute.
- Army fields: general_tags, commander_tags, lead_kinds, troop_tags, outside_kinds, partner_tags, solo_tags (lists removed). Pool = Scenes/*.tscn rooted in unit.tscn, same faction as army.
- ArmyTuning: pick_power 0.5 (weight = strength^-0.5), tag_weights {summon 0, dangerous 0.5}, army_pool_power 0.5, encounter_weight 0.25 (replaces encounter_chance 0.2).
- Armies: witch_corp lead magic; reach_defenders lead martial+hybrid, outside ranged/specialist; voidriders lead ranged, partner monster+beast; Hexbinder (renamed from Hexbound Host ??, file hexbinder.tres, no ??) solos monster+commander 25%; olent_vanguard lead martial. Reach may now draw Olent Warden as general (pool is dynamic).
- Meadows: one weighted draw over formations (weight) and armies (draw_weight x encounter_weight 0.25); replaces encounter_chance 0.2. Army draw_weight = weight x troops^0.5.
- Olentian Incursion: Dungeons/olentian_incursion.tres, 3rd portal of Gamut's Tower; Incursion.gd now takes Game.difficulty and dungeon rewards (no rewards listed).
## As built
Tests: army_test updated (pool via tagged temp units), new test_pool_draw. Mutation: query ignoring tags fails 9. Suite 13426 checks, 0 failed. Launch log clean.
Undone: Astral Envoy still hand-placed; no ranged focus template; nearby (non-army) spawn chances untouched (formation weights already weights).
