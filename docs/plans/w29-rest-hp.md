# w29-rest-hp (F134)
Goal: resting heals HP from con as natural regeneration, x Rest Efficiency.
Built: Scripts/RestTuning.gd + Tuning/rest.tres (hp_base 0.01, hp_per_con 0.005, hp_min 0, hp_max 0.05; guesses); Vigil.tuning(), Vigil.rest_hp(con mod) = clamp(base + per_con x mod); Vigil.REST_HP removed; Unit.recover() uses it.
Calls (guesses): 1% max HP at con mod 0, +0.5% per mod, cap 5%; con 18 = 3%.
Tests: ground_test.shrine_heals and heal_test.snare_bleeds isolate rest (hp_max = 0, restored); wary_test sets flat 5% and checks the con curve. Mutation spot-check not run.
