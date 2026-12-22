# w77-deslop: slop pass on every screen but the battle HUD

Goal (the user, 2026-12-21): "if there is a menu that's just a sentence of text describing what something is or how to do something, that's slop." Mandate: if it improves play, it's approved. Rule: cut the sentence; where a cue is needed use one glanceable signal (state, count, disabled), never another sentence.

## Calls (each removal)
Entry (`Scenes/entry.tscn`, `Entry.gd`, `Choice.gd`)
- Choice prompts "Which side will you take?" / "What is your starter's class?" / "Where will you fight?" removed; `Choice` hides its Prompt label when empty (options with icons/names speak for themselves; saves three lines, form fits 1024x768 with air).
- Tooltips on Party ("Who goes into battle..."), Settings ("Settings: camera, ...") and New game ("Delete the save...") removed: repeat the label. New game confirm text "Sure? Press again" -> "Sure?" (the state change is the cue). Level tooltip cut to "Starting level".
- Kept: "Recommends: ..." line and violet rings (numbers/names, a data readout), Continue line (names the save).

Settings (`Scenes/UI/settings.tscn`, `SettingsPanel.gd`, `KeyBinds.gd`)
- All five tab intro sentences removed (Gameplay, Camera, Controls, Display, Stats).
- Tooltips that only restate their label removed: Next unit, Fast enemy, Keep slot, Auto-equip, pan/zoom sensitivity (label + rows), edge-pan, drag-pan, High contrast, Suspicious marks, Skills bar bottom, Suggestion glow, Allied glow, Reset tab, Pad row label.
- Kept, shortened: End the turn ("Any key or click cancels the countdown"), Allies resolve together, Hard, deadzone ("Percent: raise it if the view drifts"), cursor speed ("Tiles a second"), Close (Esc) shows the key.
- Kept: the "Press a key for X (Esc: keep Y)" line (a transient rebind state, not a standing description).

Gamut's Tower (`GamutsTower.gd`)
- Bottom hint line ("Arrows or WASD to walk...") removed, with its pad-switching hook.
- The centre note line removed: "A sealed portal...", "Out of the tower", "The stairs wind on up...", "Floor N: ..." (the portal already reads "Sealed", the stairs "Shut"/"Out", the top-left label names the floor).
- Portal menu: the blurb paragraph removed (flavour of what a place is; Dungeon.blurb data kept); "Monsters (up to your party x 0.5 at once)" -> "Monsters x0.5"; "Rewards for winning" -> "Rewards"; "Nothing at this floor" -> "None". Goal (the win rule), knowledge lists, Enter/Step back kept.

Party screen (`PartyPanel.gd`)
- "Going solo: no one to bring yet" -> always the count "1 of 1".
Arena setup (`ArenaScreen.gd`): placeholders "other tags, comma separated" -> "other tags", "combatant tags" -> "tags".

## Not touched
- Help viewer chrome, Spellbook/Skills panels: HUD nodes in `hud.tscn`/`HUD.gd`, owned by w77-one-bar.
- Camp/shop/loot/after-battle: no separate screens exist (ArmyCamp is a data template, Loot a resource; the stash is `CharacterSheet` inside the Party screen: its "Stash"/"Nothing yet" are state labels, kept).
- Librarium goal text, key-rebind prompt: functional.

## Tests changed
`Tests/tower_test.gd`: dropped the asserts on the sealed-portal note text, the pad hint, and the "way is shut" note (kept the state checks: no menu, level stays 2).
No new tests (no rule changed).

## Shots
`S/w77-deslop-shots/{before,after}-<screen>-<WxH>.png`, 1920x1080 and 1024x768 (the 1024 run needs `window_width_override` edited in a temp project.godot, restored each run: `--resolution` alone is ignored).

## Found on the way
- `focus_walk_test.test_screens` failed after the entry form got shorter: the Party screen sits over the entry form, and a solo roster's Done climbed (pad focus, geometry) to the form's Play behind it instead of Outfit. Fix: the form hides while the Party screen is up (as it already does for Settings), shown again when the panel leaves the tree (`Entry.open_party`). A real pad bug, not only the test.
- Party screen backdrop is now plain dark (the form no longer shows dimmed behind it).
