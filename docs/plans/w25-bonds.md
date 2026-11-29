# w25-bonds (card F): a 20/80 bond system

User (follow-up.md, 23317a8, "bond"): fast 20/80 bonds, subtle, built by fighting / assisting / takedowns; much-higher-BST takedown and
saving a life huge; adjective table ("much higher" x2.5-3); skilled leaders start with and foment bonds; Alabaster / Icor bonded with
Lancin / Nemes units; bond adds to coordination, negative bond (clocked on a wis check) hurts it.

## Built
- `Scripts/Bonds.gd` (held as `Battle.bonds`, made with the battle): symmetric float per pair, -100..100, rung STEP 25. API: `of(a,b)`,
  `mod(a,b)` (whole rungs toward 0), `add`, `set_bond`, `start(units)`, `seen(viewer,u)`, `clear()`, `dampen(a,b,amount,rounds)`.
  Listens to Battle's own signals (`used`, `neutralized`, `turn_changed`, new `brought_back`): no per-skill code.
- Constants (one block): FIGHT 1/side turn both used a skill, x1.5 within 3 tiles, x2 adjacent; ASSIST 2 (an allies' skill on the
  other); SAVE 8 (brought back from down/dead, or a heal from <=25% HP); friendly fire -2; TAKEDOWN 3 to the last hitter with each ally
  that hurt the foe or stands within 3, x Difficulty.times(compared(foe BST, taker BST)); FOMENT x1.5 on gains when both are in a skilled
  leader's (Command.skilled) reach; LEAD 25 (skilled leader <-> its `follows`), SWORN 50.
  Tuning: a 6-turn fight side by side ~12 + a takedown 3 + an assist 2 = ~17 of a 25 rung (x1.5 under a skilled leader).
- `Difficulty.COMPARE` {higher [x1.1 -> x1.5], much higher [x1.25 -> x2.5], far higher [x1.5 -> x3]}, `compared()`, `times()`.
- Sworn: tags `lancin`, `nemes` (mechanic.py, --human, kind target) on Scenes/alabaster.tscn, icor.tscn (hand edit: unit.py has no
  tag edit for an existing unit). Rule: a unit bearing a side's tag (its name lowercased) starts SWORN with each unit of that side or
  bearing the tag. Generic: any future champion joins by carrying the tag.
- Use: `Command.cha_for(u)` + `bond(leader or keeper, u)` (so slots, order cap, reach_for go by it; basis() already shows
  "+N for this ally"); `AI._make_way` step-aside check `bonus: bonds.mod(o, u)`.
- Seen: unit card note, one line per bond of a rung or more either way ("Gets on with X." .. "Can't stand X.", Bonds.BOND_WORDS) the
  player's leader makes out: an easy wis check, not rolled (HUD draws every frame; a roll there would move the rng): its
  `Battle.odds` against a number hashed from viewer + pair. The pair itself always sees.
- Kept: `Game.bonds` ("i:j" roster indices -> bond), written on every change between fielded roster units, loaded in
  `_field_party`, in Save pack/unpack, cleared by Game.reset.

## Calls (for questions)
1. "Faction tag Lancin/Nemes": no such tags existed; added `lancin`/`nemes` tags (user's words, no ??) on Alabaster/Icor only; plain
   faction members don't bond with each other at start. In the meadows both champions are Lancin: Icor's `nemes` bonds nothing there.
2. Negative bond penalises coordination always; the wis check only gates whether the player sees it (card line).
3. Bond bonus goes into cha_for (slots, order cap, reach for that ally), either way, whole rungs (+-4 max). Ally cap/party size untouched.
4. Group AI back-to-back and Synergy not touched (cheapest seams were Command and Assault's step aside).
5. Assist = any for_allies skill on an ally (buffs count); "covering blow" folded into takedown sharing (who hurt the foe).
6. A "block that prevents death" not counted (no cheap signal); heal from <=25% HP and being brought back count as saving a life.
7. Sworn and leader starts are floors (never lower a kept bond); starts only at battle start (late summons/spawns start at 0).
8. Seen line shows enemy pairs' bonds too, under the viewer's name for them (HUD._name).
9. Test.stage() clears bonds (a fresh staged fight): Alabaster's sworn +2 otherwise changes every staged command test.
10. Roster keys by index: an entry dropped on load (missing class) shifts later indices' bonds.

## Hook for Grievance (card G)
`Battle.bonds.dampen(a, b, amount, rounds)`: temporary change counted in of()/mod()/seen() for rounds x sides, then lapses; bond itself
untouched. For a lasting change use `add(a, b, n)` (negative n skips FOMENT).

## Tests
- `Tests/bonds_test.gd` (3 tests, 21 checks): growth table per event kind; start (museum Alabaster/Icor, leader); coordination
  (+2/-1 cha_for, slots) and the card's wis check.
- Changed: `Tests/test.gd` stage() clears bonds; `command_test.test_slots` sets Alabaster's sworn bond aside (rule unchanged otherwise).
- Mutations (each failed, reverted): M1 ADJ_X->1 (1 fail), M2 Command.bond 0 (2), M3 no SWORN (2), M4 wis check always passes (1),
  M5 times() 1 (1), M6 no foment (2).
- Suite 12169 checks, 0 failed (1128 tests) (12148 before + 21). skill/unit/mechanic check ok; launch log: only "8 resources still in use".

## F-items
- Emotes/pop-ups for bond changes (card says "hints through emotes"); none built.
- Bond on the Character Sheet / Party screen; screenshot of the card line not taken.
- Group AI / Synergy reading bonds; a "block that saved a life" event.
