# w94-wire

Meets R68-R71 (shapes as built). Start: 16406 checks, 0 failed.

## Requirements
- R-wire1 `ContentCheck.shipped(kinds, player := false)` adds `Content.all(kind)` user:// files after each kind's shipped ones.
- R-wire2 `check_names` takes player names from `Content.all(&"skill")` (self excluded); `others` non-empty overrides.
- R-wire3 skill.py `check_declared` accepts `metadata/*` (item.py already did).
- R-wire4 `ContentCheck.known()` greps `&"word"` live over Scripts/ and Behaviours/ (+ FLAVOUR, tags 2+ skills share, role names); JSON only when no script text (export).
- R-wire5 `skill.py check` prints a `lint:` line when known_tags.json is stale; never a problem. `known-tags` still writes it.
- R-wire6 `ForgeLog.ref` = {res, gid}; `resolve` null when the file holds another gid; `Drafts.key_of` = gid once the thing has one, else fallback.
- R-wire7 builders_test frees its Pickers; run.gd wipes Content.ROOT with Drafts.wipe.

## Calls
- [T1] key_of uses the gid only when the object already has one (`has_meta`): never mints a random key for an unsaved thing, which would orphan its autosave next session. ref always mints (a ref is for kept things).
- [T1] resolve tolerates a file with no stored gid (an old file), refuses only a different one.
- [T1] Parity test runs python via OS.execute; skips (ok) when python3 is absent.
- [T1] Wipe uses `Drafts._remove` (existing helper) rather than a new Content method (Content.gd not mine).
- [T1] metadata check is a startswith("metadata/") as item.py.

## Mutations
- skill.py reverted: `Skills/kick.tres` with `metadata/gid` -> "sets metadata/gid" problem; fixed -> ok.
- Live grep: `counts > 2` -> known_tags_live_equal_python fails.
- JSON `{}` -> lint line, `check: ok`.

## Tests
content_check_test +known_tags_live_equal_python; forge_kit_test +gid_seams; content_test +validators_read_the_player_s_content; builders_test frees Pickers.
