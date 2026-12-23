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
