# w36-terrain (F156, F154, F163)

## Calls (guesses, record as ?-questions)
1. Tall grass: enter 2 (difficult); it never had brush. Kept grass/shrubbery/tall tags.
2. Weeds, Foliage (user names, no ??): reeds' rules minus water: tags shrubbery+brush, enter 3, concealment effect; no wet/water/depth/douses. Both identical (differ in art/tint only).
3. Meadows placement (Tuning/locale.tres, LocaleTuning "Meadow growth"): foliage where tall-grass noise > 0.62 (thick heart of a patch), weeds where the fine reed noise > 0.55 on open grass. Meadows.BRUSH grounds set battle.screens.
4. Energizing shrine (user's word): new tile, tags beneficial/shrine/stone, effect ap +0.2 while standing (guess).
5. Temples: Locale gains `rows` + `key` (text-map ground laid by Battle._ready via Locale.lay, Battle.lay_locales). Holy temple area (11,1,7,6): 5 shrines. Unholy temple (20,1,7,6): 6 hidden spike traps, 5 stew, 1 Energizing shrine at centre (23,4). Tags: shrine / shrine+trap (existing). Tests/run.gd turns lay_locales off: the tests' museum stays 10x8 (21 edge-dependent tests failed when the map was widened).
6. Gravity: Terrain.gravity_rank (void pit 9 = old radius 9). Reach = rank tiles per source (VoidTuning.radius removed). Resist: Battle.check str_dex (Hybrid, weakest mod, eased a rung) vs Hybrid.dc(resist=standard, rank = round(rank*0.34)=3) as a Save; VoidTuning.resist, resist_rank, resist_stat.
## Tests
- reeds_test.test_weeds_foliage_tall_grass (new): weeds/foliage/tall grass data, foliage screens sight, both temples' contents.
- incursion_test.test_gravity: weakling forced (resist=impossible), reach = rank, strong unit resists. Mutation: removing resists() fails it.
## Undone
- Glossary entries for Weeds/Foliage tiles (no terrain glossary path); no HUD.
