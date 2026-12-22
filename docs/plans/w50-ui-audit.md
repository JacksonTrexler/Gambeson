# w50-ui-audit (track U, wave 50)

Card: audit the UI against standard game UI and Godot practice, write the violations and a fix plan, execute the clear ones, biggest first. Standing approval: "if it improves the code quality / game or play experience, it's approved". Shots: `S/shots-w50-ui/{before,after}/` (1080p; also `before720`, `before1440`). Driver `S/drv-w50ui.gd`, `S/shoot-w50ui.sh`.

Design space 480x270, `canvas_items`, `expand`, integer scale: 1080p is x4 (480x270), 720p x2 (640x360 viewport), 1440p x5 (512x288). Fonts are Godot's default, 4 to 14 px design.

## Readings
- A shared theme exists (`Scenes/UI/theme.tres`: Button, Label, Panel, Tabs, Card/Tip/Chip/Muted/Title variations). HUD and Settings use it. It is the good part.
- Outside the HUD each screen made its own `Theme.new()` with one font size and nothing else: Entry (`entry.tscn` Theme_small, 10), ArenaScreen (10), GamutsTower (8). They looked like stock Godot beside the HUD.
- The same gold `#e8c547` was restated in 15 files, muted `#9aa0ae` in 7, foe/friend/move twice, ink twice.
- Focus: every HUD control is `FOCUS_NONE` (mouse and hotkeys by design); the only focusable screens are Entry, Party and the Tower menu, and the theme's Button focus style was an empty box, so keyboard focus was invisible.
- Contrast is mostly fine (text on panel 7:1 to 12:1, gold 10.8:1). Two low spots: open-slot text at 2.7:1, card key 3.1:1 (it is a hint).

## Violations (file:line at dc6843a), severity, fix
| # | Where | What | Sev | Fix | State |
|---|---|---|---|---|---|
| 1 | `Scenes/entry.tscn` Form; `Scripts/Entry.gd:62` | Start screen is 3 choices + 6 stacked buttons: taller than 270, and `grab_focus` on the name box scrolled it to the bottom, so the title, side and class rows were off-screen at launch. Default (unthemed) look. | high | Shared theme; Name+Level in one row; Party/Settings/New game in one row; scenario row 20 high (`Choice.button_height`). Fits 270 | done |
| 2 | `theme.tres` Button/styles/focus = empty | Keyboard focus invisible on every focusable screen | high | Gold outline `Focus` stylebox; LineEdit/OptionButton styled to match | done |
| 3 | `Entry.gd:84` | Enter started the game behind the Party screen (Entry's Enter handler ignores a PartyPanel); Esc did nothing there | high | Entry stands aside while `PartyPanel` is up; PartyPanel handles Esc (sheet first, then close) | done |
| 4 | `ArenaScreen.gd` | No Back and no Esc: the only exit was to start a battle | high | Back button + Esc to the start screen (`entry_scene`) | done |
| 5 | `ArenaScreen.gd:27`, `GamutsTower.gd:407`, `entry.tscn:26` | Three private one-size Themes | high | `Ui.theme()` (the shared one) | done |
| 6 | 15 scripts (`HUD.gd:28`, `Overlay.gd:16`, `SkillSlot.gd:12`, `SkillWheel.gd:21`, `TickCounter.gd:12`, `CostButton.gd:7`, `IconButton.gd:8`, `GamutsTower.gd:324,372,424,453`, `PhaseBox.gd:27,51`, `SkillDetail.gd:33,49`, `UnitCard.gd:12,150`...) | Palette duplicated as hex literals; one re-tint is 15 edits | med | `Scripts/Ui.gd` consts; each file aliases (`const GOLD := Ui.GOLD`) | done |
| 7 | `HUD.gd:1000-1031` (`toggle_spellbook`, `toggle_skills`) | Each hid its own list of windows and missed the persona and the character sheet: they stacked over a spellbook | med | Both go through `_close_panels()`, the one place | done |
| 8 | `hud.tscn:249,267,285` | Settings and Character sheet tooltips said "(coming soon)" though both work; Party said just "Party" | med | Real tooltips | done |
| 9 | `Entry.gd` Options vs HUD cog tooltip "Settings" | Same panel, two names | low | Entry says Settings | done |
| 10 | `HUD.gd:3621,3632` | Hold and End turn greyed with no reason (Invite already had one) | med | Tooltip says why while greyed (`_why_no_hold`, `_why_no_end`) | done |
| 11 | font-size overrides: `GuideLink.gd:17`, `PhaseBox.gd:26,50`, `SkillTree.gd:56,228`, `HUD.gd:1221`, `GamutsTower.gd:277,416`, `PartyPanel.gd:36`, `ArenaScreen.gd:98` | Literal sizes (6, 9, 10, 11, 14) per node | med | Theme variations Small, SmallButton, Title, Display; the overrides become `theme_type_variation` | done (the rest below) |
| 12 | `HUD.gd:3729` | Open-slot text `Color(MUTED, 0.5)` 2.7:1 | low | alpha .75 | done |
| 13 | `UnitCard.gd:184,190` (5 and 4 px), theme Chip 5 | At 720p (x2) that is 8 to 10 px: illegible. Floor should be 6 | med | Needs a layout pass on the unit card (badge rows) | backlog |
| 14 | `HUD.gd:215`, `4789`, `Overlay.gd:823,975`, `UnitCard.gd:34` | Remaining one-off sizes (world labels, clock, die) | low | Variations or a `Ui.SIZE_*` once the card pass is done | backlog |
| 15 | HUD, SkillTree, Settings | Whole battle HUD is mouse + hotkeys: no controller actions in the InputMap, no focus order | high, big | A controller pass: actions, focus chain, a cursor for the board | backlog (L) |
| 16 | `hud.tscn`, `HUD.gd` `tip` | Many facts live only in hover tooltips (28 sites in HUD.gd); streamline rule says one glanceable signal | med | Audit tooltip-only info card by card | backlog |
| 17 | `HUD.gd` windows over the board | Windows are translucent with no scrim; the HUD behind bleeds through (shot 4-settings, 5-help). PartyPanel and the Entry's use a 0.85 black dim | med | One `Scrim` for HUD windows, or opaque panels | backlog |
| 18 | `Entry.gd:62` | `grab_focus` on the name box makes Enter-to-start work but also puts a text caret on screen at launch and eats hotkeys | low | Leave (Enter alone starts the demo is the intent) | left |
| 20 | `HUD.gd` `_choose()`, strategies panel | Small choice popups ignored Esc (only the Cancel button closed them) | med | Group `hud_popup`; `cancel()` closes the topmost first | done |
| 19 | wording | "Close" (HUD windows) vs "Done" (Party) vs "Step back" (Tower) vs "Back out" (cancel key name, `KeyBinds.gd:13`) | low | Close for dismiss, Back for navigate; the key is "Back out", fine | left (note) |

Hit targets: HUD dock icons are 15 px (60 px at 1080p, 30 at 720p): fine. Skill rows 13 px. Help `i` buttons 11 px (22 at 720p): small but secondary. Entry options 34/20 px: fine.
Anchors: HUD panels anchor to edges and survived 720p and 1440p shots (viewport 640x360 and 512x288). Entry uses CenterContainer in a ScrollContainer: fine.
Modal stacking now: one window at a time through `_close_panels()`; the Initiative intro closes on any key; the choice popups (`HUD.gd:1509`, the strategies panel) did not close on Esc (violation 20: fixed, they join group `hud_popup` and `cancel()` closes the topmost first).

## Fix plan by payoff
1. Start screen (1, 5): the first thing every player sees.
2. Focus ring + Esc/back (2, 3, 4).
3. Palette and one theme (5, 6, 11).
4. Window stacking and reasons on greyed buttons (7, 10), wording (8, 9).
5. Backlog: 13, 14, 15, 16, 17.

## Calls (judgement)
- Start screen on the shared theme at 7 px (it was 10): a smaller menu, but the HUD's size and enough room for all of it at 270.
- `Ui` (not a bare palette): colours plus `theme()`; the scripts keep their local const names (`GOLD`, `MUTED`) as aliases so no call site changed.
- Hold/End tooltips carry the reason, not a new label: no extra signal on the glanceable HUD.
- `Choice.button_height` (an export, default 34): scenario row is text only, so 20.
- "Settings" over "Options" on the start screen (the HUD's word).

## Tests
None added: the Esc rules (popup, Party) are small and the screens they touch are covered by the existing HUD, Entry and save tests, which must pass.

## Done / next
See git log on the branch. Backlog lines are in `docs/plans/duet-backlog.md`.

## Off-battle screens audit (w53-ui-screens, 2026-12-12)
Shots `S/shot_w53/{before,after}{1080,720}/`: e1 entry, e2 party, e3/e4 settings (Gameplay, Stats), a1/a2 arena setup, b2 skills tree, b3 settings in battle, b4 help, b5 party drawer, b6 character sheet, b7 spellbook. Driver `S/drv-w53scr.gd`, `S/shoot-w53scr.sh`.
| # | Where | What | Sev | State |
|---|---|---|---|---|
| 21 | `CharacterSheet.gd` | The stash (40 items in the Museum) was one column: the sheet ran off the top and bottom of the screen, its title and Close out of reach, no scroll | high | done: the stash scrolls (`StashScroll`, capped to the screen's room); test `test_sheet_fits_the_screen` |
| 22 | `VScroll.gd` hints | The card pane's fade and chevron are top level and drew over every open window (all window shots) | med | done: hidden while a scrim (`modal_scrim`) is up |
| 23 | `StatsView.gd` / Settings Stats tab | A tab titled Stats held a button "Stats" that revealed the numbers (two clicks for the page); the tab overflowed 1080p; empty kill/assist/heal lists ended on a bare colon | med | done: numbers open, "none yet" for an empty list |
| 24 | Stats tab | Skill ids shown raw ("slam_jam", "strike") rather than names | low | backlog |
| 25 | Arena setup (`ArenaScreen.gd`) | Start, Back, Add side are same-weight small buttons bottom left; no primary action; the form is a wall of controls with the same size labels | low | backlog |
| 26 | Entry | Class row clips its last card ("Cleri") behind a `>` arrow: it is a scroller, ok; Level box reads "Level 1" while Continue says level 8 | low | left |
| 27 | Party, Help, Spellbook, skill tree, Settings | Esc and Close present, selection highlighted (gold), no layout break at 720p | - | ok |
Not found: a screen with no back path, or an empty list with no message beyond the Stats lines fixed above.
