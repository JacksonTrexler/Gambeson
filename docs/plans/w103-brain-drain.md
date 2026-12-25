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

## Results (n=60 a cell, 1 sd at 50% ~6.5 pts; A wins % / casts a fight)
| duel (3v3 warlocks) | ctrl | as-is (3a20f846) | worth (this) |
|---|---|---|---|
| open L1 | 58 / 0 | 47 / 3.3 | 57 / 0 |
| open L5 | 50 / 0 | 32 / 4.0 | 42 / 0 |
| open L10 | 42 / 0 | 35 / 5.3 | 53 / 0 |
| fog=60 L1, fog=120 L1/L5/L10 | 58, 58/50/42 | same, 0 casts | same, 0 casts |
- As-is casts lose 7 to 18 pts (open); with the honest worth it is not cast in these fights (nothing to forget: all see all; fog duels sight everyone within a turn) and holders are back at control, inside noise.
- skill_use (6 scenarios x 10 seeds): Brain Drain 185 held / 0 cast before and after; every other row identical (Strike 3478/887, Hex 295/76, Death 212/41).
- Trace (scratch print, fog scenario n=10): 246 reckonings, 238 worth 0 (side still remembers, nothing noticed), 8 on a foe side's last member, worth 4-6 HP a turn (two or three hidden allies' sightings) x fail odds: under Death/Hex, so not cast. [T1] Honest at rank I: it takes a turn of one foe's hunting; it is cast when that beats the blow (test), and a stronger rank-I effect stays a design call.
- busy_fight 10 n=3: DIGEST 1735063056 -> 1735063056; unit turn mean 27.3 -> 27.2 ms, p95 68.4 -> 60.7, max 126.2 both (OVER on both runs: pre-existing, no Brain Drain drawn).

## Next
- Suite final: 16922 checks, 0 failed (1697 tests). skill.py check ok. Nothing left on this card; a stronger rank-I effect is the design call (w-never-cast plan).
