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

## Done

## Next
