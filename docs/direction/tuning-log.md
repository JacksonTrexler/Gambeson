# Tuning log: every Tier 0 number a builder started with, grouped by tuning file (`autonomy.md`; the nightly and testing own them)

## Wave 79 (2026-12-22)

### `Tuning/risk.tres` (`RiskTuning`) - w79-risk-death, w79-death-skills
- [T0] bands 0.15 / 0.35 / 0.6 / 0.85; dim 0.4; spend_weight 0.5; size 8; skull_size 9; aware_edge 1.0; blur_share 0.5; unease_bias 0.1; wary_bias 0.25; difficulty standard.
- [T0] Glare: glare_dodge unfair, glare_save unfair, glare_save_stat wisdom, glare_impact_dc 12, glare_blur 0.75, dampen_share 1.0, dampen_most 4, dampen_sturdy_only 1.
- [T0] Dread: dread_per_rank 2, dread_cap 12, dread_hold 1, dread_over 2, dread_floor 3, dread_worth 1.5, dread_convinced_worth 6, foreboding 0.1 per stack, dread_gain 1 (flat unease). Not sim-tuned.
- [T0] Grave Sight: sight_per_rank 0.25, sight_most 0.9.

### `Behaviours/reflex.gd` - w79-react-cast
- [T0] PER_RANK = 1 (answers a turn per rank), CASTING = &"magical".

### `Tuning/tether.tres` (`TetherTuning`) - w79-summon-tether
- [T0] enabled, per_level 1, per_body 0, ease_per_rank 1.25, max_steps 8; Dazed ap -0.1, str -2, dex -2 per step. Set by `ai_sim.gd` scenario `tether` (squirrel swarm vs legion, rank 2/3/5 swarm wins 0.50/0.50/0.56).

### `Tuning/library.tres` (`LibraryTuning`), `Loot/libranium.tres` - w79-library
- [T0] cost 2 (the user's), drop chance 0.15, dust fade 0.55 / dim 0.74 / grain 0.05, tint (0.86, 0.74, 0.52).
