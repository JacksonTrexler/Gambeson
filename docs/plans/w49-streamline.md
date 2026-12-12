# w49-streamline (HUD streamlining pass)

User 2026-12-12: "Players are given a limited amount of time to process a large amount of information, let's streamline how information is delivered and processed to players whenever possible." Also: stat hexagon hover box removed ("these stats are visible anyways and 'high' isn't useful to players"). Rule added to requirements.md (Standing principles).

## Readings: every readout, battle HUD (leader's card, forecast, tile panel, turn list, Skills bar)
Mark: D duplicate, V vague word, G could be a glance, OK keep. FIXED = done here; Q = a judgement call, left as is.

Left unit card
- Name, "Lv N Race Role": OK.
- Item icons (trims) with item-name tooltips: OK (the glance for worn gear).
- Chips (Leader, Enemy, Ally/Party, Asleep, Uneasy N, bio words): OK; colour carries side, word carries it for colour-blind.
- Chips "Takes orders" / "Ordered n/N" / "Ordered" / "Command spent" / "Out of range": V ("Takes orders" is Ordered 0/N, "Ordered" is N/N). Q1.
- HP/EN/AP/MV bars with n/N: OK. RE "3/3" no bar: G? Q2 (a bar or pips like lives).
- DF "13 · Gambeson": D (armor is the shirt icon above, name on its tooltip; "unarmored" = no icon). FIXED: number only, plus the "+2 vs fire" tagged parts.
- Hexagon hover box "STR 16 high ...": D+V. FIXED: removed. The triad (SPEC/CAST/MART) keeps its hover % (shares are drawn only as a shape). Q3.
- Words tier (adjective chips) hover "All it can make of its stats": D. FIXED: removed.
- Foe note "X is as they appear; they make no attempt to appear otherwise.": 3 lines saying nothing (HUD already hid it for known allies). FIXED: hidden for every unit (Perception.insight text and its tests unchanged). Q4: a viewer with no insight and one who sees honesty now look the same.
- Foe "Close to Villager3." bond lines: OK (real info), but long prose Q5 (icon per bond?).
- "Healthy"/"Bloodied" HP words (low judgement): vague by design (Perception), kept.
- "SKILLS" section header: D (the list is obviously skills). Q6.

Forecast (hover tip, brackets, HP-bar segments)
- Tip "Name / HP 14/14 / N% to hit (M% a glance) / N% to be seen through": name+HP duplicate the left card only when it shows the hovered unit (not when armed, so kept). Odds are alt-only detail beside the bracket glance (solid / broken / faint): OK.
- HP-bar loss segments + guess counter circle: OK (glances).
- Tip HP vs. HP bar above the unit (bar has no number): kept. Q7.

Tile panel
- "Nothing of note" on every plain safe tile: D/V (filler). FIXED: no line (name and cost only); "Hard to make out" stays for unknown ground.
- "Mv -1.5" and "Shrike moving through Icor2: +2.1 MV": the long sentence repeats the unit's name and a cost the cost chip nearby echoes. Q8 (shorten to "Icor2: +2.1 MV" or a unit-icon).
- Tile mark colour + icon + name: OK.

Objective / turn list
- "Foes left: ? (5 seen)": V. FIXED: "Foes left: 5+" (none seen: "?"; no fog: the exact number).
- "Your turn" label plus "• Lancin 64" bullet both say whose turn: D. Q9 (keep the label, glanceable; drop the bullet or colour the row).
- Initiative numbers "Lancin 64 / Nemes 45": OK (a number, tooltip explains); Q10: they only matter at round start.
- "Round 1": OK.

Skills bar
- Slot number + icon + name; placeholder icons draw 2-letter abbreviations (EV, WK, FE) beside the full name: D until real art. Q11.
- Long names scroll (marquee) and clip ("Working Knowl"): V/G, shortening labels is content. Q12 (an icon-only slot with name on hover).
- Spellbook (B), Hold, Invite, Auto: OK.

## Calls (as questions for the user)
Q1 Orders chip: always "Orders n/N" (0/N for fresh)? Q2 RE: bar/pips? Q3 Triad hover %: drop too, or print % on the triangle? Q4 "as they appear" hidden for all: ok, or a small tick for "read honest"? Q5 bond lines as icons. Q6 drop "SKILLS" header. Q7 HP number in the forecast tip vs on the bar. Q8 shorten the moving-through note. Q9 turn bullet vs "Your turn". Q10 initiative numbers after round 1. Q11 placeholder abbreviations beside names. Q12 icon-only skill slots.

## As built
- Scripts/StatHexagon.gd: set_stats() no tooltip. Scripts/UnitCard.gd: words-tier flow no tooltip/mouse filter.
- Scripts/HUD.gd: _defense_line() number + tagged parts only; foe note drops the "as they appear" line for all; foes_text() "N+"; tile panel no "Nothing of note".
- Tests updated (never weakened): hud_test test_left_card_fits (hexagon now asserts no tooltip), test_corner_panels (foes_text wording "N+", the fogged line ends "?" or "+"), the DF row asserts (3 lines: number alone, Bulwark as a trim icon, liar's number) in hud_test.
- Full suite: 14554 checks, 0 failed (1328 tests).
- Shots: scratchpad shots-streamline/{before,after}-{left-card,forecast,full}.png (driver-streamline.gd, shoot.sh). The hex hover box itself is a 1 s tooltip, not in the before frame.
