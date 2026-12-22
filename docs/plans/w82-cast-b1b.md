# w82-cast-b1b: cast rework Stage B, part 1b (review-cast-composition.md Stage B points 1-2; follows w82-cast-b.md)

Goal: the rest of the one-off `_cast` branches and legacy plan steps become behaviours (moments/act, w82-cast-b.md's mechanism);
each one-skill `Skill.gd` field goes as its skill moves. Seeded digests unchanged; one commit per fold with its rule's test.

## Check per fold
`S/w82b/dg.sh <n>`: combat digest (combat_test), busy_fight 15v15 n=2 rounds=8 DIGEST + mean unit turn, `S/w82/snap.gd` skill
snapshot diffed against base. Then the rule's test, a mutation, `skill.py check`, `mechanic.py check`.

## Baseline (base 6188fe22)
- `_cast` 256 lines, `plan_landing` 54, `_apply_legacy` 54; Skill.gd `@export var` 99 (FLAG_CEILING 99).
- Suite 15882 checks / 0 failed (1524 tests). combat digest 1964445086; busy_fight DIGEST 3158950425, mean unit turn 30.3 ms.

## Folds
1. Smite: `god_tag`, `carry` -> `Behaviours/god_rider.gd` (`carry` export). New hooks: `blow_tags(caster)` (Battle.hit_tags() adds
   them: the god's tag), `carries(ri)` (`Skill.carry_of(ri)`: blow_of, the drain line, Urlo's describe), `aids(u)` (a hostile skill
   usable on u's allies: Eros's `mends`; _cast's target gate). The Eros heal is `whole()` on an ally + apply() (god heal, then
   Lovely Caster, as the old inline path); the god's hit is an act at the new moment `struck` (after the Blow and Starblade's refill,
   before `dealt`: the old `smite` step's place). `Battle._smite()` gone (smite_test calls the god's Smite directly). impact() &""
   (riding its damage: derived impact unchanged). Digests unchanged; mean 29.2 ms; snapshot identical. Mutations: act off ->
   test_sol, test_urlo, test_drael fail; apply off -> test_eros fails.
2. Coalescing: `engulfs`, `mist_only` -> `Behaviours/engulf.gd` (`mist_only` export). New hooks: `vies(c, o)` (its own contest on a
   foe before the skill's check and roll; the old engulf block is now a loop over behaviours: contest, near miss, miss, `won(c)`),
   `won(c)` (the engulf), `mist_form()` (`Skill.mist_only()`: Battle's two mist gates, AI's Undine path, sweep). Digests unchanged;
   mean 30.3 ms. Snapshot: Coalescing's gist phrase order only ("holding it in place and engulfing it"). Mutations: won() off ->
   5 fail (undine, water, fireball near-miss); mist_form false -> undine test_coalescing fails. Urlo/engulf describe guard a
   null skill (sweep's describe(rank) has none).
3. Brainfog: `disables` -> `Behaviours/disable.gd` (`Battle.fogged()` moved in). New hooks: `disables()` (`Skill.disables()`: AI's
   _held/value, serves() offensive, forced_test), `save_bonus(caster, t, ri)` (skill_opts' their_bonus, summed over behaviours),
   `prevails(c, req)` (the save failed, before the attack roll and the hit's reactions: the old fog loop's place). The slots at stake
   are read in `vies()` (returns null), where `fog` was taken, before the save (luck spent on the roll can't shift it). Digests
   unchanged; mean 32.5 ms (noise; see timing). Snapshot: the save line loses "+ the ranks of the skills it would lose"; the disable
   line gains "Its save adds the ranks of the skills it would lose". Mutations: prevails off -> 4 fail (brainfog); save_bonus 0 ->
   test_pillars fails only with the new direct check (the old range check let it pass: strengthened).
4. Hide family (hide, disguise_self, clever_disguise, invisibility, vanishing_act): `investigated` -> `Behaviours/investigated.gd`
   (5 skills, one behaviour). `investigated()` hook / `Skill.investigated()` (Battle's contact and word lookers, HUD _seen, AI
   _support). The eyes are read at the plan's first ask (moments(), before its effects hide it); the guise roll + looks are an act at
   `effects` (the old legacy step's place). AI._self_buff's `not s.investigated` dropped: the behaviour doesn't spread(), so
   behaviours.all(spreads) already excludes them. Digests unchanged. Snapshot: Disguise Self's gist phrase order only.
   Timing A/B, interleaved, base worktree vs this: 31.4 vs 31.3 / 31.2 ms (earlier 33-34 ms runs were machine noise; both sides
   read 31 when run back to back).
5. Drown's drag: `SkillCheck.drags_to` -> `Behaviours/drag.gd` (`to` export; a SkillCheck field, so no Skill.gd count change). Uses
   `vies()`/`won()` plus new `lost(c)` (its foe loses cover too), `drags()` (`Skill.drags()`: AI, SkillTerms via impact()), `unpaid()`
   (reads taken before payment, merged into the Cast's bag: the spot while the walk is unspent) and `fits()` (no spot: refused before
   paying, HUD says "Nowhere to drag it"). A Contest with no rolls from vies() = can't be tried (spent, nothing lands): the old
   post-swap no-spot path. `Battle.drag_spot_to(caster, tag, t)` beside drag_spot(). combat digest moved first (4256320326):
   bisected to the spot being read after payment (less AP, a shorter walk); `unpaid()` restores it: 1964445086. busy_fight unchanged,
   mean 29.5 ms. Snapshot identical. Mutation: won() off -> 4 lure_test checks fail.
6. (T1, host-approved) AI casting Coordinate as a defensive self-buff: `AI._self_buff()` now asks `behaviours.is_empty()` (effects and
   nothing else), so Coordinate (link) is no self-buff; `Behaviour.spreads()` (kept in part 1 only to hold this) is gone. combat
   digest unchanged; busy_fight DIGEST 3158950425 -> 2238026440 (the value part 1 bisected to this same change), OUTCOME ok;
   coordinate_test / forced_test.test_aura_and_coordinate_drive still pass.

## Checkpoint (end of part 1b)
- `_cast` 256 -> 234 lines, `plan_landing` 54 -> 49, `_apply_legacy` 54 -> 41. Battle.gd lost `_smite`, `fogged`, the Eros path,
  the engulf, drag and fog blocks (one vies loop + one prevails loop now).
- Skill.gd fields 99 -> 93 (god_tag, carry, engulfs, mist_only, disables, investigated); SkillCheck.drags_to gone too.
  FLAG_CEILING 99 -> 93.
- Suite 15915 / 0 failed (1524 tests; start 15882: +33 is brainfog's direct check and sweep/describe lines); soak 16091 / 0;
  reverse 15915 / 0. Launch: only the known line. combat 1964445086 throughout; busy_fight 3158950425 through fold 5, 2238026440 after 6.
- Timing: interleaved A/B base vs branch 31.4 / 31.3 ms mean unit turn; final 29.3 ms.

## Next
- Effect-stat steps `irradiate`, `breathless` (Irradiate, Breathtaking passives) and `refill` (Starblade: Item.refills), `lovely`:
  caster-passive parts of the plan. Needs `_moments()` to take the caster's passive hooks (Unit.hooks(): [behaviour, rank]) with an
  Act.rank, and the two Effect stats to become passive behaviours (Effect.gd lists, WordsTuning phrases, mechanic.py). Not started.
- Strike chain (`chain`, `_chain`'s stats -> one Strike rider on `Volley`, Stage B point 2): not started.
- Brainfog/Smite/engulf texts: folded lines now sit after effect lines (T2, as part 1).

## Calls
- [T2][taste] Coalescing's gist now reads "holding it in place and engulfing it" (folded phrases come last, as in part 1).
- [T2][taste] Brainfog's save-bonus clause moved from the save line into the disable line (behaviour text stays in its behaviour).
- [T1] Brainfog's stake read in vies() (a contest hook returning none) keeps its exact place before the save; a dedicated hook
  would be one more for one skill.
- [T1] `vies()`/`won()` are shaped for any pre-landing contest (the drag next), not engulf-only.
- [T1] A drag's spot stays read before payment (as it was; post-payment would be a rule change that moved the digest); after a
  reaction swap it's read anew, as before.
- [T0] `drag`, `lost`, `drags()`, `unpaid`, `drag_spot_to`, `investigated` (behaviour, hook, Skill method), `disable`, `disables()`, `save_bonus`, `prevails`, `engulf`, `vies`, `won`, `mist_form`, `mist_only()`, `god_rider`, `blow_tags`, `carries`, `aids`, `carry_of`, moment `struck`: code names, no ` ??`.
- [T1] `carry` stays a generic drain rule (Skill.carry_of() sums behaviours' carries()), not Smite-only code: any later rider can
  add carry to an energy drain.
- [T1] The Eros heal reads the caster's own rank (`caster.rank(skill)`), not Cast.rank (which adds a friend's boon), as before.
