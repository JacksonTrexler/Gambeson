# w94-validators: one content rule set the game runs (forges.md 4.3, L10, L8)

## Hard requirements and facts (one line each)
- R31: forge output passes the Util checks; GDScript rules match Python (parity table). R9/R10: same rules in editor and in-game (no Python in-game).
- R19: problems are marks, a word or two, never a sentence. R29: player behaviours must be res://Behaviours scripts.
- L10: known tags ship as `Assets/content/known_tags.json` (`skill.py known-tags`); `skill.py check` fails it stale; `mechanic.py tag`/`carry`, `skill.py new`/`tag` rewrite it.
- L8: `Behaviour.hooks()` = its script's methods minus the base's (an override is listed once per script in the chain, so count > base count).
- `-s` scripts declare `var _first: Test` first; a headless script error waits on stdin: run with `< /dev/null`.
- No `&"..."` literals in ContentCheck.gd: skill.py's known tags are every `&"word"` in Scripts/.
- Starting suite: 16277 checks (1613 tests); 1 failure then was my own probe script (no uid), removed.

## Files
Scripts/Forge/ContentCheck.gd, Util/forge_check.gd, Util/parity.sh, Assets/content/known_tags.json, Util/skill.py, Util/mechanic.py (tag hook), Scripts/Behaviour.gd (hooks()), Tests/content_check_test.gd.

## Calls
- [T1] `const DOES` in ContentCheck.gd is the one list of "does something" hooks; skill.py's HOOKS reads it (was a second copy).
- [T1] Python `check_names` now flags every skill sharing a shown name, not only the first by id: the game flags the one it checks, and parity compares flagged files.
- [T1] known_tags.json has two lists: `skills` (skill.py known_tags(): scripts, class names, tags 2+ skills share, flavour) and `scripts` (item.py known(): script words only).
- [T1] "an active has a cost" (SkillBuilder's rule) applies to player (user://) skills only: 27 shipped free actives (Attack, Hold, Retreat...) are design.
- [T1] Added a `behaviour` kind (a Script) for skill.py check_behaviours' file side (describe, does something); "no skill uses it" stays file-level in Python.
- [T1] Rules left to Python (file-level): refs, uids, stubs, unused behaviours/icons, Skill.gd field ceiling, declared fields, traits/equipment wiring, cost profiles, loot tables, Bio/unit.py sync.
- [T1] Unit rules read the scene root's own properties (SceneState), as unit.py reads the scene's text; a unit scene that won't load is found by unit.py's text test.
- [T1] A terrain whose art is gone makes every resource naming it fail to load (Fogbank): forge_check reports those as "won't load", which Python misses; the parity row uses Foliage (named only by a map) to stay exact.
- [T1] Player content: `problems(..., others)` takes player skills' shown names until w93-content's `Content.all()` lands; `shipped()` is where Content joins.
- [T1] Words (marks): no name, name taken, rank numeral, name too long, unknown tag, bad tag id, no colour, foreign behaviour, needs taps/reaction/execute, bad difficulty, enchanted and honed, no cost, knob misfit, density unfit/fits, bad gist, no icon, unreachable, says nothing, does nothing, no faction/look, no behaviour, unknown behaviour/spec, no appearance, bad clout, too many skills, bad slot/rarity, not a book, unknown temper, no such god/tree, not consumable, emblem half, bad emblem/scope, not a skill, optional unlent/equipment/trait, no equipment, look missing, bad stat, won't load.

## R ids met
R31 (parity table), R9/R10 (one GDScript rule set, editor and game; JSON tag list for exports), R19 (two-three word marks), R29 (behaviours must be res://Behaviours scripts), R11/R12 groundwork (player skills validated by the same rules).

## Done
- ContentCheck.gd (skill, behaviour, unit, item, terrain, effect, property), forge_check.gd (0 problems on main, ~3 s), known_tags.json + `skill.py known-tags` + stale check, regen in `mechanic.py tag`/`carry` and `skill.py new`/`tag`, `Behaviour.hooks()`.
- Tests/content_check_test.gd: shipped 0 problems (>500 files), L8 hooks, a mutation per rule (58 checks).
- Spot-checks (rule broken, test failed, reverted): hooks `>`->`>=`; colour rule off; rank-numeral rule off; optional-unlent rule off.
- Parity (`Util/parity.sh S/parity-w94`): `parity: 40 of 40 rows agree` (skill 16, mechanic 5, unit 7, item 11, tile 1); clean copy flags nothing on either side.
- Suite: 16277 -> 16335 checks, 0 failed (1621 tests). Util checks all ok. Launch log clean.

## Next
- When w93-content lands: merge origin/main, feed `Content.all(kind)` into `shipped()`/forge_check and player names into `others`.
- Exported builds: confirm `Assets/content/known_tags.json` is exported (JSON is a resource type; check export filters when an export preset exists).
- Later (4.3): Python checks call forge_check for the semantic rules and drop their regex copies.
