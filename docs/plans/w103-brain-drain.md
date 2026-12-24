# w103-brain-drain (card w100-brain-drain-worth, ?906)

Goal: Brain Drain's AI worth from what forgetting would really take from the foe's side (Behaviour.foresee() `worth`, as ?412), so it is cast when it matters.

## Hard requirements / facts
- Rank-I effect unchanged (design call). Numbers T0, reading T1.
- Brain Drain = save_status.gd (generic) + Effects/forgotten.tres (stat forgotten, tag memories via Effect.TITLE_TERMS).
- Forgetting (Battle._on_forgetting): u loses noticed[u] (recon levels it learned on units/tiles), recalls (Memories lessons); side stores MEMORIES (explored, sightings, sighted_when) only when every other living member is already forgotten (F132).
- Today the AI reads it as `harms` (fail odds x rank harm-turns, AI._debuff()): score 0.36, never cast.
- foresee() results are summed over behaviours (Battle._foresee()); AI.score adds `worth` into value (x p, chance).
- Measure: Tests/sims/duel.gd (add fog=), skill_use.gd, busy_fight DIGEST/timing.

## Plan
1. Battle.forget_worth(by, u): what u forgetting now takes from by's foes' view of by's side, priced by AiTuning knobs.
2. save_status.foresee (off-landing): worth = fail odds x Battle.status_worth(...) for a status bearing the memories tag (generic: any forgetting status).
3. duel.gd fog= option. Measure before/after.
4. One test of the worth seam + mutation.

## Calls
- [T1] The worth is a generic seam, not a Brain Drain branch: `Battle.status_worth(by, t, e)` (match on the status's stat; -1 = no reckoning) next to `_on_forgetting`, read by save_status.gd's off-landing foresee; `forgotten` -> `Battle.forget_worth()`. Any later source of the forgotten stat is valued the same; another status with a countable loss joins the match.
- [T1] Reading of "what forgetting takes": (a) each ally of the caster the foe makes out only through its own noticed[t] recon (re-read with it set aside); (b) only when every other living member of its side is already forgetting (F132), each ally in its side's sightings that none of the side makes out now. explored, recalls (Memories lessons) and Unit.noticed tiles left out (not what the foe fights with; cheap to add).
- [T1] Where status_worth reckons, it replaces the generic harm-turns (`harms`, AI._debuff()) rather than adding to it: forgetting does not blunt the foe's turn (w27 dropped its cc tag for that reason), so in a fight where all see all it is worth 0 (it was 0.36).
- [T0] AiTuning.forget_seen 2.0, forget_sighting 2.0 HP a turn, x fail odds x rank (save_status's turns, as harms). Guesses near Paranoia's AMBUSH 1.5.
- [T0] duel.gd fog=N: N foliage/tall grass tiles seeded over x 0..12, nobody sighted at start (the never-cast plan's scratch variant, now an option).
- Test changed: ai_tactics_test.test_a_debuff_is_priced_as_a_blow used Brain Drain as its harm fixture; the harm-knob check now uses Humble (same rule), the "Brain Drain beats a blow that hardly lands" check gave way to the new rule's test.

## Done
- a858f43f: Battle.status_worth/forget_worth, AiTuning knobs, save_status foresee, test ai_tactics_test.test_forgetting_is_worth_what_it_takes, duel.gd fog=.
- Mutations: side rule removed (last := true) -> 2 fails; save_status back to harms only -> 2 fails. Reverted.
- Suite start (base + my duel.gd before its fix): 16916 checks, 2 failed: forge_editor_test (sibling, load-flaky), tooling_test.test_sims_load (my duel.gd `r` clash, fixed).

## Next
