# wt5-powerlook: powered tiles read at a glance

The user, 2026-12-27: "continue work on tileforge"; earlier "use tile creator to spin up a few powered tiles: heal, empower, protect, energize, / negative: debuff, daze, damage"; standing goal "effect tiles ... that read without words".

## Hard requirements and facts (one line each)
- Sigil = a `prop` TilePart (Assets/tiles/parts/sigil_*.tres), pattern in tiles.d `props`, drawn by the tag dresser (TileCompose.dress / tileforge.dress), so no new draw path and no per-frame cost (props are baked marks, cached by look key).
- Helpful vs harmful from `Effect.helps()` (the HUD, Gist, UnitCard, Battle already use it), never a per-tile list.
- Table keyed by effect tag or stat plus sign, then sign alone: works before and after wt5-powerwords' named effects land (their stats key it).
- Shapes differ by side (colour-blind safe), enforced by tile_qa SIGIL; side also differs by position (helpful bottom-right, harmful bottom-left) and ramp (sigil.boon cream, sigil.bane red).
- A concealed tile is dressed from its looks_like terrain (GroundLayer.look_of / look_for swap first): no tell.
- tileforge `full()` (the dress sheet `_dress.png`) draws no props; props are drawn by `icon()` and `compose()`.
- Stayed out of TileWords.gd and Effects/.

## Files
- `Assets/tiles/tiles.d/25-sigils.json`: `sigils` (key -> word), `sigil_quiet`, `sigil_helpful`/`sigil_harmful`, `dress` (word -> part), `props` (7 patterns).
- `Assets/tiles/parts/sigil_{plus,shield,spark,chevron,spike,zed,down}.tres` (tile.py part); `Assets/tiles/ramps.json` sigil.boon, sigil.bane.
- `Scripts/Tiles/TileCompose.gd`: `power_words(t)`, `dress_terrain(t, tags)`; `GroundLayer.gd` look_of, look_for, prewarm use it; `Scripts/Builders/TileField.gd` preview too.
- `Util/tile_qa.py`: SIGIL code, `check_sigils` (words, sides, shapes; per sigil over grass, stone, astral_void: pattern SPECK, BUSY, CONTRAST vs the ground under it), 4 selftest cases (22 of 22).
- `Util/tile.py part --set offset=Vector2i(9, 9)`: a constructor is written as is (was quoted as a StringName).
- `Tests/tilecompose_test.gd` test_power_sigils_by_effect_sign (one table test).

## Calls
- [T1] Word map: regen/heal/hp+ heal; mitigate/defense+ protect; ap/dex_ap/power_siphon+ energize; other + empower; regen/poison/bleed/cinders- damage; ap/dex_ap/sleep/information/scrambled/entrance- daze; other - debuff. Venom -> damage, Dazed (ap -0.1) -> daze, Brainfog -> daze, Shrine -> heal, Energizing shrine and Generator -> energize, Stew -> heal + damage.
- [T1] Quiet stats: concealment, cover (shrubbery's own look says it; a sigil on every bush is noise).
- [T1] At most one helpful and one harmful sigil a tile (the first of each): mixed tiles (Stew) show both, nothing more.
- [T1] Trap dice (illusory spikes) not sigiled: the brief scopes to effects, and its spikes prop already reads.
- [T2][taste] Shapes: heal chunky plus (2 px arms, so it isn't read as the void's 1 px star motes), protect shield, energize bolt, empower chevron; damage X, daze Z (a swirl doesn't read at 7 px), debuff down arrow. 7-8 px with a tone-0 outline.
- [T2][taste] Placement: bottom corners (a unit's sprite covers the cell's top), offset +-9 so the sigil stays on a lone cell's blob.
- [T0] sigil.boon tones dimmed to #d8dca4 top so the void stays under BUSY_STD (std 40 -> under 38).
- [T1] No pulse: props are baked once per look; a glow-kind pulse would add specks and frames. Nothing per-frame added.
- [T1] Words are also plain dresser tags: a terrain tagged `heal` shows the plus (composable; no terrain uses these words as tags today).
- [T1] Sigil names "Mend sigil ??", "Ward sigil ??", "Spark sigil ??", "Rise sigil ??", "Harm sigil ??", "Daze sigil ??", "Sap sigil ??" (AI-made).
- [T1] `_dress.png` parity covers the new rows but not the sigil px (full() draws no props); sigil props are drawn by the shared props code that ref sheets already hold at parity.

## Tests
- test_power_sigils_by_effect_sign: 9 rows (helpful, harmful, both, none, quiet) + shrine look carries sigil_plus + a concealed trap with a regen -0.1 shows none.
- Mutations: helps() sign flipped -> fails (6 rows); quiet list ignored -> fails (Foliage empower). Reverted.

## Shots
- Crops: S/powerlook/crops_3x.png (sheet), crop_<terrain>_on_<ground>_1x.png (shrine, energizing_shrine, stew, brainfog on grass, stone, astral_void); sigils_4x.png every sigil on 7 grounds.

## Card 2 (queue follow-ups)
- wt-bramble-1x (?941): bramble ground on a new ramp `plant.briar` (dark olive-brown, mean luma 55 vs grass 92), thorns density 6 -> 8. tile_qa warnings 141 -> 131 (one new pair, bramble+shelf 12.2; baseline left as is). [T2][taste] ramp tones. Sheets: S/powerlook/bramble_before.png, bramble_after.png.
- ws-grey-gray-chips (?929): TileOps.words_for(tint) gives one chip a ramp, its first word (Grey; yellow/sandy fold into tan the same way); every word still said. [T1] fold in the chip list, not the words table (TileWords/10-words stay: a player may type either).
- Sigil parts are not offered as Parts chips (TileOps.words_for(part)): a picked sigil could lie about the tile. [T1]
- ws-chip-helper (?937): `Form.chips(into, title, entries)` ({label, on, pick, ok?, icon?}); TerrainBuilder and LookBuilder (so StarterBuilder) call it. [T1] every chip sits in a cell (LookBuilder's shape) so a lock can sit beside it.
- wt-map-preview (?946): ScenarioBuilder.draw_preview makes a view-only RowsView (`Map`: composer, plan wash via _shade, anchors from painter.marks, cell 2-8 px) each redraw; `map_image` kept for the Scenario tab's marks picture. [T1] remade each redraw: Builder._redraw frees the preview box's children; tiles come from the shared atlas.
- wt-map-holes (?941): not done (a hole is a pit: what it should show is a look call; left for a later card).

## Tests changed
- Tests/tilecompose_test.gd: + test_power_sigils_by_effect_sign.
- Tests/tileops_test.gd: the ramp-chip check also wants no Gray chip and no sigil part chip (mutations: dedupe off -> fails; sigil filter off -> fails).
- Tests/builders_test.gd: test_scenario_builder_previews_its_ground also wants the composed `Map` view (the pixel-image line kept, renamed: the Scenario tab's marks).
- Util/tile_qa.py selftest: 18 -> 22 cases (SIGIL x2, sigil SPECK, sigil CONTRAST).

## UI
- ui_check states=turn,worldforge,worldforge_map,soulforge_look (quick sizes): before 5 errors / 481 warnings (S/powerlook/ui-before), after 5 errors / 475 (S/powerlook/ui-after; map preview fix rechecked in S/powerlook/ui-after-map: 2 errors / 150). Errors are the Mac `window` size errors, same both sides. LOOKED at worldforge_map wide: the right preview is the blended ground with anchors and the shrine's plus.
- dress_test.test_flooded_load_budget (75 ms) fails on this machine at base 3fa28bbd too (78-109 ms; S/wt5-powerlook-base): load, not this branch.
