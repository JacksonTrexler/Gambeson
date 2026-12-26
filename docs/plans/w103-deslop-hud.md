# w103-deslop-hud (card w100, ?904): slop pass on the HUD's tooltips (forges excluded)

Rule: `quality-bars.md` UI bar; the user 2026-12-21: "a menu that's just a sentence of text describing what something is or how to do something, that's slop". Precedent `claude-deslop-menus.md`.

## Calls (all [T1] reading, same rule as the precedent)
1. Party header (`PARTY n/m`): long how-to tooltip + "(?)" cut. Now a numbers readout "Orders 2 tiles · party 4 tiles · Skills slots 1-3" (`_party_reach`). How-to moved to `help/play.md` Your side (invite, size, slots).
2. Party row: "Party member: hears orders from N" -> "Party · hears from N".
3. Prep button tooltip (instructions) cut; `play.md` already says it.
4. Invite/Dismiss: "Let X go..." / "Invite the selected ally..." restated the label -> key hint only ("Invite  (P)"); the greyed-Invite why line kept (the user 2026-12-22 asked for it).
5. End turn: "Allies you haven't given an order act on their own..." -> key hint only (`_end_tip` removed; play.md covers it).
6. Auto button: description cut; keeps state + key ("Party on auto  (hold X)" / "Auto  (hold X: the party)"); sentence moved to `play.md`. Scene's static tooltip removed.
7. Clock label tooltip (formula) cut; `clock.md` already says it.
8. Skills window: "Spec Automatically" tooltip cut -> `skills.md`. Help "Back" tooltip ("Back to the page before") cut.
9. Dock tips: "Character sheet: ...bio" -> "Character", "Party: who is with you..." -> "Party", "Skills: spend skill points (S)" -> "Skills (S)", "Help: how the game is played" -> "Help", "Turn order and End turn" -> "Turn order", "Help and Settings" -> "Help, Settings".
10. Suppressed trait tip prefix sentence -> "Suppressed".
Kept: Close (key) tips (icon-only), turn chip (initiative), roster HP, face name, Spellbook/Log hints, `_why_locked` slot line (a state readout with numbers/slots), skills-bar tooltip, debug LevelUp.
Test: `hud_test.test_party_help` now asserts a numbers readout, no "(?)", Prep silent, End turn only its key.
