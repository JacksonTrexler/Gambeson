# w29-memory-tiers
Goal: Unit.recalls split short/long. Built: `Unit.recalls` = short (today's limits), `Unit.long_recalls` = long; `Memories.settle()` (on rest) copies short into long; `Memories.recalled/all(u, tier)`, `any(u)`, `long_*_slots`; dread/pull read both; Brain Drain (`set_aside`/`give_back`) short only. `Tuning/memory.tres` (MemoryTuning): mod weights, rank_slots, floors, long_factor 5.0, long_floor 0.
Calls: long = 5x short slots (Surveyor/Spy rank raises both through the multiplier); consolidation only on rest, not while forgotten; short stays after consolidating; long entries keep their detail/fuzz; recalled() merges tiers, short wins a shared key. AI.gd: one line (`Memories.any(u)`).
Tests: recall_test extended (rest consolidates, 25 long slots, Brain Drain leaves long).
