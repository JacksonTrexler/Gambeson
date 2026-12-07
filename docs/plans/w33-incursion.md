# w33-incursion (Wave 33 card 4): Olentian Incursion
User: "building off army squad used for astral envoy, nee scenario Olentian Incursion to test out squads / armies ... players defend, then return to material portals in the void. The void has no stars, it creates gravity throughout the astral: astral platforms orbit around clouds of void. No light escapes the void: sky / pit tiles are nebulous and shapeless."
## Plan
1. Tag `gravity` (mechanic.py), tiles Void Sky + Void Pit (tile.py, `--human`: the user's words), nebulous starless art.
2. `Scripts/VoidTuning.gd` + `Tuning/void.tres` (knobs), `Faction.stance()` (per-scenario override of neutral/aloof on a copy).
3. `Armies/olent_vanguard.tres` (Olent template; martial), general `Olent Warden ??` (unit.py).
4. `Scripts/Incursion.gd` (child of Battle; lays rings round clouds, musters the army, gravity, phases, exit portals) + `Scenes/olentian_incursion.tscn`, `_play.tscn`, Entry scenario.
5. Glossary (docs/g-glossary.md), test, screenshots, encounter-feature rows.
## Calls
(filled as built)
## As built
