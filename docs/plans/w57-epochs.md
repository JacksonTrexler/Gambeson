# w57-epochs (track G)

Card: cut AI turn time by the effect-cache "epoch economy", no behaviour change. Gauge: Tests/sims/busy_fight.gd DIGEST (15v15 alone 2800718563; 20v20 alone 3592098400; `15 20` together 3687007581).

## Readings
- Every outermost `Unit.begin_read()` bumps `_epoch`, which dropped each unit's `_fx` (effects), `_lend`, and the held values; ~100 bumps an AI turn, so ~94k per-unit `_gather_effects` + `_on_passives` (~33 us each) a 15v15.
- Tried first: a world counter (`Unit.dirty()`) so a stretch bumps only after a mutation. Audit (field fingerprints between stretches) found ~100 Unit/Battle fields that change between reads in an AI turn (ap, cell, bonds, noticed, suspicion, uses, ...), mutated from 25+ `timed.erase` sites, Behaviours, Battle listeners: no funnel to hook, and Battle caches (`_eyes`, `_tiles`, `_seen`) and held values (`defense`, `walk_range`, `core`...) depend on any of them. Dropped: hooking by site cannot be shown complete, and w56's one-epoch-per-act experiment changed decisions for that reason.
- Taken instead: the part that is auditable. The effect list depends on a bounded set of inputs; keep `_fx` and `_lend` across epochs while a key of those inputs is unchanged, drop the held values and every Battle cache each epoch exactly as before (so nothing but the effect list is carried).

## Design (as built)
- `Unit._fx_key()`: Slot.version (new static counter, bumped by Slot skill/rank/points/on setters only on a real change), hotbar.hash, level, skill_points, extra_slots, purchases, disabled, leaned, waived, learned/innate/_role_slots/plating hashes, respec, bio, form, six base stats, weapon_rank(), armor/trinket/wielding and their ranked(), and each timed effect's [effect, rank, strength, known_to.size()]. Worked out once a stretch (memo by `_epoch`). Cell/footing/steadied stay checked apart as before.
- `_held_fx` / `lends`: new epoch, unit not moved, key equal to `_fx_keep`/`_lend_keep` -> `_carry_fx()` (keep `all`, `by`, `on_passives`; drop the other `vals`; drop `_fx_old`; prune viewers that left). While `_filling` (bar changing inside a stretch) nothing is carried and `_fx_keep` is null.
- Oracle: `Unit.verify_fx` (test/sim flag): every carried cache is recomputed uncached and compared (`fx_stale`, prints "STALE ..."). `Tests/run.gd -- verify` fails if any; `busy_fight.gd ... verify` prints `STALE n`. Full suite with verify: 15248 checks, 0 stale (one earlier "stale lends" was my check reading a `_lend` the next `lends()` call would have cleared; moved into the carry branch of `lends()`). busy_fight 15 20 verify: STALE 0.
- Slot setters: `granted()` re-assigns `rank` each call; the setters compare first or the version would move on every read (first attempt: 99.9% key misses).

## Numbers (here, M3, 3 alternating A/B runs of `busy_fight 15 20`, base = origin tip)
- 15v15 unit turn: base mean 29.4-32.3 / p95 73.3-80.5 ; now mean 24.9-25.8 / p95 63.9-68.1 (~ -15% mean, ~ -10% p95). 20v20: base 32.6-34.5 / 72.8-76.8 ; now 27.8-29.7 / 65.1-68.0.
- Carry rate in a 15v15: 83k carries, 7k moved-resets, ~100 key misses.
- DIGEST unchanged (3687007581 for `15 20`), n unchanged.
- Not the w56 upper bound (p95 83 -> 60 with one epoch an act): the rest of that gain was decisions changing, and held values / Battle caches still go each epoch.

## Tests
- Tests/epochs_test.gd: `test_changes_between_stretches_are_seen` (a table: skill learned, switch off/on, status, status gone, disabled, item worn/off, base stat: the next stretch reads what a fresh find does, no carried cache stale) and `test_untouched_unit_keeps_its_effects` (same `all` array across stretches; HP not in the key). Listed in segments `rules`.
- Mutation checks: Slot.version out of the key -> "its switch off" fails; timed entries out of the key -> "a status" fails (both also trip the stale count); base stats out of the key and trinket out of the key pass (the base stat is read live by stat(); the trinket is still in via ranked()): the base stats are kept in the key as cheap insurance, not as a tested rule.

## Judgement calls (for questions)
1. Scope: carried only the effect list/lends, not the held values or Battle caches (a world-dirty design is unauditable, see Readings). The remaining epoch economy (phase-level stretches with suspend/resume) stays on the backlog, now smaller.
2. `Slot` gained a static `version` and setters on skill/rank/points/on (a Resource hot path: negligible).
3. `Tests/run.gd` gained a `verify` word (documented in its header).
4. Key includes the six base stats and `bio`/`form` although the audit found no effect reading them: insurance, ~1 us.
5. `SkillTerms.of(s).knobs` (global tuning) is not in the key: a tuning change mid-battle would show at the next key change, not at once (tuning changes only from the settings screen, outside AI).
