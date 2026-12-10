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
