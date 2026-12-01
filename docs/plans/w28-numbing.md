# w28-numbing (F121 Numbing, Numbed)
Built: Skills/numbing.tres (user's name, no ??; curse/magical/cha/offensive/blurry; roll_bonus +3 easy hit; tier 1d4+cha lowest; radius 5 +1/rank; "high cost, flat rank"), Behaviours/numbing.gd (unfair con save, DC at rank impact, Check.blur turns 1..rank like Brain Drain, puts Numbed), Effects/numbed.tres (user's name; stat information -1 per_rank), Perception.blur_of(u) (-information effects, int) + Perception.felt(u, n) (round to nearest 1+blur), HUD own HP (info panel row, party button tooltip/bar, leader unit line) read through felt().
Wired: Trees/elmon (warlock, after Brain Drain), Trees/general_caster tier 3 (wizard/mage/sorcerer via magical; hand edit).
Calls (guesses): "very difficult" = unfair rung; "lowest damage" = 1d4+cha at rank I; "Blur check" = the blurry save, margin -> turns; penalty = rank via per_rank; felt step 1+blur; Numbed has no cc tag (does not impair acting); cleric/dark mage have no own tree: general_caster covers; HP only fuzzed in HUD.
Test: numbing_test.test_numbing (mutation: felt exact fails it).
Undone: own effect/debuff icons not fuzzed (HP only); AI unaffected.
