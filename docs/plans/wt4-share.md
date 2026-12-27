# wt4-share: world bundles (export / import)

Card: `docs/plans/tileparts.md` wave 4, **wt4-share**. Meets R26-R29, R68, R72, R74, R78; D5 file only, D2 PNGs with the Worldkey only.

## Hard requirements and facts (one line each)
- R29/R68: player files live in `Content.ROOT/<kind>/`; `Content._scan` refuses embedded scripts, scripts outside SAFE, mismatched uids.
- R78: a player .tres never names a PNG; tile art is inline (`Terrain.look` an ImageTexture sub-resource); the icon at `ROOT/icons/tiles/<id>.png` is a render of it.
- R72/R74: a key is a slot-`key` item tagged with the forge; `Expanded.open(&"worldforge")` = debug build or the Worldkey held (`Items/worldkey.tres`).
- Graph: Journey.steps -> Scenario / ArenaSetup; Scenario.arena (inline or ext) -> ArenaSetup.ground Locale.key -> Terrain; set pieces join by tag (ArenaSetup.modifiers, Journey.carry); Terrain.effects -> Effect.
- Player maps: `user://arenas/` (ArenaSetup.save_preset, ScenarioBuilder) or `ROOT/arenas`; both are `Content.is_player`.
- Imported bundle = untrusted: never load() anything from it before it passes the scan and is written; parse as text.
- Hands off: WorldOps, SetPieceBuilder, ScenarioBuilder, RowsView, Locale, Home, Journey, Save, JourneyOps, folk/Soulforge, art files.

## Plan
- `Scripts/Tiles/Bundle.gd`: `export_bundle(kind, id, to_dir)`, `import_bundle(path)`, `cli(args)`; JSON file `<id>.gworld`.
- `Content.gd`: `import_files(texts)` (the one write path, scans each text with the others pending) and a stricter `_scan` (no inline `Object(`/`Resource(` constructors, no `..`).
- ForgeShell (worldforge only): a Share menu: Export (the tab's published thing), Import... (a file dialog).
- `Util/god bundle ...` -> `Util/recipe.gd` block -> `Bundle.cli`.
- Test `Tests/bundle_test.gd`: round trip; refusals.

## Calls
- [T1] Bundle = one JSON file (`.gworld`): `{bundle, version, root, files: [{kind, id, gid, keyed, text}], art: [{kind, id, png}]}`. One file shares more easily than a folder.
- [T1] Kinds that travel: terrain, effect, setpiece, arena (map), scenario, journey. A dependency on a player unit, skill, item, doll or cue refuses the export with the reason (units are Soulforge's; .tscn stays out of untrusted import).
- [T1] Game (res://) dependencies stay references; only player files are copied. The root may be the game's own.
- [T1] Set pieces are closed over by tag: a player set piece whose tags meet an included map's modifiers (or a journey's carry) goes in.
- [T1] References between bundle files are `bundle://<kind>/<id>`; import rewrites them to the target paths. Header uids are dropped (the gid is the identity).
- [T1] Import target: the file with the same gid is replaced (same thing, updated); else the id if free, else `<id>_2`, `_3`...
- [T1] Worldkey (D2): art entries (player icon PNGs) are exported and imported only while `Expanded.open(&"worldforge")`; without it a bundle with art is refused, and export leaves art out (a tile's icon is redrawn from its inline look on import). A PNG named by path inside a .tres is refused always (R78). Imported PNGs are decoded, capped at 256 px and re-encoded before writing.
- [T1] Keyed marks travel in the file's metadata unchanged; no restriction on Keyed import yet (D5 file only; R27 "if implemented later").
- [T1] Scripts a bundle file may name: a global class extending Resource under SAFE (Terrain.gd, Locale.gd...), never another script, even under res://Scripts.
- [T2][taste] UI: one "Share" menu on the Worldforge top bar with Export and Import... entries; exports land in `user://bundles/`, the status line says where.
- [T0] Caps: 8 MB a bundle, 256 files, 256 px art.

## As built
- `Scripts/Tiles/Bundle.gd`: `gather/export_bundle` (closure over player ext refs + tag-joined set pieces; gids made if missing), `check/import_bundle`
  (JSON parse, entry shape, id `^[a-z0-9_]{1,64}$`, gid 32 hex matching the text, class per kind, sections gd_resource/ext/sub/resource only,
  sub types Resource/Image/ImageTexture, ext paths: bundle links in the bundle, res:// existing, scripts only Resource classes under SAFE,
  no `..`, no picture by path, uids agreeing; quoted `://` strings must be existing non-script res://), `root_of(builder)`, `cli`.
- `Content.import_files(texts)`: the one write path, `_scan` with the others pending, all or nothing; `_scan` now also refuses inline
  `Object(Type...` / `Resource("...` values and `..` ext paths (every player file gains this).
- ForgeShell: Share menu (Export, Import...) on the worldforge top bar; FileDialog for Import; status line says the outcome.
- `god bundle export|import` (Util/god, god.ps1, recipe.gd block -> Bundle.cli). Merged origin/main 5fa2ee87 (WorldOps, `map|piece`): maps in
  `user://arenas` and `ROOT/arenas`, pieces in `ROOT/setpieces`, scenarios in `ROOT/scenarios` all travel.
- Test `Tests/bundle_test.gd` (2 tests, 27 checks): round trip (4 files, gids, texts equal minus uids, loads, icon back, re-import replaces);
  refusals each with its reason and nothing written; Worldkey held lets the picture bundle in.
- Mutation spot-checks (each failed the test, reverted): M1 sub-type allowlist, M2 script allowlist, M3 `..` ext path, M4 id regex,
  M5 picture by path, M6 Worldkey gate, M7 Content inline-object scan, M8 same-gid replace, M9 relink.
- ui_check worldforge, worldforge_piece, worldforge_map at all sizes, before (menu off) / after: 0 errors new (3 window errors both); Share adds
  the same tap/text-small warnings as its neighbours (+9). Portrait looked at: Share fits after Add to game.
- Suite start 18823 checks, 0 failed (1849 tests); final (after merging 5fa2ee87) 18870 checks, 0 failed (1854 tests).

## Next / undone
- Keyed restriction on sharing (R27) not enforced: marks travel only.
- Folder form of a bundle not built (file only). Help page (docs/help/worldforge.md) not updated (docs limited to this plan).
- `known_tags.json` stale after the origin/main merge (not from this card): host's `skill.py known-tags`.
