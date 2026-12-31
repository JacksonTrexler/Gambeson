# wt25-exportloot (w94-export-tags ?880, w97-item-loot ?893)

## 1 Export filter
Read, not exported (templates not run): `export_filter=all_resources` ships resources only; other files need `include_filter` (Godot's `*` crosses `/`).
Runtime non-resource reads found by grep of `res://*.json`: Assets/content/known_tags.json (ContentCheck), Assets/rigs/*.json incl. folk.d, tables, Assets/uv/**.json (figures, presets), Assets/tiles/*.json (+tiles.d), Tuning/meta.json (Stats), Assets/Sounds/manifest.json (SoundLibrary; untracked), Assets/parts + parts-sample (already).
Both presets (macOS, Windows) now: `docs/help/*, Assets/parts/*.json, Assets/parts-sample/*.json, Assets/content/*.json, Assets/rigs/*.json, Assets/tiles/*.json, Assets/uv/*.json, Assets/Sounds/*.json, Tuning/*.json`. No new presets.

## 2 Item loot
- `item.py loot <id> --table T[:w] [--dry-run]`: existing item into Loot/T.tres, text-anchored (reuses add_to_loot, now idempotent), runs check.
- `ForgeEditor.loot(id, table)`; ItemBuilder `drops: Loot` ("Drops from" picker, source runs only, on the lead builder), `_drop(id)` after Add to game writes the item.

## Calls
- [T1] Weight fixed at 1 from the editor (no weight field): a knob later.
- [T1] Label "Drops from" is plain description, no ?? (not a made-up name).
- [T0] The Sounds manifest glob is included though untracked.

## Tests
`forge_editor_test.test_an_item_drops_through_item_py_loot` (Add to game calls item loot; the tool adds exactly 3 lines). Mutation: removed `_drop` call, it failed.
