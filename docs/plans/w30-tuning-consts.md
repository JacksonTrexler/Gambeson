# w30-tuning-consts
Goal: hard constants into Tuning/*.tres; behaviour unchanged.
As built:
- MemoryTuning (memory.tres): slots, easier, rung_at, fuzz, sight, count_step, condition_steps, defeated, pull_reach, pull (Memories consts gone; PLACE/FORCE stay, they are ids).
- RestTuning (rest.tres): rest_rung, wary_rest, proof, hostile, distrust (Vigil consts gone).
- New AreaTuning (Tuning/area.tres): blast_base, blast_curve (were Blast static vars), evade_per_tile (Evasion.per_tile default). Evasion had no other constants.
- New LookTuning (Tuning/look.tres): shade_safe/unsure/bad, fog_unseen/explored, memory_saturation, dark_shade/max, haze_shade/max (Overlay). Left as consts: TILE, colours, PIP sizes, STEP_TIME, LEAF (art/layout, not shades).
Calls: AreaTuning and LookTuning are new resources (none fit existing ones); names are plain descriptive, no ??. Values as before.
Tests: opportunist_test, sight_test read the tuning instead of the consts; no new tests.
