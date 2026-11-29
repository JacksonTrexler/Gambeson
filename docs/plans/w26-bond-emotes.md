# w26-bond-emotes
Goal: bond emotes + sheet bond row (w25-bonds F-items).
## Calls
1. `Battle.bond_shifted(a,b,was,now)` emitted by `Bonds.add` only (not set_bond: start/tests/loading stay quiet) when the whole-rung count changes.
2. Emote by new rung (`Bonds.EMOTES`, own table in Bonds, not Perception.EMOTES, which is status-keyed): 1-2 friendly, 3 loving, -1 frustrated, -2/-3 mad; a rung back toward 0 shows nothing. Words are the user's (no ??).
3. HUD floats "Friendly!" etc over each unit seen, only if the leader makes the bond out (`Bonds.seen`); FRIEND/FOE colour.
4. `Bonds.line()` static formats a rung line; unit card and sheet both use it (HUD `_ties(u)`).
5. `CharacterSheet.ties` callable (like ap_of) gives lines; shown as muted "Tie" labels on the unit's own/party sheet (r == null), not on look-overs. Sheet stays free of Battle.
6. No Skill.gd fields, no new names needing ??.
## Tests
`bonds_test.test_shift_and_sheet`: once per rung, emote words, sheet row text. Mutations (failed, reverted): always emit (2 fail); emote ignores direction (1 fail).
## Undone
No screenshot; Game.bonds-only (between-battle) party screen row; emote for dampened (Grievance) bonds.
