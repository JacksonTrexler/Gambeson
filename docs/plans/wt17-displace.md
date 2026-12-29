# wt17-displace (card w-displace-pure, ?967): a foresee rolls nothing

Goal: `Displace.moves()` (foresee, documented pure) called `Battle.lured()`, which rolls the song's check (Battle.rng), emits `contested`
and takes a suspicion stack off - during AI planning and every HUD forecast. Planning must predict; a real cast still rolls as before.

## Reading
- `lured()` on a suspicious foe returns false whatever the roll: the roll only works on suspicion. So the prediction needs no expected
  value: in planning, the suspicious case is `false`, no roll.
- Seam: `Unit.planning()` (?969: reading past an action's own level). The AI's turn stretch is planning; a cast's stretch and reading 0 are not.
  The HUD's forecast (`HUD._hurt()` -> `Battle.foresee()`) ran at reading 0, so it rolled too: `Battle.foresee()` now opens a read stretch,
  making every foresee through it planning wherever it is asked (HUD, AI reactions inside a cast).

## Before / after (base origin/main 964b5deb; after 7cb29cdc)
| | before | after |
|---|---|---|
| busy_fight 20 DIGEST | 12167374, OUTCOME ok | 12167374, OUTCOME ok (same: no Sing in its 12-class mix) |
| ai_sim, default seeds | 27 SIM lines | 27 SIM lines, identical (no scenario sings at a suspicious foe) |
| soak (30 seeds) | Lancin 24, Nemes 6, turns 13-26, digest 1155142943 | Lancin 27, Nemes 3, turns 14-26, digest 243843137 |
| suite | 19332 checks, 0 failed (1890 tests, soak) | 19489 checks, 0 failed (1891 tests, soak) |

**Soak line shifted >5%: Nemes wins 6/30 -> 3/30 (20% -> 10%).** Why: every foresee of Sing on a suspicious foe - the Siren's own
weighing and every foe's (AI standing / threat reads foresee the foe's skills, AI.gd ~3176, ~3450) - rolled the song's check and,
won, took a suspicion stack off. Dozens of free checks a round wore suspicion of the Siren away, so foes were soon enraptured and
drawn in, and the rolls shifted Battle.rng for every later die. Now only a real cast works on suspicion: the Siren (Nemes) loses an
unintended boost. Not re-tuned here (T3-adjacent balance; see Calls 4). No golden digest is pinned in the suite (combat_test prints
its digest; busy_fight/ai_sim are outside it): nothing to update.

## Calls
1. [T1] **One seam, `Unit.planning()`**: `Battle.lured()` in planning returns the prediction (suspicious -> not drawn, which the roll
   never changed) with no roll, no `contested`, no suspicion change. No Displace-only flag.
2. [T1] **`Battle.foresee()` opens a read stretch** (begin_read/end_read around it, body moved to `_foresee_all()`), so every foresee
   through it is planning wherever asked: the HUD's forecast (`HUD._hurt()`, reading 0: it rolled on every refresh before - a player-
   facing leak of the same bug) and a reaction weighed inside a cast's own stretch. A real cast's apply() is at the action's level: rolls as before.
3. [T1] **Other foresees**: the new sweep foresees every foe-facing active on a suspicious foe, forecast and AI-turn: only Sing failed before
   the fix, so no other foresee rolls or touches suspicion. Not changed, listed: AI.gd's own rng save/restore around path pricing
   (`_line_up` ~2476, the shy/approach walks ~3088, ~3332) - ad hoc "planning mustn't use the rng", restoring state; could later ride planning().
4. [T1] Siren weaker in the soak (above) is the bug's correction. *If the Siren should stay as strong, a knob (song check bonus, or the AI
   valuing a song that wears suspicion) is the lever*; left for a balance pass, no T3 raised.

## Tests
- `sweep_test.test_foresees_roll_nothing` (157 checks): every foe-facing active foreseen on a suspicious foe, outside any stretch and in a
  turn's: Battle.rng state, suspicion and `contested` unchanged. Mutation-checked: lured()'s planning gate off -> both Sing rows fail;
  foresee()'s stretch off -> the forecast row fails. Real-cast rolling stays covered by `suspicion_test.test_sing_resisted` (passes).

## As built
- Files: Scripts/Battle.gd (lured, foresee/_foresee_all), Behaviours/displace.gd (comment), Tests/sweep_test.gd, this plan.
- skill.py check ok; launch: only "11 resources still in use".
