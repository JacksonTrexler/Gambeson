# w36-armies-dynamic (Card C)
Goal: armies draw members by tag query over all unit scenes; weighted picks; Hexbound Host -> Hexbinder; Olentian Incursion in Gamut's Tower.
## Calls (guesses)
- Tags `general`, `commander` (user's words, no ??) on witch_general/reach_paladin/ranger_general/olent_warden and olent_mage/knight/void_tamer/brute.
- Army fields: general_tags, commander_tags, lead_kinds, troop_tags, outside_kinds, partner_tags, solo_tags (lists removed). Pool = Scenes/*.tscn rooted in unit.tscn, same faction as army.
- ArmyTuning: pick_power 0.5 (weight = strength^-0.5), tag_weights {summon 0, dangerous 0.5}, army_pool_power 0.5, encounter_weight 0.25 (replaces encounter_chance 0.2).
## Done
- Army.gd query/pick; tags; tuning fields (WIP)
## Next
- Meadows unified draw, .tres armies, rename Hexbinder, Dungeon entry, test
