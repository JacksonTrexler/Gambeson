# w77-vanish-tune (?809) + w77-conspire-doc (?807)

Goal: Vanishing Act III (cha 16) held 1.00 vs wis 12 before w76-perception-balance, 0.00 after. Tune toward Hide III dex 16 (holds wis 10-12, placed by wis 14).
Start: 15336 checks, 0 failed (1439 tests) (w76 review pass).

## Sim
`perception_sim.gd -- vanish` now prints Vanishing Act ranks I-III x cha 10/16 x wis 10/12/14 (same `_hide`, stat charisma). Rows: unseen holds/masked; watched holds/masked.

Rank III, before -> after (unseen holds/masked; watched holds/masked):
| cha | wis | before | after |
|---|---|---|---|
| 16 | 10 | 1.00/1.00; 0.93/0.93 | same |
| 16 | 12 | 0.00/0.19; 0.00/0.19 | 1.00/1.00; 0.90/0.90 |
| 16 | 14 | 0.00/0.06; 0.00/0.04 | 0.00/0.19; 0.00/0.14 |
| 10 | 10 | 1.00/1.00; 0.86/0.86 | same (cha mod 0: no knack) |
| 10 | 12 | 0.00/0.31; 0.00/0.35 | same |
| 10 | 14 | 0.00/1.00; 0.00/0.80 | same |
Ranks I-II unchanged (cha 16: wis 12 masked 0.00 / 0.05; wis 10 0.05 / 0.20). Hide III dex 16 for comparison: wis 10 1.00, wis 12 1.00 (watched 0.90), wis 14 0.00/0.67.

## Calls
1. Data only: Vanishing Act + concealment 0.333 x cha mod from rank III (Effect per_mod charisma, min_rank 3), the twin of Hide's dex knack. Cha 14-18 = concealment 4. No new Skill.gd field, no ceiling raise. Same numbers as Hide so one rule reads for both; an expensive skill (high ap, high cost) could earn more, but equal holds ranks the specialists even.
2. Wis 14 places Vanishing Act III (masked 0.19) a bit less often than Hide III (0.67 masked): its trickery lends a slightly harder-to-read net (the sim sums both). Left, within the brief ("a wis-14 viewer places it most of the time": holds 0.00, not located).
3. conspire doc (Effect.gd): conspires_with() still exists; the comment was stale on what it does: now names the trick rank gain (lies() still gated) and _trick_sum() for the per-ally trickery.

## As built
- Suite: start 15336 checks, 0 failed (1439 tests); end 15335 checks, 0 failed (1439 tests) (one fewer: sweep skips the knack below rank III). Soak: 15511 checks, 0 failed (1439 tests, soak).
- Tests changed: none (vanish/vanishing_act/illusionist tests unaffected). skill.py check ok; launch log clean.
- Call 2 reading: wis 14 never locates Vanishing Act III either (holds 0.00, masked 0.19 vs Hide's 0.67); at rank III it is placed, rarely seen through.
