# w26-ai-hypervigilance: price Hypervigilance's false positives; no GROUPED on a worthless skill (2026-11-29)
## Calls (questions for the user)
1. Hypervigilance's price: Paranoia.foresee() adds FALSE_POSITIVE (0.5 HP) per landed foe not already hypervigilant that has a hidden non-enemy (allied side's or neutral; own side shows no concealment) within its perception range: its Wary check would keep passing after Paranoia lapses (rest halved, no ambushes). A guess; flat, not duration x ambush.
2. AI._strike: `_hunted()` (HUNT, grudge, hunger, orders, GROUPED) is added only when the skill is worth something (score + focus - repeat + _hate > 0). A zero-worth skill is no longer cast on a group's target. Side effect: a blow worth <= 0 no longer climbs on a grudge or order either (QUESTION: only GROUPED was the complaint; this is the simplest gate).
## As built
Behaviours/paranoia.gd, Scripts/AI.gd, Tests/ai_curses_test.gd (+1 test, 2 checks).
Mutations (failed, reverted): AI gate removed (1); FALSE_POSITIVE dropped (1).
