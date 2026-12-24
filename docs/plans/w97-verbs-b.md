# w97-verbs-b: L4 part 2 - Channel and grip flag groups -> behaviours (docs/plans/forges.md section 2 L4, section 7)

## Hard requirements and facts (one line each)
- R11 composable atomic configurable parts; R31 forge output passes Util checks. The user: "make gambeson composable at all levels".
- Skill.gd `channel`, `strike_ap`, `strike_cost`, `blast` go to `Behaviours/channel.gd` (exports `strike_ap`, `strike_cost`, `blast`; `channel` was a bare switch: the behaviour's presence).
- Skill.gd `grapples`, `drowns` go to `Behaviours/grip.gd` (export `drowns`; `grapples` was a bare switch: presence).
- `dice_per_rank` stays on Skill (Metea's tier dice and grip's drowning dice both read it); the now-empty Channel export group went.
- Skills migrated with `skill.py fold`: metea (channel), drown, coalescing (grip, drowns 1d12), hitch (grip).
- Base d05c2fb6: Skill.gd `@export var` 90 (FLAG_CEILING 90) -> 84 (FLAG_CEILING 84).
- Base suite 16770 checks / 0 failed (1676 tests). Base combat digest (soak combat_test) 1155142943. ai_sim base 27 SIM lines (S/w97vb/aisim-base.txt, via sweep.sh KILL "5.0", its current value).
- Exhaustion.gd had no read of the six fields (only a comment naming Unit.strike_ap()); nothing to move there.

## Hooks
- Metea's strike: `channel.cast_at()` (w95's hook) calls `Battle.detonate(caster, skill, cell, radius)` (was `_detonate()`, now public, radius handed in by the behaviour: `channel.radius(u, s)`, which AI._channel reads too).
- New `Cast.refused`: a cast_at() that took the cast but couldn't do it (strike out of the channel's reach, or unpaid) - `_cast_at` returns `not taking.refused`, as the old early `return _detonate()` returned false.
- Channel begun: `channel.apply_at()` -> `Battle.begin_channel()` through the one `_land()` path (was a branch instead of landing).
- Drowning: new `Behaviour.gripping(b, u, by, a)` run by `Battle._grip()` each turn end the hold lasts; grip.gd drowns there. Same rolls, same order.
- `Skill.holds()` = has grip; new `Skill.channels()` = has channel (Situation, AI, HUD, target()).

## Calls
- [T1] `Cast.refused` rather than a Variant return from cast_at(): one generic flag any takeover can set; Rift's true-and-done is untouched.
- [T1] The channel's start lands through apply_at() like every tile verb (w95's call): a forged skill can channel and drop a zone at once.
- [T1] channel.tile_target() is `tile` (not `area`): `area` would put Metea in AI._blast's area-skill path and change the sim; Skill.target() still says area for a channel through `channels()`.
- [T1] `gripping()` hook (added to ContentCheck.DOES, one word, outside this card's file list) rather than Battle reading grip.drowns: the drowning rule sits in the behaviour with its describe, and Hitch's bare grip has a hook so the "does nothing" checks pass.
- [T1] Gist: the field phrases ("holding it", "detonating at will") and keys (cc, magic_damage) moved to the behaviours' gist_parts(); Gist.FIELD_KEYS went (empty).
- [T1] channel.gd and grip.gd say `foresees()` false (Behaviour's default is true): with it true, Drown joined AI._line_up()'s skills, its planning moves reordered `Battle.units` and the soak digest moved (1155142943 -> 2797412216, seed 3's Siren acting after Villager4). Found by diffing per-seed AI logs (S/w97vb/logs.gd).
- [T2][taste] grip's gist phrase: "holding it" for a bare grip (Hitch, as the old `grapples` said), "drowning it" with drowns. Hitch's behaviours are [grip, contest_rider] so its phrase order is unchanged.
- [T0] builders_test's Vector2i "pair" field: `drowns` gone from Skill, now `effect.dice` (rule unchanged).
- [T0] Assets/content/known_tags.json regenerated (`grapples` literal gone, `grip` in).

## As built
- Commits: 80a262c0 (fold, hooks, tests, ceiling), plan commit.
- Combat digest (soak combat_test): 1155142943 before and after. ai_sim (sweep.sh KILL "5.0"): 27 SIM lines, identical, tether lines included (a pre-existing `fresh` on Nil script error prints in both).
- Suite: 16770 checks / 0 failed (1676 tests) before; 16781 / 0 failed (1676 tests) after (sweep's every-behaviour checks on the two new scripts).
- Skill snapshot (S/w97vb/snap.gd: price, AP, terms, gist, description r1-3; lines sorted): only Drown's gist, "Hinders an adjacent enemy, holding it in place." -> "..., holding it in place and drowning it." (grip's phrase; the old `drowns` had none). Terms and descriptions identical.
- Tests changed (rule unchanged, reads moved): astral_test (strike cost via `behaviour(&"channel")`), water_test (`behaviour(&"grip").drowns`), poach_test (a channel behaviour, not `s.channel`), builders_test (pair field `effect.dice`), check_test (Hitch's contest_rider by name, not `behaviours[0]`).
- Launch log: only "11 resources still in use at exit".

## Mutation spot-checks (S/w97vb/mut.py, in a copy)
- channel.cast_at ignores a failed strike (refused never set): astral 1 failed.
- channel.cast_at never strikes: astral, exhaustion 6 failed.
- channel.apply_at begins no channel: astral failed.
- grip.gripping drowns no one: water 3 failed.
- Skill.holds() false: water, hitch 8 failed.
- Unit.strike_ap() 0: exhaustion 4 failed.
- grip.foresees() true (as found): soak digest moves.

## Undone
- Util/tres.py FLOATS still lists `blast`, `strike_ap` (Terrain.blast still uses it; not this card's file).
