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
