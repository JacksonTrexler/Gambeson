# w75-command-rank

Goal: the user's 2026-12-21 "Hold" .. "command complexity" lines (docs/agents/answers-2026-12-21.md): Command rank, Command range,
complexity; basic command skills on a commanded ally's bar; Marching Orders; the Command skill; implied tags.
Starting suite: 15479 checks, 0 failed (1424 tests).

## Calls
1. Command rank = what cha_for() computed, renamed: `Command.rank(u)` (instance: + stand-ins + bond), `Command.rank_of(l, u)` (static:
   commanding mod + command_mod - despise). `cha()`, `cha_for()`, `cha_of()` are gone (renamed everywhere, tests too): one source.
2. Faction despise: new `Faction.despises: Array[StringName]` (tags; a side despises another by naming a tag that side carries in
   `Faction.tags`, a race likewise). Each of the two sides that despises the other costs DESPISE = 1 Command rank. No faction uses it yet
   (data for the user / lore). A Faction field, not a mechanic.py thing: there is no tool for faction fields (unit.py writes factions).
3. Command range = rank + the `command` stat (the "range only" increase), at least 1: the old reach logic, unchanged in shape, now
   documented as derived.
4. Command complexity = rank + int mod / 2 (toward 0). Below 0: basic commands only (no move, no skill); 0: moves; n: slots 1..n.
   Caps (allies a turn, orders each) stay on rank. test_commanding_stat's slots row updated (int +2 adds a slot).
5. Caching: no separate cache. rank() reads Unit.stat()/mod(), already cached per read stretch; wave 76's perf builder measures a
   dirty-set cache first (host reading). Recorded as the "cached" part.
6. Basic commands = 4 Strategies (group `basic`: Strategies/attack, hold, support, retreat; names the user's words) and 4 Skills
   (Skills/attack, hold, support, retreat: data, command.gd offering the one strategy; hand-priced 0 AP) listed in `Command.BASIC`.
   The HUD shows them first in a commanded ally's band (past the bar, HUD.band()) for any ally of the leader's side, whatever
   its complexity (call: always, not only for coarse leaders - a standing order is useful to all). Press one, click a tile:
   `Command.basic()` issues it there (Generalship.issue, by the leader), spends the ally's orders this turn (within caps), and
   it acts on its own under it as the turn ends, keeping it after.
7. Attack is "toward the ground given" (a mission at the tile), not a ray from the leader: a direction from the leader read oddly for
   a unit elsewhere. Retreat is "fall back to the ground given". All four aim at a tile (one flow).
8. Complexity below 0 refuses move orders (HUD._move) and says "only the basic commands" (HUD._why_locked).
9. Hold button/key: kept, now issues the Hold command where the ally stands (was: a lock for the turn). Not removed: it is the
   key binding (H, pad LT+X) for the same thing; removal is a layout call for the host (w75-hud-space owns the dock).
10. The "muted list" of an ally's known skills: its own hotbar, greyed past the open slots, already shows what the leader's side
    knows of it (Read.skills / kit via HUD.skill_sense()); no new int gate (complexity carries int).
11. Activity icons: `Util/icon.py activity <id> --shape sword|shield|cross|retreat --color`: red sword, blue shield, white cross,
    amber back-arrow (retreat: my pick).
Tests updated to the new rule: hud_test.test_orders_in_range and pace_test.test_hand_over (leader cha 8 -> 10: cha 8 can no longer
move an ally), hud_test.test_command_slots (cha 8 now can't move it; Hold from the band holds it), pad_test (hold = a Hold directive,
not a lock), command_test.test_commanding_stat (slots row +1 for int +2).
New: command_test.test_command_rank (mutation: DESPISE 0 -> 7 fail), test_basic_commands (mutation: orders not spent -> 2 fail).
