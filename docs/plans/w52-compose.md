# w52-compose (track G, wave 52)

Card: 10 lifts (primed boost, smite hook, fury tally, once_a_turn, Prep.s, describe bridges, pack flank, busy_fight knob, wolf art, flow round 2). Words: docs/agents/answers-2026-12-12b.md.
Baseline 14812 checks, 0 failed (1338 tests) on 4af23fd.

## Calls
(see below, appended per step)

## Done
(none yet)

## Next
1 primed, 2 smite, 3 tally, 4 once_a_turn, 5 Prep.s, 6 describe, 7 flank, 8 busy_fight, 9 wolf art, 10 flow

### 1 primed boost (done)
Calls: stat `prime` (passive: waiting a turn out; its Effect.tags say which skills) replaces `chant`; stat `primed` + Effects/primed.tres "Primed ??" is the status Unit.prime(tags, gains) puts on (lasting, one Effect copy per tag set; Applied.rank = gains left, Applied.scale 0 = boost spent). `Unit.primed(s)` (rank lift, read straight off `timed`: stat() would recurse through rank()), `spend_primed(s)` (any skill whose tags match; was warlock-only), `unprime()` (interrupt; still says &"chant"), `effects_of(stat)`. Gains: a primed status adds one per gain to a patron reserve whose `only` shares a tag with it (empty tags: any). Chant.tres: stat prime, tags [warlock]. Side effect: the status now shows on the unit like any other (name "Primed ??") - an improvement over the invisible flag. `Battle._chant` -> `_prime` (chanted signal kept).
Tests: hogel_test chant checks use primed()/timed; jam_test primes by call; +hogel.test_primed_any_tag (fire passive). Mutation: primes only warlock tags -> 3 fail.

### 2 smite hook (done)
`Smite` resource (Scripts/Smite.gd: hit(), heal(), describe(), `mends`), one script per god in Gods/smites/, on `God.smite`; Battle._smite() is the dispatch (tests call it), Eros's heal moved into its Smite (mends = true in the .tres), Skill.describe loops God.all(). Garbulon has a tag but no smite (as before). Call: the description lists gods alphabetically now (Drael, Eros, Luun, Ramut, Sol, Urlo, Vetruvis), text otherwise identical (dump of every skill/behaviour text at r1-4 diffed: order only). Mutation: Luun threshold 0 -> smite_test fails. Existing smite_test unchanged.

### 3 fury tally (done)
`Unit.fury_acts` -> `tally[Unit.FURY]` (const key; cleared by refresh() with the rest of tally). HUD.gd: the one read (line 4671 in this tree, not 4562) is the only HUD edit. helpless_test sets tally[Unit.FURY]; passes unchanged otherwise.

### 4 once_a_turn (done)
`Battle.once_a_turn(u, key, take := false)`: true if u has yet to do key this turn (turns_begun); take marks it. Store: Battle._once ([unit, key] -> turns_begun), not unit meta. Pack Hunt reads/marks it (HUNTED is now just the key). pack_hunt_test.test_ai_opens marks via once_a_turn instead of set_meta. Mutation: always free -> pack tests fail.

### 5 Prep.s (done)
27 sites in Unit, Item, Effect, Battle, Downed, Skill, SkillTree, SkillDetail (+3 in my own new Effect text). Left for U (their files): HUD.gd (19), SkillSlot.gd (1). Left as is: Effect.gd:544 (`amount < 1.0`), Skill.gd:799 ("check"/"checks" word), imbue.gd (a different shape). Call: Prep.s now compares with is_equal_approx(float(n), 1.0) (the old float sites used it; a count 1 still ""): one-line edit in Prep.gd. Dump of every skill/behaviour text at r1-4 identical.

### 6 describe bridges (done)
Dropped the `describe(rank)` bridge from Illusion, DangerZone, Hazard, Projection, SlamJam, Request, Theseus (-28 lines): their chain (summon_per_rank) has only describe_as(), so the base Behaviour.describe() reaches the child's. Jam's own text moved to `describe_as(_c)` so SlamJam inherits the base bridge. Dump of every skill/behaviour text at r1-4 identical.

### 7 pack flanking (done)
`Battle.closing(u, s, foe, n, pull := 0.0)`: among the tiles that first bring the foe into reach (still the shortest walk), nearest less `pull` x edge (rear 1, flank 0.5, front 0 by `foe.side_of(c)`, so facing); `close_in()` passes `PackTuning.flank` (new knob, default 1.0 = a backstab tile beats a front one a tile nearer; 0 = old nearest). Call: default on (it is the card's ask), and only among equal-length walks: it never makes a packmate walk further, and a follower already in reach does not reposition (free_strike only asks "reaches"). Test: pack_hunt_test.test_flank (+1 test); mutation: pull ignored -> fails. Foe with no facing (facing zero): every tile front, so no change (test_close_in unchanged).

### 8 busy_fight (done)
Tests/sims/busy_fight.gd: the TRANSITION const is gone; it reads HudTuning.current().transition (the only mirrored timing knob; SHOWN/STEP mirror Overlay consts, not tuning). Ran the sim (15, rounds=2): compiles and runs.

### 9 wolf art (done)
Units/WolfAlpha-ai.png (32x32: the Wolf's art scaled 1.3x, darker grey, amber eyes) and Units/WolfPup-ai.png (16x20, hand-drawn short-legged pup, tan), both drawn with Util/paperdoll.shade + icon.save (script kept in the host scratchpad, wolf_art2.py; no Util change); Scenes/wolf_alpha.tscn and wolf_pup.tscn look them up; Wolf.png stays for the Wolf and the Ranger's pet. `-ai` per docs/sprite-design.md (nicks already end ??). No pose frames (no Util/anim.py poses: the units have one sprite as before). Not visually checked in a battle, only the 8x previews.

### 10 flow round 2 (done: findings)
Appended "Round 2" to docs/plans/w50-battle-flow.md: no further cheap non-HUD win; four findings (forecast ignores the flank tile, a can_act(side) predicate, the simultaneous-allies design note, what w52 built). Nothing built beyond items 1-9 for this item.
