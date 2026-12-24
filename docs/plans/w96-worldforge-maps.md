# w96-worldforge-maps: Worldforge's Map tab, and lift L11 (2026-12-23)

Card `w96-worldforge-maps` of `docs/plans/forges.md` (2 L11; 6 Worldforge row; 7). Branch `w96-worldforge-maps`.

## Requirements and facts (dense)
- R5 Worldforge holds map, set piece and tile editors (User: "worldforge (map editor, setpiece editor, tile editor)"). This card: the Map tab. R11 maps are built from composable, configurable parts (User: "composable atomic and confugurable (damage type, targeting patterns, tile, size / intensity) parts used to create skills, maps, units"): a ground from the terrain palette, a height, an anchor, a flood level, each its own brush.
- R13 a tab names itself with `const TAB_NAME` (R75): "Map". R16 pad: RowsView d-pad + A, palettes are Buttons. R18 no instruction text (how-to in `docs/help/worldforge.md`). R19 marks via `check()`. R21/R22/R24 an event is a short title plus values: a stroke is `"Moat": "Stone"` (title = the map's name, "Map" unnamed; value = the brush); an anchor is `"Anchor": "Nemes"`. R23 one history (ForgeLog); no second stack. R30 a typed name has no ` ??`. R9/R29 Add to game = `Arenas/<id>.tres` (source run) else `user://arenas` (unchanged: Builder.write).
- L11 acceptance: arena digest unchanged with no ground. Unset `ground` = today (no code path differs).
- Facts: `Arena.plan()` draws `noise.seed = rng.randi()` first, always, so painted heights leave the rest of the map exactly the seed's. `Locale.lay()` is how SetPieces lay rows (ground reuses it, now `within` a rect). `ForgeLog.encode` had no `Rect2i` (a Locale's `area` turned into a string in a saved/replayed log): added. A `Try it` elsewhere in a test run can leave `Arena.chosen` set: a test that builds an Arena nulls it first. Dev `ui_check` states that fall off the `match` return false (`worldforge`, `worldforge_piece` do, "1 error" at each, pre-existing: not mine).
- Start (36967ba1): 16654 checks, 0 failed (1663 tests). Soak `combat_test` digest 1155142943. Plan digests: duel 3ffc8250.., flooded_ruins 70d0e6db.., three_way b6cf8a60.., uv_legion f356c217.., pieces ab179435.. (12).

## Built
- `ArenaSetup.ground: Locale` (rows + key as a set piece's, `heights` rows new on Locale; one char per tile `0-9a-z`, space = the generator's own). `Locale.height_at(cell)` (from `area.position`), `Locale.put(lines, x, y, ch)` (grows rows), `Locale.lay(battle, within)`.
- `Arena.plan()`: a painted height replaces the noise's at that tile (clamped to `max_height`; taken after the dry-anchor rule, so a painted tile is the author's). `Arena.generate()` lays `setup.ground` over the grass, clipped to the map, before the modifiers' pieces and the flood. `ArenaSetup.copy()` copies the ground.
- `ArenaSide.anchor: Vector2i` (off the map's edge, default (-1,-1) = the ring); `Arena.anchors_for()` reads it (clamped to the map).
- Map tab = `ScenarioBuilder` (class kept: `Scenes/Builders/scenario_builder.tscn` and `god build scenario` still run it standalone). Paint card: tools Ground / Height / Anchor, Fill; palettes: terrain swatches (SetPieceBuilder.swatch, shared), height chips `x`,0..max_height, a chip a side + Ring. Painter = `RowsView` grown (`span`, `cell_min/max`, `shade`, `marks`, `labels`): the plan's wash (dark low, blue water), a side's 3x3 anchor, painted heights as digits on the Height tool. The old "Ground" toggles (modifier tags) are now "Pieces". Preview: the whole map, painted ground tinted in. Try it plays the copy.
- `./gscenario` -> `Scenes/Forges/worldforge_map.tscn` (inherits Worldforge, `first_tab = 2`; `ForgeShell.first_tab` export new).
- `Util/ui_check.gd`: state `worldforge_map`.

## Calls
- [T1] `ArenaSide.anchor` added (card names `ground` only): the card asks to paint side anchors, which need a home on the data; an unset field changes nothing (digest). Not a Skill.gd field.
- [T1] A painted height is exact: the dry-anchor rule (a side's ground held at the flood level) applies to noise only. A side may be put in water by hand.
- [T1] Painted ground is laid after grass and before modifier pieces: pieces still lay over it (and `keep_clear` keeps the anchors' ground free of pieces as before).
- [T1] Painting never crops: rows grow to the cell painted; the painter spans `size`; ground past the map's edge is clipped when laid. Resizing the map is the form's event, the ground is left as painted.
- [T1] Painting down to nothing sets `ground` back to null (no key, no digit left), so an unpainted map is byte-identical to today's file.
- [T1] Flood is the form's level (an event "Flood level"), shown as water on the painter; no flood brush.
- [T1] Anchor events record the whole `sides` array (path `sides`, title "Anchor"): a stroke on the ground is path `ground`.
- [T1] `ForgeShell.first_tab` + an inherited scene, rather than a command-line argument: the shell is the one place a tab is chosen.
- [T1] RowsView grown rather than a second painter (cap 14 px a tile, 4 px least; no grid lines under 10 px). `SetPieceBuilder.grounds()` and `swatch()` made static for the Map tab's palette; `_tidy` -> `tidy`.
- [T2][taste] Title "Map builder"; tools named Ground / Height / Anchor / Fill / Ring; height chip `x` ("Noise") gives a tile back to the generator.
- [T2][taste] Event values: the brush alone ("Stone", "Height 3", "Noise", "Clear", the faction, "Ring").
- [T0] CELL_MIN 4, CELL_MAX 14 (map painter); shade alpha 0.5 low to 0 high; anchor mark 3x3 at alpha 0.35, centre 0.9.
- No ` ??` names: tabs, tools and chips are the user's or plain words.

## Tests
`Tests/worldforge_test.gd`: two tests added (+2 tests), one line each updated to the Map tab (`s.page(2)` text, tab titles "Tile", "Set piece", "Map"). `test_a_painted_map_plays_with_its_ground` (event titles/values, a battle of the saved copy has the ground where painted, painted heights, the rest the seed's, an anchor, ground past the map clipped, file round trip, log replay, rewind and forward, Fill) and `test_heights_are_read_from_the_ground` (corner offset, space = noise, clamp, flood over them, empty ground = no change). Suite 16654 -> 16671 checks, 1663 -> 1665 tests, 0 failed. `Tests/builders_test.gd` scenario test unchanged and green (standalone scene still runs the builder).
Mutations (each failed the named test, reverted): plan ignores painted heights (2 tests); generate skips the ground (1); anchors ignore the given cell (1); `height_at` ignores the corner (2); stroke title not the map's (1); `Rect2i` not encoded in ForgeLog (1, the replay); ground not clipped to the map (1, after adding the clip check: it passed unnoticed first).

## Acceptance
- Digest (`S/w96-digest.gd`, as w95's: `Arena.plan()` md5 per `Arenas/` preset, piece table, known tags), before and after identical: duel 3ffc8250..., flooded_ruins 70d0e6db..., three_way b6cf8a60..., uv_legion f356c217..., pieces ab179435... (12).
- `soak combat_test`: `30 battles: Lancin 24, Nemes 6 | turns 13-26 | digest 1155142943` before and after.
- `tile.py check` ok, `skill.py check` ok (`known_tags.json` regenerated: +anchor, +height), `sfx.py check` ok; launch log only "11 resources still in use at exit".
- `help.py check` fails on `docs/help/generated/terms.md` stale from w96-keys' tags, on main already: not regenerated here (a host `help.py gen` fixes it); worldforge.md itself passes.

## Shots
Before (the Scenario tab's builder, standalone state `scenario_builder`), `.ui-check/before`, 8 sizes: `UI-CHECK 1 errors, 124 warnings, 0 notes in 8 captures`. After (state `worldforge_map`), `.ui-check/after`: `1 errors, 205 warnings, 0 notes in 8 captures`. The error is the OS giving 1170x2104 at portrait (same as before). Warnings are tap-small and text-small at the touch sizes (the same classes as before; the Paint card's chips are 22 px a tap, as the Set piece tab's, so there are more of them). Looked at wide and portrait: tabs Tile / Set piece / Map, Map and Paint cards, tool row, side chips, the painter with two stone strokes, a raised block, an anchor moved, the preview beside it. First capture showed the ground palette cut by the fold and a 24 px tile (576 px tall): cell cap 14.

## Undone / next
- Painting is tile at a time; no drag of an anchor, no brush sizes, no line or rect tools (Fill only).
- No flood brush (the level is a field). No check for a side standing in water (a painted height may put it there).
- Resizing the map doesn't crop or pad the ground; a re-saved map keeps rows past its edge.
- `worldforge`, `worldforge_piece` ui states report "couldn't reach" (no `return true`): w95's, left.
- `Tests/leaks.txt` is rewritten by test runs; not committed.
