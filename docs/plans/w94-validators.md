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
- [T1] Unit rules read the scene root's own properties (SceneState), as unit.py reads the scene's text.

## Done / next
