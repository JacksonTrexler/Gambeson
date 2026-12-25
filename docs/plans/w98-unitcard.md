# w98-unitcard: the unit card as one reusable piece (forges.md L7, section 7 row w98-unitcard)

## Requirements and facts (dense; R ids from forges-requirements.md)
- L7: the card is built inside HUD._info; becomes `UnitCard.info_for(unit, viewer, battle, command)`; HUD calls it; Soulforge shows the real card for the unit being made.
- R6 Soulforge = the unit editor; R13/R17 one shared kit, live preview; R18/R19 marks and counts, no instruction sentences (the card already follows this).
- CLAUDE.md: Unit, Battle, HUD loosely coupled: `info_for` takes viewer, battle and command as arguments; it never reaches into HUD state; null battle shows what it can.
- Card text before == after on main: `S/cards-before.txt` byte-equal `S/cards-after.txt` (672 KB, every unit of a seeded busy fight, 4 turns, every viewer). Dump script `S/cards_dump.gd` (stays in S).
- Starting suite on main: 16837 checks, 1687 tests. Soak digest `combat_test` on main: 1155142943.
- Siblings, not mine: w98-polish-ui (SoundLab, ui_check.gd, docs/help, PersonaBuilder), w98-polish-kit (forge tests, ItemBuilder, SetPieceBuilder, TerrainBuilder, SkillBuilder, IconBuilder, Drafts, Builder, Util/tres.py).
- Mine: HUD.gd (_info lift), Scripts/UnitCard.gd, Scenes/UI/hud.tscn, Scenes/UI/unit_card.tscn, UnitBuilder.gd (preview only), my tests.

## Files
Grown: `Scripts/UnitCard.gd` (+`info_for`, `command_of`, `observer`, `read_as`, `look_of`, `name_of`, `sleeps`, `Lens` and the chip/row builders, all static, lifted from HUD), `Scripts/HUD.gd` (-356; `_info` = `UnitCard.info_for(u, eyes(), battle, command, _views)`), `Scenes/UI/hud.tscn` (Card is an instance), `Scripts/Builders/UnitBuilder.gd` (preview).
New: `Scenes/UI/unit_card.tscn` (the card's nodes: Head/Portrait/Names/Name, Sub, Chips, Rows; script UnitCard), `Tests/unitcard_test.gd`.

## Calls
- [T1] **Card = a scene.** The Card VBox and its four children moved verbatim from hud.tscn into `unit_card.tscn`; hud.tscn instances it (still `%Card`, unique name kept on the instance). Soulforge instances the same scene, so the preview is the HUD's card, not a lookalike.
- [T1] **`info_for` takes `views` (optional)**: the HUD's per-refresh cache of reads; a caller without one gets a fresh Lens.
- [T1] **Soulforge preview**: the head (pic, name, Lv line, side, HP/DF/AP/MV numbers) is replaced by the card with `info_for(unit)` (no viewer, no battle: the unit as its own side sees it). The stat hexagon and the skill gists stay below (the card has no hexagon). 
- [T1] **Equality proof** is a before/after dump (a text equality against main can't live in the suite); the suite keeps a lean parity test instead.
- [T1] **Fielded for the preview.** A unit outside a battle never ran `_ready`: HP, Energy and AP are 0 and the card showed empty bars. `UnitBuilder._fielded()` sets hp, energy and `ap` (`_pools(false)`) on the unit in hand before `info_for` (none are exported: never saved). The card's own hexagon replaces the preview's; skill gists stay under it. Persona and Look tabs keep their own previews.
- [T1] The preview card is found by type, not name (a redraw frees the old one a frame late, so a name collides).
- [T2][taste] Test file `Tests/unitcard_test.gd`, two tests: Soulforge shows the card; info_for equals what the HUD shows (HUD._info and the card's set_info rows) for two units in a seeded battle.

## As built
- `UnitCard.info_for` + `Lens` etc (41ae3505); `unit_card.tscn` instanced by hud.tscn (9a3fad90); Soulforge Unit tab preview = the card scene + `info_for(u)` + skill gists (d0cc6cf6 and after). `Tests/unitcard_test.gd`: 2 tests, 12 checks (HUD card == info_for through its eyes for a friend and a foe, and what the card draws; Soulforge preview holds the card scene, its name, HP row, follows an edit at full HP).
- zz_cards_test (a before/after dump) removed; `S/cards_dump.gd` stays in the scratchpad.

## Checks
- Card text: `S/cards-before.txt` (main) vs `S/cards-after2.txt` (this branch, after the Soulforge change): byte-identical, 672368 bytes.
- Soak `combat_test`: 30 battles, digest 1155142943 (main: same).
- Suite: main 16837 checks / 1687 tests; branch 16849 checks, 0 failed (1689 tests).
- UI shots (`turn`, 8 sizes, main vs branch): the battle itself differs per run (seeded scores/units differ run to run), so pixels and the full layout differ; the card, dock, orders, skills, hotbar and bottom-bar layout lines are byte-identical at all eight sizes (names of auto nodes normalised). Soulforge Unit tab looked at wide: card with full bars, one hexagon, gists, Try it. Findings are the known classes; the one ERROR is the OS giving 1170x2104 at portrait.
- Launch log: only "11 resources still in use at exit".
- unit.py check, skill.py check: ok.

## Mutation spot-checks (each failed the named test, reverted)
- HUD `_info` ignoring its eyes and Command: unitcard_test HUD parity x5 fails.
- Soulforge preview not setting the card's info: Soulforge shows the card x2 fails.

## Not done
- Persona and Look previews still draw their own heads (PersonaBuilder is the polish-ui sibling's).
