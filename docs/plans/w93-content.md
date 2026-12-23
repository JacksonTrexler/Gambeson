# w93-content: player content beside shipped content (forges.md 4.1, lift L2)

## Hard requirements and facts (one line each)
- R9 "function in editor as well as in-game": res:// for the game's (editor writes), `user://content/<kind>/` for the player's (in-game publishes).
- R26 hidden unique id: `Content.gid(res)` -> `metadata/gid` (32 hex, Crypto), set once, kept through ResourceSaver save/load; a unit scene's on its root node.
- R27 Keyed: `Content.mark_keyed(res)` -> `metadata/keyed = true`; `is_keyed()`. Never shown.
- R28 both in metadata, no Skill.gd / Item.gd field.
- R29 player ids save as `user:<id>` (skills) or their `user://content/...` path (items); old saves load unchanged; no Save.VERSION bump.
- R29 safety: a player file is text (.tres/.tscn); any `type="Script|GDScript|CSharpScript|GDExtension"` sub/gd_resource is refused; an ext script must be under res://Scripts/, res://Behaviours/, res://addons/; an ext uid must resolve to its own path; a user:// file it names is scanned too.
- Fact: user:// PNGs have no import: player icons are read with Image.load_from_file (Content.icon()).
- Fact: `Content.ROOT` is a static var; Tests/run.gd points it at `user://content_test_<pid>` (as Save.PATH).
- Fact: Army.scenes() caches; it re-reads when `Content.stamp` changes (refresh()), keeping pool_add()'s scenes.
- Fact: skill.py check (line ~273, owned by w94-validators) also flags unknown `metadata/*` keys on res:// skills; item.py now allows them.

## Files
Scripts/Content.gd (new), Save.gd, Skill.gd (by_id, icon), Item.gd (icon), Army.gd (scenes), ArenaSetup.gd (dirs), Unit.gd (4465 bar filter, 4547 _skill_id), Util/item.py, Tests/content_test.gd, Tests/run.gd (ROOT per run).

## Calls
- [T1] Skills save as `user:<id>`; items, factions, roles by path (`user://content/...`), as the plan's 4.1 says; `Save._is_path` accepts content paths and every Save load goes through `Content.load_path()` (scan first). No VERSION bump.
- [T1] `Content.all()` lists on every call (dirs are small; a published file shows at once, as `ArenaSetup.presets()` always did). Army.scenes() keeps its cache and re-reads on `Content.stamp` (refresh()), so Content never reaches into Army.
- [T1] Scan verdicts cache by path + text md5 (a rewritten file is scanned again). Scan-then-load reads twice (a local race only; players are local).
- [T1] Scan fails closed: non-text ext, empty file, an ext path that is neither res:// nor user://, nesting past 8, an ext uid that resolves elsewhere than its path.
- [T1] `user://arenas` stays a dir of the arena kind (legacy, read) and `save_preset()` still writes there, as ScenarioBuilder does; new in-game arena saves move to `user://content/arenas` when w95 points the builders at Content.
- [T1] Player icons live at `<ROOT>/icons/<kind>/<id>.png`; a game unit's icon is `Units/<PascalCase id>.png` (olent_jelly -> OlentJelly).
- [T1] `res.duplicate()` copies metadata, so a runtime copy (an enchanted item) keeps its template's gid: the same thing. A forge's "save as new" must `remove_meta(&"gid")` (w93-kit-edit / w94-kit-shell).
- [T1] gid on a unit scene: on its root node (set before writing). Fact: `PackedScene.pack()` of an instantiated unit.tscn flattens it (not `instance=`), so Army's unit filter misses it; Soulforge must write `instance=ExtResource(unit.tscn)` text, as unit.py does (content_test does).
- [T1] Skill.ICONS / Item.ICONS consts kept (Item.icon_of reads its own); Save.ITEMS removed (unused).
- [T0] Tests/run.gd points `Content.ROOT` at `user://content_test_<pid>`; content_test removes what it writes.

## Seams for siblings
- w95-skillforge: `Catalogue.DIRS` still lists its own folders; point it at `Content.dirs(kind)`.
- w94-validators: `Util/skill.py` check (~line 273) flags `metadata/*` on a res:// skill; allow it as item.py now does. `Content.all(kind)` for player names.
- w93-kit-edit: switch resource encoding to `Content.gid(res)`.

## As built
- `Scripts/Content.gd`: KINDS table (11 kinds), `dirs`, `user_dir`, `all`, `path_of`, `find`, `load_path`, `id_of`, `save_id`, `is_player`, `icon_path`, `icon`, `refresh`/`stamp`, `safe`, `gid`, `mark_keyed`, `is_keyed`.
- Routed: Skill.by_id, Skill.icon, Item.icon, Save (_equipped_out, _is_path, hero/roster/item loads, id()), Unit.gd bar filter + `_skill_id`, Army.scenes (+ `_added` kept through re-reads), ArenaSetup.presets (DIRS gone).
- `Util/item.py` check: `metadata/*` allowed.
- `Tests/content_test.gd` (5 tests, 14 checks) + `Tests/fixtures/save_v2_fixture.json`.
- Mutations (each failed its test, reverted): by_id res-only; Army res-only; no embed check; id_of always `user:`; gid remade each call.
