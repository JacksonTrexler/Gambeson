# w66-stat-icons: composable stat, buff and debuff icons (32, 16, 8 px)

Card: S/briefs/w66-stat-icons.md. User words: docs/agents/answers-2026-12-16.md.

## Plan
1. `Util/stat_art.py`: glyph definitions (PIL primitives / ASCII per size, material ramps, auto-shading) -> `Icons/Stats/<glyph>-<size>-ai.png`, `mod-<m>-<size>-ai.png`, `Icons/Stats/stat-icons.json`. Run: `icon.py stats`.
2. `icon.py stat <name> [--mod m]... --size N [--out]`: compose; `icon.py check`: stat icons too.
3. `Scripts/StatIcons.gd`: `icon(stat, mods, size)` composed + cached, same rule.
4. Test: Godot compose == Python compose (OS.execute icon.py).
5. Sheet `docs/sprite-ref/stat-icons.png`; live use: StatHexagon labels -> 8 px icons.

## Calls
(see As built)

## Done / next
- [ ] art  - [ ] compose py  - [ ] check  - [ ] gd loader  - [ ] test  - [ ] sheet  - [ ] hexagon  - [ ] suite/launch
