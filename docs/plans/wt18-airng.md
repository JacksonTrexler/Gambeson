# wt18-airng (queue w-ai-rng-planning, ?970): planning rolls nothing, by construction

Goal: the AI's hand-rolled `rng.state` save/restore around path pricing (AI._line_up, _retreat, _approach; also
Generalship.pick's, Battle.walk(expected)'s) folded onto one seam, decisions-neutral.

## Reading
- What draws on the rng while pricing: `Battle.line()` breaks ties with `contest()` -> `_flip()` (coin flips). Each site saved the
  state, priced (sequential draws inside), put it back, so the real walk that follows flips the same.
- A "peek" gate (rolls in planning() don't advance) or a restore on every planning stretch's end would change the draws inside
  (each window currently draws in sequence from its own save point; the turn's stretch is planning-level all turn) and any
  planning code that leaks draws today: not decisions-neutral. So: one helper that IS a planning stretch and leaves the rng as found.

## Calls
1. [T1] **`Battle.planned(f)`**: a planning stretch (`Unit.begin_read()`, so `Unit.planning()` holds inside and lured/foresee only
   predict) that puts the rng back as it found it; returns f's value. Every per-site copy goes through it: AI._line_up (its weighing,
   then each tile's walk and price), _retreat, _approach, Generalship's tile pick, Battle.walk(expected). No new flag.
2. [T1] Windows kept exactly where the saves were (same draws in the same order); only read depth moves for a few reads that were
   between a stretch's end and the restore (_line_up's strikers/sort, _approach's stunners): reads, cached alike.

## Proof (before / after: identical)
- busy_fight (default) DIGEST 3592824751 / 3592824751; busy_fight 20 n=2 DIGEST 12167374 / 12167374.
- ai_sim default: 27 SIM lines, no diff.
- soak: digest 243843137, Lancin 27 / Nemes 3, before and after.
- p95 (busy_fight 20 n=2, x4): skill turns 200 -> 187 ms; all turns 166 -> 156 ms (one run each; load moves it a few ms).

## Tests
- `sweep_test.test_foresees_roll_nothing` gains one row: walks weighed (Battle.walk expected, through planned()) to every tile within 5
  leave Battle.rng as found. Mutation: planned()'s restore off -> the row fails (the suite otherwise caught it only by luck:
  auto_battle_test's clear rate).

## As built
- Scripts/Battle.gd: `planned(f)`; `walk()` = planned(_walk) when expected (its own save/restore gone).
- Scripts/AI.gd: _line_up (weighing + strikers + sort in one planned window; each candidate's walk+price in its own), _retreat (loop),
  _approach (whole pricing): no `rng.state` left in AI.gd. Scripts/Generalship.gd: stand()'s pick.
- Tests/sweep_test.gd (one row).
- Suite: base 19500 checks, 0 failed (1892 tests, soak); final 19501 checks, 0 failed (1892 tests, soak). skill.py check ok; launch clean.
- Commits: bdcf9d35, 04aec96e.
- Undone: Battle's other draws in planning (none found by grep: Journal/Snapshot rng.state uses are replay/undo, not planning).
