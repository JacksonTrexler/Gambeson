# w30-commander-promote
Goal: squad commander cc'd/fallen -> next highest-cha member who can command takes the plan, not full turns.
Built: AI._commander(members, b) skips members failing _commands(); AI._herded promotes (updates cached plan.commander); full turn only if none can command.
Calls: promotion lives in the cached plan (shared by all members that side turn); plan walk/target keep the original commander's strategy.
Test: ai_tactics.test_squad_shortcuts updated (cc'd commander -> promoted; all cc'd -> full turn). Mutation: old AI.gd fails it.
Timing busy_fight 20 squads (M3, noisy, overlapping runs): before unit turn mean 55.0 ms, end_turn mean 87.5; after 47.5 / 68.4. No regression.
