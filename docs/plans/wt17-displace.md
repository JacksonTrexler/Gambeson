# wt17-displace (card w-displace-pure, ?967): a foresee rolls nothing

Goal: `Displace.moves()` (foresee, documented pure) called `Battle.lured()`, which rolls the song's check (Battle.rng), emits `contested`
and takes a suspicion stack off - during AI planning and every HUD forecast. Planning must predict; a real cast still rolls as before.

## Reading
- `lured()` on a suspicious foe returns false whatever the roll: the roll only works on suspicion. So the prediction needs no expected
  value: in planning, the suspicious case is `false`, no roll.
- Seam: `Unit.planning()` (?969: reading past an action's own level). The AI's turn stretch is planning; a cast's stretch and reading 0 are not.
  The HUD's forecast (`HUD._hurt()` -> `Battle.foresee()`) ran at reading 0, so it rolled too: `Battle.foresee()` now opens a read stretch,
  making every foresee through it planning wherever it is asked (HUD, AI reactions inside a cast).

## Baseline (origin/main 964b5deb)
- busy_fight 20: DIGEST 12167374, OUTCOME ok. ai_sim: 27 SIM lines (S/d17_aisim_before.log). soak: see below.
