# UI design rules: where things go and how they're put together

Repo home: `docs/direction/ui-design.md`. Read it before you add, move or restyle anything a player sees. It sits beside the UI
bar in `quality-bars.md` (what makes a screen done) and the skill `ui-check` (how you see your screen at every size). These rules
are the user's direction (2026-12-22: "end turn shouldn't be next to settings", "watch button padding", Hold "part of command
instructions only") written as rules a builder can follow without asking. Keep it under 120 lines.

## 1. Every control has one home, chosen by its job

The battle HUD's zones (names from `docs/ui/regions.md`):

| Zone | Holds | Never holds |
|---|---|---|
| Top left: **left-bar** | The selected unit: card, skills, traits, its orders (Prep, Invite, Auto), then the **dock** of windows about units and the battle (character, party, skills, book, log) | Turn flow, system menus |
| Top right corner: **system-bar** | Help and Settings, nothing else | Anything that plays the game |
| Bottom right corner: **turn-panel** | The turn order, Round, and End turn / Begin / Pass | Anything else |
| Map's top left: **objective** | What wins the battle | Controls |
| Map's top right, under the system bar: **tile-pane** | What's under the cursor | Controls |
| Bottom centre: **bottom-bar** | The skills, in the Bottom layout (phones, 4:3) | Anything that isn't a skill |
| Centre, for a moment: **band**, **banner**, **initiative**, notes | Announcements that leave by themselves | Anything the player must press |
| Centre, over a scrim: **window:…** | One window at a time, closed by Esc or Close | |
| The world: **map** | Only what belongs to a unit or tile: bars, floats, marks | Panels |

- A new control goes in the zone of its job. If no zone fits, that's a direction question (T3, `autonomy.md`): ask with a picture.
- **One action, one control.** If the action already has a home, don't add a second button for it. Hold is a basic command on the
  ally's own bar, so the left bar has no Hold button. A key shortcut is fine; a duplicate button isn't.
- Menu screens (entry, settings, tower) follow the same idea: one column, the primary action last and widest, system links apart.

## 2. Separate by consequence

- An action that ends, commits or can't be undone (End turn, Begin, Confirm, Delete, Leave) never shares a row or a group with
  navigation, windows or settings. It sits in its own corner or its own panel, at least one group gap away.
- Settings and Help are never next to a game action. A slip of the finger opens a menu, never ends a turn.
- Destructive actions are never the default focus and never primary-styled.

## 3. One primary action per screen

- It takes the theme's `Primary` variation (gold), is the widest button in its panel (64 px or more), and sits bottom right of
  its panel or the screen. Begin is primary; End turn is plain once the battle is under way.
- Everything else is plain or muted. Two gold buttons on one screen means one of them is wrong.

## 4. Spacing and padding (design px, at 480x270)

- Use only these steps: **1, 2, 3, 4, 6, 8**. No other gap.
- **Screen edge:** 3 px from every edge, for every corner panel.
- **Inside a group** (buttons in a row, icons in the dock): 2 px. **Between groups and sections:** `layout.gap` (4 px by default,
  the player's Section spacing), or a panel edge.
  Space separates groups; don't add lines or boxes to do it.
- **Button padding** comes from `Scenes/UI/theme.tres`: 4 px left and right, 2 px top and bottom (pressed: 3 top, 1 bottom).
  Don't override it per node. Text never touches a border; if it would, the button is too small, not the padding too big.
- **Panels** pad 5 px (theme `Panel`), cards 3 by 2 (theme `Card`). Icon buttons are 13 px square.
- A panel sizes to its content, with a minimum width where shrinking would page or cut names (the left bar's column is 81 px).

## 5. Hierarchy and alignment

- Text sizes only from `Ui.gd` (`SIZE_SMALL` 6 to `SIZE_DISPLAY` 14), at most three sizes in one panel. Secondary text is `Muted`.
- Colours only from `Ui.gd`, `Tags.color()` and the theme. Gold means the player's: selection, their turn, the primary action.
- Labels left-aligned, numbers right-aligned in columns. A row of buttons that share a job shares one width (`size_flags_horizontal = 3`).
- Corner panels hug their corner; nothing floats in the middle of an edge unless it's centred on purpose (the bottom bar).

## 6. Composition: look at the whole screen

Run `Util/ui_check.sh` and look at `sheet-turn.png` before and after. Check, in this order:
1. **Where does the eye land?** The selected unit and the map first, then the primary action. If a panel or a colour grabs the
   eye before those, it's too loud.
2. **Corners hold, the centre stays clear.** Panels live in corners and edges; the centre of the map is for the fight.
3. **Nothing crowded beside empty space.** A crammed row next to a large empty area means something belongs elsewhere.
4. **Every size.** A layout that works at 1920x1080 and breaks at portrait or 4:3 isn't done (`ui-check` sizes=all).
5. **Fewer, not more.** Before adding a panel, try the panel that already shows related things. Before adding text, try a
   signal (`quality-bars.md`, UI bar).

## 7. The player can move it (Adjust UI)

- Settings > Display > **Adjust UI**, or the lock in the left bar's corner on desktop, lets the player drag the left bar, the
  turn panel and the system bar, and drag the left bar's corner grip to widen it. A drop near an edge or centre line snaps to it;
  places are kept by their nearest edges (`Scripts/HudLayout.gd`). **UI opacity** and **Section spacing** sit beside it.
- So nothing may assume where a section is. Place things beside a section from its rect (`left_rect()`, `layout.section()`),
  never from a fixed number, and keep every gap at `layout.gap`.
- A section dropped on the left bar's dock becomes a window: it leaves the screen and opens from its own dock icon over the
  scrim (`HudLayout.DOCKABLE`: the turn panel and the system bar). Dragged off its window, it's back on screen.
- Prefer a signal on the map to a bar on the card: the card has no MV bar; the walk line and the reachable tiles darken where
  steps stop drawing on dex AP and cost more of the shared AP (`HUD.dearer()`, `HudTuning.dear_darken`).
- A new top-level section: add it to `HudLayout.SECTIONS` if the player should move it, and to `PANELS` if UI opacity should fade it.
- Style values a player might want are knobs (`HudTuning`, group Layout) with a Settings row, never literals.

## 8. Touch

- On phones (landscape and portrait) a tap target aims for 44 pt. Today the 480x270 design draws at 2x on a phone, so most
  targets are 9 to 20 pt and text is 4 to 5 pt (`ui-check` lists them). That's known (F292). Don't make it worse: a new control
  is at least as large as its neighbours, and touch-only squares use `HudTuning.square_touch`.

## 9. Worked example (2026-12-22 pass)

Before: End turn sat in the dock row beside Settings and Help; a Hold button repeated the ally's own Hold command; dock icons
were 1 px apart; buttons had 1 px of top padding. After: Hold's button is gone (the command and its key stay); Help and Settings
moved to the top right corner; the turn order and End turn moved to their own panel in the bottom right; the bottom skills bar
keeps clear of it; dock icons are 2 px apart; buttons pad 2 px top and bottom. Checked with `ui-check` at all 8 sizes: 0 errors.
