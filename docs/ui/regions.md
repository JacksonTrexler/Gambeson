# UI regions: the shared words for where a thing is

What goes in which region, and why: `docs/direction/ui-design.md`. Use these names in reports, plans, questions and commit messages, so "the dock spills at portrait" means one thing to every
session and to the user. `Util/ui_check.gd` tags every control with one (its `REGIONS` table). When you add a top-level HUD
node, add its row here and there.

## Battle HUD (`Scenes/UI/hud.tscn`)
| Region | What it is | Node |
|---|---|---|
| left-bar | The selected unit, top left: card, hotbar, traits, orders, dock | `Root/Left` |
| card | The selected unit: name, kind, HP to MV rows, hexagon, chips | `Root/Left/Column/CardScroll` |
| hotbar | The skills column in the left bar (Default/Left layout) | `Root/Left/Column/Hotbar` |
| bottom-bar | The square skills grid along the bottom (Bottom layout, phones) | `Root/BottomBar` |
| traits | Trait row under the hotbar | `Root/Left/Column/Traits` |
| orders | Prep, Invite, Auto (Hold is a basic command on the ally's own bar) | `Root/Left/Column/Orders` |
| dock | Window icons: character, party, skills, book, log | `Root/Left/Column/Dock` |
| system-bar | Help and Settings, top right corner | `Root/SystemBar` |
| turn-panel | Side chips with initiative, Round N, End turn / Begin / Pass, bottom right corner | `Root/TurnPanel` |
| party-panel | The party roster panel | `Root/PartyPanel` |
| band | The turn band across the screen ("Your turn · Round N") | `Root/Band` |
| banner | The big centre banner | `Root/Banner` |
| initiative | The initiative roll panel at battle start | `Root/Initiative` |
| objective | The objective panel | `Root/Objective` |
| tile-pane | The hovered tile's panel | `Root/TilePane` |
| tip | The hover tooltip and the short note | `Root/Tip` |
| window:help, window:log, window:spellbook, window:skills, window:settings | Modal windows over a scrim | `Root/Help` etc. |
| end-screen | The battle-over panel | `Root/Over` |
| map | Anything drawn in the world: units, bars, floats, overlay marks | under the battle, not `Root` |

## Other screens
`screen:<scene>`, e.g. `screen:entry` (the start form), `screen:entry` with `window:settings` open, `screen:gamuts_tower`.

## Sizes (`Util/ui_check.gd` `SIZES`, the user's list of 2026-12-21)
ultrawide 3440x1440, wide 1920x1080, mac 1512x982, mac_big 2560x1600, four_three 1024x768, square 1080x1080,
landscape 2532x1170 (phone), portrait 1170x2532 (phone). The design is 480x270 drawn at a whole scale (`ScreenFit.gd`):
portrait is 585x1266 at 2x.

## Problem words
Facts the check finds: **offscreen** (past the screen's edge), **spill** (out of its container), **text-cut** (text that
doesn't fit and doesn't scroll), **text-small** (under 8 pt on that device), **tap-small** (a touch target under 44 pt),
**overlap** (two things to read or press drawn over each other), **covered** (a panel drawn on top hides part of one), **prose** (a sentence in a menu or the HUD).
Calls an agent makes by eye, with `docs/direction/quality-bars.md`: **slop** (text where a signal would do), **duplicate**
(shown twice), **vague** (a word where a number or bar fits), **chrome** (decoration the HUD doesn't use), **dead space**
(a large empty area beside crowded panels), **far** (a control a long way from what it acts on).
