# w59-hud-flow (track U): AI sides together, w58 audit leftovers, end screens
Card: the user (2026-12-12) "polish turn flow including simultaneous / coordinated turns"; "limited time ... streamline how information is delivered". Reads: w58-together (backlog for the HUD sibling), w58-ux-pass (not-fixed rows 6, 7, 9, 10).
Frames: S/shot_w59_before_{float,victory,defeat}, S/shot_w59_after_{victory,defeat}.

## Calls (each a question for the user)
1. **AI sides open the together window too** (`HUD._act_alone`): with `allies_together` on and >1 unit in the batch, a window not already open (Command.idle() opens the player's) is opened with `battle.together_begin(units)`; closed by end_turn(), and again at the function's end if the turn moved on some other way. No Battle/AI change. The setting now reads "every side", its tooltip and docs/help/play.md say "each aims before any blow lands". Off = untouched.
2. **A side's resolve is one beat** (reuses w51's `_beat`): when a window is open and the batch has >1 unit, `_side_beat()` opens a beat `{side}`; every line the units log joins as one "↳ a · b · c" line, flushed when the batch is done. An interrupt's own beat (Pack Hunt...) flushes it and the side's goes on after (`_side_beat(true)`). Trade-off: the collapsed LogLine shows nothing new until the side is done (a few frames when `together`, the default).
3. **One camera framing**: `beat_framed(first actor)` once (the first unit that is located), then `HUD.beat_hold` makes BattleCamera.acted() ignore every other unit's hop until the beat flushes (`acted(u, force)`: beat_framed forces). Cost: a later unit acting far from the first is not followed; the card said one framing.
4. **Turn clock** "24" -> "24s" (tooltip kept): the unit is the label; an icon would need art. Question: an hourglass icon instead?
5. **"Through X: +2.1 MV"** -> "Walking through X costs 2.1 more movement" / "less" (a Relay shove gives a negative cost). Test hud_test tile pane updated.
6. **Rank numeral on slots** dropped at rank I (`SkillSlot.rank_mark()`: from II up, known skills only); the tooltip still names the rank. Applies to the bar cards, rows, anywhere a SkillSlot draws.
7. **Spoils**: one signal. The icon row names each item (`UnitCard.item_row(.., named := true)`: icon + banner + name); the "Spoils: a, b" text is gone from the end panel (the log keeps its own "Spoils:" line, so the record of names remains). Chosen over keeping text only: the icons already existed, names beside them serve a pad (no hover).
8. **Floating text**: start -28 (was -30) and stack 6 px a float (was 8): flush above its own bar and climbing less over the unit north. Honest limit: in a tight column a float still crosses the unit above; only a different anchor (beside, not above) would stop that (not done, not asked).
9. **End screens** (audited with real victory/defeat frames): title coloured (Victory gold, Defeat red); a line of what its side's units earned ("Shrike +14 XP (level 2) · Rogue +6 XP", three most then "+N more"; `_xp_won` tallied from gained_xp); spoils chips; Main menu the Primary button and focused 0.6 s after the screen opens (a mashed End-turn key does not leave it unread; pad focus). Defeat has one action (Main menu): a "Try again" is a bigger call (Save/Game state, Tower floors), left as a question.

## Tests
- together_test.test_enemy_side_together (4 checks): window open at the pair's first blow, v(4) planned v(1) and strikes it though v(3) wounded v(2); one "↳" line; off: no window, v(4) turns on v(2); closed behind. Mutation: `opened := false and ...` fails 2 checks.
- hud_test.test_end_screen (4): window opens, XP line, spoils chips with names and no text list, Main menu Primary + focus. Mutation: grab_focus removed -> fails.
- Updated to the new rules: hud_test tile pane ("Walking through ... costs 2.4 more movement"), clock_test ("2s"). Full suite: 15317 checks, 0 failed (1395 tests).

## Noticed, not mine
- AI.gd:659 `u.get_meta(&"fixed_aim", null)` logs "does not have any 'meta' values" ERROR on every act of a unit with no plan (Godot 4.7). Noise only; `has_meta` first would silence it. AI.gd is out of this card's area.
