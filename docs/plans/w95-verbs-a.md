# w95-verbs-a: L4 part 1 - Trap and Rift flag groups -> behaviours (docs/plans/forges.md section 2 L4, section 7)

## Hard requirements and facts (one line each)
- R11 composable atomic configurable parts; R31 forge output passes Util checks. The user: "make gambeson composable at all levels".
- Skill.gd `lays: Terrain` (Trap group) and `rifts: bool` go; `Behaviours/trap.gd` (`@export var trap: Terrain`) and `rift.gd` (no exports: `rifts` was a bare switch) take them.
- Only two skills set them: Skills/snare.tres (lays), Skills/rift.tres (rifts). Migrated with `skill.py fold`.
- Every read went through the behaviours: AI (_lay, _leaves), Battle (_cast_at, lay, end_channel), Gist, HUD (why_not, _tell_used), Overlay, SkillTerms, Skill (on_tile, markup).
- Base e1dff886: Skill.gd `@export var` 92 (FLAG_CEILING 92) -> 90 (FLAG_CEILING 90). Suite at base 16406 checks / 0 failed (1636 tests; S/base-w94wire.log, same commit).
- Base combat digest (soak combat_test) 1155142943. ai_sim base: S/w95a-aisim-base.log (a pre-existing `grudge.tres` load error in `grudge`, on main too).
- Skill snapshot (S/w82/snap.gd: price, AP, terms, gist, description r1-3): only Snare's channel name `lays` -> `trap`, and Rift's line (below).
- ContentCheck.gd DOES (w94-wire's file) lacks `cast_at`/`unchanneled`; both behaviours also have `apply_at`, so skill.py's "does nothing" check passes untouched.

## Hooks (Scripts/Behaviour.gd)
- `cast_at(c, cell) -> bool`: asked first on the tile path (Battle._cast_at), before reach, price and fits_at(); true = it took the cast over (nothing paid, apply_at() not run). Rift: used again while channeled, `end_channel()`. Part 2's Metea detonate fits here.
- `unchanneled(b, holder)`: Battle.end_channel() tells the channel's skill's behaviours (recast, interrupt, skill lost, a new channel). Rift: `close_rift()`.
- `Cast.held` (default true): Alt-click's unchanneled Rift reaches apply_at() through the Cast.
- Placing: trap.fits_at (no unit, no trap), rift.fits_at (Battle.can_rift, the skill found among the caster's actives as star_place does). Landing: apply_at (trap: Battle.lay(u, skill, c, plan); rift: open_rift). AI ground worth: trap.leaves().

## Calls
- [T1] Landing goes through `apply_at()` (Battle's one `_land()`), not a `cast_at()` that returns handled after payment: every behaviour on a skill still lands, so a forged skill can lay a trap and drop a zone at once (composable); `cast_at()` is the pre-cast takeover the brief asks for, which is what the old Rift recast branch and Metea's detonate branch (part 2) are.
- [T1] `unchanneled()` hook instead of `end_channel()` reading `rifts`: a channel's end is an event any behaviour may answer.
- [T1] AI._lay: a leaving skill with no footprint covers its own tile (the trap's old `[at]`); every other leaver has a footprint, so nothing else moves.
- [T2][taste] Snare's SkillTerms channel entry reads `trap` (was the field name `lays`); Rift's stays `domain`.
- [T1] sweep_test.test_describes_as caught that Rift's rank impact stops at III (Battle.rift_difficulty() clamps at 1.5): at rank 3 a ρ↑ changed nothing it said. Its line now names the rank it reads and the cap: "(difficulty by rank {r:III}, at most III; ...)". The test is unchanged. *Ranks IV-V of Rift add nothing (max_rank 5): a balance reading for later, not changed.*
- [T1] A bare trap.gd (no Terrain) says "Sets a trap" (sweep's every-behaviour describe check).
- [T1] Optional Overlay item done: an area skill previews through its behaviours' `levels()` (zone, layer: their Pattern), falling back to Battle.zone_levels(); a zone with its own pattern now previews right.
- [T0] Assets/content/known_tags.json regenerated (`rifts` literal gone).

## As built
- Commits: b9774330 (fold, hooks, ceiling), Overlay commit, plan/doc commit.
- Tests changed (rule unchanged, reads moved): heal_test, gods_test, turn_test (`snare.behaviour(&"trap").get(&"trap").wounds[0]`), specialist_test (`b.lay(..., plan)`).

## Mutation spot-checks
(see below, filled after the runs)
