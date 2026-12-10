# w42-discovery (F189 first paragraph)
Goal: one knowledge system (profile, per place, 4 categories, ??? until found), charts as place-parameterized data, Gamut's portal list shows it, Envoy as Army.
## As built so far
- `Scripts/Knowledge.gd` (state in `Game.knowledge`, saved as `knowledge`; names no Dungeon/Battle/Unit class: avoids compile cycles), `KnowledgeTuning` + `Tuning/knowledge.tres`.
- `Dungeon`: `mechanics`, `secrets`, `charts` fields; `key()`, `entries(cat)`, `chart_drop(roll)`, static `arrive(battle)` (replaces three copies in Meadows/Nexus/Incursion).
- `Item`: `charts` (categories), `place`; `title()`. Items `brochure` (rare, drops), `exploration_guide` ("Dungeoneering Guide", epic, monsters+mechanics), `atlas` (legendary, all four).
- Battle: signal `met(by, u)` from `sighted()`, `where` place key, `Knowledge.watch`, `use_item` reads a chart.
- GamutsTower menu: silhouettes / ??? per entry, "Read <chart>" buttons from the stash.
## Calls (guesses)
1. Rank r = first r listed entries known (plus any found). A chart adds Item.ranked() ranks per category; Brochure=drops, Guide=monsters+mechanics, Atlas=all.
2. chart_chance 0.35 a win, picked by rarity weight (Item.RARITY_WEIGHT); copy of item with `place` (name stays the base name: `title()` shows the place; stash lists show "Brochure").
3. Found: met (side first sights it), killed, dropped, won investigation (+0 extra), won inspect -> next secret, trap sprung -> next mechanic, victory spoils -> drops.
4. Name "Dungeoneering Guide" (user's "Dungeoneering/Exploration Guide"), id exploration_guide; no ?? (user's words).
5. Mechanics/secrets lines for the three dungeons are mine (data, not names).
## Envoy
`Scripts/ArmyCamp.gd` (child of Battle): Olent Vanguard ?? army musters at Battle.ready, squads at 3 spots, `heads` 9, scale 0.5 (guesses); the nine hand-placed Olent nodes removed; astral_test.test_envoy updated.
## Tests
knowledge_test.test_knowledge (new, one); tower_test.test_portal_menu, meadows_test.test_tower_difficulty, astral_test.test_envoy updated; run.gd resets Game.knowledge/place. Mutation: killed-> downed fails it. Suite 14444 checks, 0 failed (1279 tests).
## Undone
Stash/HUD item lists show "Brochure" not "<place> Brochure" (title() only in the portal menu); no in-battle HUD Read button (use_item works); size-up rolls (Perception) beyond investigated/inspected; Entry-screen scenario places key by scene name only.
Shots: scratchpad/shots-w42-discovery/portal-before.png, portal-after.png.
