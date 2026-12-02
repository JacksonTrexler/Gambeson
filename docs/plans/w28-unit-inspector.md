# w28-unit-inspector (Card 14, F129)
Goal: tweak units and temper numbers with no recompile.
Reading: Unit already exports stats, skills (innate/learned/hotbar), bio (Bio is an exported Resource: behaviour, also, ranks, properties, text...), persona group. Gap was Bio.STEPS / FLIPPANT / OPPORTUNIST consts.
As built: Scripts/TemperTuning.gd + Tuning/temper.tres (steps, flippant, opportunist_start/grow/risk), read via Bio.tuning() (cached; live edits in Inspector / Remote tree hit the same instance). Removed Bio.STEPS, Bio.FLIPPANT, Bio.OPPORTUNIST; callers in Unit, AI, bio_test, stars_test updated.
Calls: one resource not per-bio (shared, simple); AI.FEED/GRUDGE/GRUDGES/GRUDGED/HUNGER stay consts (defaults beside their rules, not moved); no Unit changes needed (already exported). Per-bio overrides = `ranks`.
Test: bio_test.test_tuning_live mutates flippant and steps live.
