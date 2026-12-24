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
- [T2][taste] Test file `Tests/unitcard_test.gd`, two tests: Soulforge shows the card; info_for equals what the HUD shows (HUD._info and the card's set_info rows) for two units in a seeded battle.

## As built
(see below, updated per step)
