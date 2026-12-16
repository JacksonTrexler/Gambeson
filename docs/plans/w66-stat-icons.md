# w66-stat-icons: composable stat, buff and debuff icons (32, 16, 8 px)

Card: S/briefs/w66-stat-icons.md. User words: docs/agents/answers-2026-12-16.md.

## Calls
1. **Source of the art:** `Util/stat_art.py` draws the set; `icon.py stats` writes `Icons/Stats/*-ai.png`, `stat-icons.json` and the sheet. 32 and 16 rasterise shapes (32-unit space) natively on each grid, then auto-shade per material (top band light, lower/outer edges shadow, lower corners deep at 32; no outline). 8 px is hand-placed ASCII, 2-3 tones. The owl and the small marks at 16 are ASCII too (rasterising lost the owl's eyes, the arrows read as crosses). Real art replaces a PNG at the same path; rerunning `stats` would overwrite it.
2. **Ramps:** 4 tones, V step .08 (.06 for light materials), span .24, shadows lean ≤4° toward blue, lights ≤3° warm (spec 4). Declared in the JSON; `icon.py check` fails a colour outside a glyph's declared ramps, >4 tones of one ramp, non-binary alpha, a wrong size, a missing or unlisted file.
3. **Names:** files by stat: `<stat>-<size>-ai.png` is the default glyph, `<stat>-<alt>-...` an alternate (intelligence-star, intelligence-diamonds, wisdom-eye, constitution-apple, charisma-smiley). Shown names by depiction (Heart, Book, Owl...). AI-invented: DEX glyph "Feather ??", modifiers "Up arrow ??" and "Decay ??" (red minus with circling arrow, the regen counterpart: drains each turn).
4. **Health** = deep-red heart bearing a neutral (bone) plus, as the user wrote; max HP+ adds the green plus modifier in the corner.
5. **Modifiers** are full-canvas PNGs with the mark in its corner (baked, JSON records it): plus, regen, minus, decay bottom-right; up, down top-right, so "max HP+ but lowered now" (plus + down) composes. Compose rule (Python and Godot): each mod's pixels over the base, its 4-neighbours cleared to a 1 px gap; clear = (0,0,0,0). Last mod in a corner wins.
6. **Regen/decay:** a circling arrow (head at upper left) around a plus/minus at 32; at 16 a ring around it (no head: no room); at 8 a 4x4 ring alone (the plus didn't fit inside). Note: the 8 px ring reads "cycle", not "plus".
7. **Aliases:** hp, max_hp -> health; movement -> speed; str/dex/con/int/wis/cha. Mana has no rules stat yet; the glyph is there.
8. **Live use:** the unit card's stat hexagon draws each spoke's 8 px icon instead of STR/DEX/... (UI font is 6 px; the icon is clearer and less text). Not made out: icon at 45% alpha + "?". No tooltip added (the user removed the hexagon's hover box 12-12). The triad's SPEC/CAST/MART stay words. Character sheet shows no stats, left alone.
9. **Contrast:** frost (cross stars, white-blue) is faint on the light ground; it's the user's colour, kept. A top-right mod covers the owl's right eye at 16/8.
10. Sheet: `docs/sprite-ref/stat-icons.png`, PIL default font for labels; examples max HP+, HP regen, STR down, mana+, speed down (minus), plus HP decay ??, WIS up ??.

## As built
- `Util/stat_art.py` (art, ramps, JSON, sheet), `Util/icon.py` (`stats`, `stat <id> --mod m --size n [--out]`, `check` covers stats), `Icons/Stats/` (14 glyphs + 6 mods x 3 sizes, .import, `stat-icons.json`), `Scripts/StatIcons.gd` (`icon(stat, mods, size)`, cached; `compose()`, `glyph()`), `Scripts/StatHexagon.gd` (`_label` draws the icon), `Tests/stat_icons_test.gd` (5 compositions Godot == Python, cache, unknown), `docs/sprite-ref/stat-icons.png`.
- Mutations: Godot gap-clearing removed -> test fails (5 checks); alpha 128 pixel and a missing mod file -> `icon.py check` fails.
- Suite 15404 checks, 0 failed; skill.py/icon.py check ok; launch log clean. Capture: S/shot_w66/crop.png.
