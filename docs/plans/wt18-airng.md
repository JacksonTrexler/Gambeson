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

## Proof (before / after)
- busy_fight (default) DIGEST: base 3592824751.
- ai_sim default: 27 SIM lines, diff.
- soak: base digest 243843137 (Lancin 27 / Nemes 3).
- p95: busy_fight 20 n=2 skill turns.

## As built
(pending)
