# w86-ai-follow: three AI follow-ups (?815, ?816, ?818)

Cards (`docs/queue.md`): w80-reflex-foresight, w80-tether-ai, w80-death-replies.

## As built
1. **Reflex foresight (?816).** `Behaviour.breaks(c)` (new hook, default 0): the chance a landing concentrates-breaks its target (`Battle.interrupt()`); `jam.gd` (1, or its contest's odds), `save_status.gd` (a `helpless` status landing: 1 - the target's save odds: Stun). `reflex.gd` `foils()` on the `&"cast"` moment: `answer()` non-null, caster in the holder's reach (`in_reach`), reserve pays the AP (`reserve()`), then `CAST_FOIL` x best `breaks()` of its leftmost skill. `AI._moments()` adds `&"cast"` for a `magical` skill, so `_foiled()` (used by `_pick()`) discounts the blow; nothing new is asked unless a reaction is read.
2. **Tether price (?818).** `Behaviour.tethered(c)` (new hook, default 0): bodies' worth its cast loses to Dazed. `summon_per_rank.gd` answers `Tether.lost()` (k kept bodies, level read from the scene, summoner's rank): `ai_loss` (0.5, `TetherTuning`) x steps/max_steps for every body in hand after, less before. `AI._summon()` subtracts `tethered x BODY`. `bodies()` now calls `kept()`.
3. **Death replies (?815).** `CertainDeath.walk_loss()`/`stay_loss()` add `Battle.ticking(u)` (bleeds not put on this turn, and poison: HP due as its turn ends) and `replies(u, tile)` = the planner's own estimate `Exposure.at(Exposure.foes(...), tile, 1).damage` (the AI's `_blow()` per foe it has located), only for a unit that plans replies (`Anticipation.depth(u) > 0`: int mod), reads only of units within `RiskTuning.reply_seen` (10) tiles of the tile (a perf prefilter; Exposure's reach+walk is the real gate).

## Calls
- [T0] `CAST_FOIL` 0.7 (reflex.gd), `ai_loss` 0.5 (TetherTuning; 0.7 made rank I Skeleton (net 2.5) unraised and broke `test_ai_raises_host`), `reply_seen` 10 (RiskTuning).
- [T1] New hooks `breaks()` and `tethered()` on Behaviour (default 0, like `foils()`/`bodies()`), not Skill fields: the AI asks the behaviour, no per-skill branch.
- [T1] Reflex foils only a skill that breaks concentration (Jam, Stun); a Strike-leftmost holder foils nothing (its answer doesn't stop the cast).
- [T1] Only `_pick()` (single-target blows) weighs it; area/tile casts (`_blast`, `_lay`) don't call `_foiled()` today either (20/80).
- [T1] Tether: new bodies' level from the scene root's `level` (pool: its first unit); Theseus (a Monster) reads level 1 per body: its price stays crude.
- [T1] Replies use the unit's int-gated planner (Anticipation.depth), so a dull unit still fears only the ground: the belief stays "its own".
- [T1] Doomed-anyway: a bleed fatal wherever it stands also gates walks (loss includes the tick on both); a flee to a tile out of foes' reach loses the replies, so fleeing still works. Not exempted (no worse-than-staying rule), logged for review.
- [T2][taste] `lost()` counts the Dazed a new summon adds to bodies already in hand (the held ones), since the tether deepens them all.
- No [T3].

## Tests (one per card, mutation spot-checked; each fails the named check)
- `reflex_test.test_ai_weighs_it`: no `cast` moment; foils ignores breaks (Strike leftmost); ignores reserve; ignores reach; Stun's `breaks()` zeroed.
- `summon_test.test_ai_prices_tether`: price ignores tether (casts at four held); `lost()` ignores bears; `lost()` drops the held term.
- `risk_death_test.test_replies_and_wounds`: no ticking; no replies (stay); no replies (walk); no depth gate; a fresh bleed counted. (The `reply_seen` prefilter has no behaviour of its own: Exposure gates by reach, so no test.)
- Changed existing: none (`ai_loss` tuned so `test_ai_raises_host` stands).

## Results
- Suite: 15993 checks, 0 failed (1547 tests). skill.py / mechanic.py check ok; launch log only the known "11 resources still in use".
- Digests: busy_fight 10 n=3 1735063056 -> 1735063056 (unmoved); combat (`-- combat`, 8 battles) 1270791699 -> 94031950 (moved: units now balk at walks into believed replies, 15-24 turns against 14-22; the card's point).
- Timing (busy_fight 10 n=3, 3 interleaved pairs, unit turn mean/p95 ms): base 28.9/63.5, 28.8/63.5, 27.7/61.3; after 28.9/63.8, 27.9/61.9, 27.8/62.4. Noise.
