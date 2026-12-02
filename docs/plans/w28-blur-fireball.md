# w28-blur-fireball (F122)
## Calls
1. Check.blur_band (0.33) and blur_curve (1 linear) are static vars; blur() reads them.
2. Check.aim(margin, dc, tags) -> HIT / NEAR / MISS; near = short by under blur_band of DC and tag blurry. NEAR_RANK 1, NEAR_MOD 0 (guess: "very low").
3. Grievance checked: faction/c.foe based, HUD viewer is the leader only as a view; nothing player-specific, no change.
4. Blast (Scripts/Blast.gd): size = base 1 + curve 1 x ln(rank); tiles(); blow() via area_blow + expose. _detonate (Metea) not refactored.
5. Fireball (user's name, no ??): int tier high (2d6 + int), difficulty medium, radius 3 + rank, cost "high cost, high ap". Aim check = d20 + int mod + range rank. Allies in blast are hurt. One stat (int) for all three trees.
6. Trees: ramut (after ramuts_ire), wizard Arcane root (after spellweave), sol (after wildfire; the fire cleric). Hand-wired the last two.
## Done
Tests/fireball_test.gd (2 tests); mutation: aim band off fails test_blast.
## Undone
Blurry near/clear miss on single-target attack rolls and evade() not wired (Fireball only).
