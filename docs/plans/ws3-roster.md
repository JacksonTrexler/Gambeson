# ws3-roster: Soulforge roster mode; Home's Tavern door and the Party screen open it (card in docs/plans/soulforge-2.md 3, wave 3)

User, 2026-12-27: "soulforge is high priority". R6 "existing unit creator is rolled into soulforge". R79 the Tavern and Entry's starter creation roll into Soulforge (this card: the Tavern half; ws3-starter: Entry).

## Hard requirements / facts (one line each)
- R6/R62/R79: one unit editor; Home's Tavern door opens Soulforge on the roster (T3 D1 default yes, door keeps the name "Tavern").
- R20-R25: roster edits go through the same verbs/ForgeLog as any Soulforge edit (Look/Unit/Persona tabs unchanged; only the target is a roster unit).
- 2.5: Save writes `Unit.to_dict()` back into `Game.roster[i]` (the Tavern's `figure` key): no save format change.
- Hands off: `Scripts/Tavern.gd` untouched (instanced read-only in the parity test); folk files untouched; Entry/soulforge.tscn are ws3-starter's.
- Fact: a roster unit is `Battle.from_role(faction, role, name, UnitBuilder._fresh())` + `from_dict` (as `Battle._field_party`); never in the tree, so its `to_dict().bar` reads an empty hotbar.
- Fact: the leader is fielded from `Game.hero` (Battle.starter), not roster[0]'s name/role.
- Fact: Tavern-only features: Randomize, Save doll file (dev), dev figures on humanoid/canine rigs, every animation + wince preview.

## Files
`Scripts/Builders/UnitBuilder.gd` (roster mode), `Scripts/Builders/ForgeShell.gd` (`back_to`), `Scripts/Home.gd` (Tavern row's `open` + `open_soulforge`), `Scripts/PartyPanel.gd` (Soulforge ?? button), `Tests/soulforge_test.gd` (2 tests), `Tests/home_test.gd` (Tavern row check updated), `Util/ui_check.gd` (state `soulforge_roster`).

## Calls
- [T1] *Roster mode = `UnitBuilder.member >= 0` on the lead tab; `edit_roster(i)` builds the unit as a battle fields it and starts a fresh history at it (a "Start from" base event, the resumed-draft precedent).* 
- [T1] *Save writes only what changed since the member was opened or last saved (diff of `to_dict()` then and now, merged into the entry); the rest of the entry stays (its bar, which a never-in-tree unit would write empty). A key gone from `to_dict` (a figure taken off) is erased.*
- [T1] *Leader (i = 0): Save also sets `Game.hero` name, role, faction (Battle.starter fields the leader from the hero).*
- [T1] *Open requests are statics taken as the scene opens (`UnitBuilder.roster_next`, `ForgeShell.back_to`; the `ArenaScreen.back_to` precedent); `UnitBuilder.open_roster(tree, i, from)` sets both.*
- [T1] *Start from lists the party first ("Party: Brann"), so any member is reachable from any Soulforge (Crucible's too); picking anything else leaves roster mode.*
- [T1] *Roster mode keeps no draft (`keeps_drafts` false): the forge's own autosave is never overwritten by a member; Back without Save drops edits, as the Tavern's Back does.*
- [T1] *Add to game hidden in roster mode (a member is saved to the roster, not published).*
- [T1] *Home's door opens the leader (0); the Party screen's button opens that member.*
- [T1] *Tavern kept reachable (Randomize, doll files, other rigs are only there): a "Tavern" button under the Unit tab's preview, debug builds only (dev tool). Its Back still goes to Home's Tavern cell (Tavern.gd untouched).* Home keeps `open_tavern()`.
- [T2][taste] Party button "Soulforge ??" beside Outfit in one cell (grid stays 4 columns); Start from label "Party: <name>".

- [T1] *Parity test picks Kin "Human" in the Tavern: Soulforge's `figure folk` writes the unit's Race as `species` (ws1 rule), the Tavern leaves "" (same pixels); figures compared as the JSON save keeps them (the Tavern stores garb numbers as floats, SoulOps as ints; JSON makes both floats).*

## Tests
- `soulforge_test.test_roster_mode_dresses_a_member_who_fights_in_it`: Party row's "Soulforge ??" (travels off) -> went; `open_roster` -> shell Back = entry, statics taken; unit on member, no Add to game; words dress it; nothing reaches the roster unsaved; Save writes figure, keeps bar/level, other member untouched; `Battle._field_party` fields it wearing the same doll.
- `soulforge_test.test_tavern_and_soulforge_save_the_same_figure`: Tavern (`travels = false`) Human, hair curly, robe cleric-white, boots tall == roster mode's `figure folk` + same words, saved figure dicts equal.
- `home_test.test_home`: Tavern door check updated to the new rule (went == Soulforge; was Tavern.SCENE).
- Mutations (each failed, reverted): Save writes no change -> 3 fails (both tests); Save writes plain `to_dict` (no merge) -> "the rest kept" fails (bar wiped); `back_to` ignored -> 1; Home row back to `open_tavern` -> 1.

## Shots
- before `S/uic-ws3r/before` (base bf105745; home, soulforge, soulforge_look, 8 sizes): UI-CHECK 3 errors, 322 warnings, 16 notes in 24 captures.
- after `S/uic-ws3r/after` (+ new `soulforge_roster`): UI-CHECK 4 errors, 566 warnings, 16 notes in 32 captures. Errors only the known `window` (portrait OS size); warnings the known portrait/landscape tap/text-small classes, the rise is the new state's captures. Looked at: soulforge_roster-wide (Party: Dag, dressed cleric, no Add to game), sheet-soulforge_roster, sheet-home (unchanged). Unit tab gains a debug-only "Tavern" button (187x15 at wide).

## Done / next
- baseline (clean base worktree bf105745): 18702 checks, 0 failed (1835 tests).
- merged origin/main (a74c01ed, tiles) clean. Targeted `soul forge home party tavern roster`: 669 checks, 0 failed (91 tests). unit.py check ok, skill.py check ok.
- Final full suite (after merge): 18715 checks, 0 failed (1837 tests). Launch log clean (only "11 resources still in use at exit").
- Undone: Party screen's new button not in a ui_check state (no Party state exists; HBox keeps 4 columns); unsaved edits dropped on Back (Tavern precedent); Tavern dev path is a debug-only button, its Back goes to Home.
