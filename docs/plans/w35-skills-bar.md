# w35-skills-bar (card B, sonnet)

Goal: skill points on the Skills button, "Skills" heading, bottom skills bar option, Party window, integrated segmented AP bar.
Source: the user's answers 2026-12-08 (F170 + chat request), `docs/agents/answers-2026-12-08.md`.

## Readings and calls (each a ?-question for the host)
1. Skill points: the dock Skills button lights fully (gold ground, dark glyph) with the number lower right (`IconButton.badge` is now an int: 0 plain). Number = skill points owed to the leader (if alive) + party; with none, the count of flex trees / free choices owed (so a pick still lights it). The "N skill points" chips under the unit (leader and ours) are gone.
2. Heading "HOTBAR" -> "SKILLS" (node stays `%Hotbar`: `%Skills` is the skills screen). Guide page "Hotbar" and the `hotbar` code names left as is (call: a rename of the Guide page not done).
3. Bottom bar: Settings "Skills bar along the bottom" (`skills_bottom` pref). `HUD.place_bar()` reparents heading/bar/band between the left panel and `%BottomBar`; `SlotColumns.horizontal` lays one row of cards (30 wide at most, down to 20 sharing the room; a multi-slot skill spans cards); `SkillSlot.card`: icon over name (marquee when cut), key bottom left muted and uncircled (`CARD_KEY`), rank bottom right, top right left free for a badge (`SkillSlot.set_badge(n)`: a circled count, unwired: card E's charge). It sits right of the left panel up to the right panel, fades with the left bar when nothing is selected. Band (traits) is a second row.
4. Party window: its own panel (`%PartyPanel`) right of the left panel, opened by a new dock button (glyph "party", `IconButton`) and its x; counts as a window (`_panel_open()`), closed by `_close_panels()` and by opening any other; the P key still invites/dismisses. Moved out of the right panel (roster, title, tooltip kept: `party_title`, `roster`).
5. Cut-off line "it should have more muted when units take damage their" READ AS: the party rows' damage flash is more muted. Each party row tints red when its unit takes damage: `party_flash` 0.16 opacity, fading over `party_flash_secs` 1.4 (HudTuning). No flash existed before; the existing map float text and bars are unchanged.
6. AP bar (the user: skill AP blue soft top, base AP soft light yellow middle, dex AP soft light orange; moving brings dex to the front with 25% shared in the middle fading in over the blue, skill use does the same for skill). READ AS one horizontal bar [skill | base | dex], each its max share of the width; the pool a plan draws on is at the front (full strength, others soft 0.5, the shared base beside it 0.8) and its colour fades 25% of the neighbour's width into it. Planned spend drains the front pool first, then the shared base (as `Unit.pay`). Front: hovered walk -> dex ("move" pool); hovered/aimed skill -> its `pays_with` pool else skill; both -> skill's; idle none. Colours `#7cc4ff`, `#f0e08c`, `#f2b274`.
7. Reusable: `SegmentedBar` (any split pool: `set_segments([{id,color,value,max,drain,tip}], front)`), `Unit.ap_split()`, `HUD.ap_bar()/ap_front()`, UnitCard row takes `split` as r[6]. All numbers in `Tuning/hud.tres` (`HudTuning`), all guesses.

## Done
- all of the above; tests `Tests/skills_bar_test.gd` (5: segmented bar, AP bar fronts and drain, bottom bar move, Party window, skill points button), `hud_test.test_skills_screen` updated (badge is a count, no chip). Listed in `Tests/segments.txt` ui.
- Screenshots (idle / planning a move / aiming a skill, party window, both layouts): see the report.

## Undone
- Guide text still says hotbar; Party window has no key (P is invite); flash not visible-checked beyond the node's test.
