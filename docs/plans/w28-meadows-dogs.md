# w28-meadows-dogs (card 11, F127)
Goal: Meadows dog packs (2-6 by difficulty), tags demon+dark, temper `opportunist`, grants Curious persona+trickery (non-stacking), long-term memory (Memory.gd, Unit.memories).
## Design / calls
- Opportunist = Bio temper (`opportunist`), NOT the existing siren skill Skills/opportunist.tres (same name; reaction trait). Skill names stay unique; collision noted for the user.
- AI._opportunist: strike when a blow is worth >= bar (KILL x (1-aggr)); dash+strike on a likely kill (score >= KILL) when <= allowed others can reach it (floor(aggr x RISK)); else keep just beyond foes' reach (walk+1); at aggr 1 falls through to the aggressive-ish default turn. aggr = min(START + GROW x turns_lived, 1).
- Params in Bio.OPPORTUNIST (start .25, grow .1/turn, risk 3); ranks scale via STEPS.
- Grant: Bio.GRANTS {opportunist: {persona 1, trickery 1}} read by Unit.stat as max(), so never stacks; dog shows_vibe Curious.
- Memory: Memory.gd statics; Unit.memories one Array[Dictionary] {who, sign, settled}; Memory.SLOTS (-1 unlimited) is the single cap card 13 changes. Lessons are pending until the unit rests (Battle turn end, activity rest) then settle. Known trick (same who or same sign): doubt() eased 1 rung (Difficulty.shifted measured at rank = lie), Perception.trickery defeated +1.
- Formation: least/most counts; pack formation 4 dogs, 2..6.
## Done
- Built as designed: Bio (temper, OPPORTUNIST, GRANTS/GRANT_STATS, boldness, granted), Unit (turns_lived, memories, stat grant), Memories.gd, AI._opportunist, Battle (doubt eases+learns, turn end ages/settles), Perception.trickery (+1 defeated if familiar), Formation least/most, Scenes/meadows_dog.tscn (unit.py; name "Meadows Dog" user's words, no ??), Formations/dog_pack.tres ("A pack of Meadows Dogs ??"), in meadows.tscn.
- Calls: start boldness .25, +.1/turn, risk 3 (allowed others = floor(bold x 3)); bar KILL x (1-bold); memory unlimited (SLOTS -1); ease 1 rung measured on `difficult` at the lie's rank; lesson dedup by sign, names listed; signature = vibe + shows_tags + "hides"; Demon/Dark as tags only; dog = old Dog stats; dog pack weight 1.0, 4 dogs scaled 2..6 (d .5/1/1.5).
- Tests: Tests/opportunist_test.gd (4 tests; mutation checked: EASIER 0 and AI hook off both fail); lure_test.test_stall_lifts clears memories each turn (a won doubt now teaches the next).
- Undone: no HUD display of memories; hider-strategy memory only via trickery signature (concealment terrain strategies not keyed by tile); the existing siren skill Skills/opportunist.tres shares the name (reaction trait), unaddressed.
