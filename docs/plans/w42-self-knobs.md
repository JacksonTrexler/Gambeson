# w42-self-knobs (S1)
Goal: guessed numbers off `const`, onto Tuning/*.tres; defaults unchanged.
## Calls (questions)
- F50: Battle.SIPHON_POWER_HP -> AiTuning.siphon_power_hp (0.5).
- F56: Unit.ANIM_PACE -> new AnimTuning (Tuning/anim.tres) `pace` dict. New script: no existing anim tuning fit.
- F62: AI FORESIGHT_CAP/MARGIN/MARGIN_INT/MARGIN_MIN/MARGIN_MAX/UNKNOWN -> AiTuning (foresight_cap, margin*, unknown).
- F63: AI.PLEA, AI.ORDER -> AiTuning plea, order.
- F64: Unit.PREFER_WEIGHT 10, SPEC_WEIGHT 5 -> AiTuning prefer_weight, spec_weight.
- F71: AI.ORDERED -> AiTuning.ordered; AI.GAIN (Hungry 0.5) -> AiTuning.hungry_gain.
- F84/F105: AstralNexus SPACING, HORDE, RARE, RARE_HORDE -> new AstralTuning (Tuning/astral.tres); the nexus's least/most/rare exports default from it. Other Nexus consts (sizes, ranks) left.
- F92: AI.DUST_WAIT -> AiTuning.dust_wait.
- F109: flippant 18% was already TemperTuning.flippant: no change.
- F110: AI.GROUPED 4.0 -> AiTuning.grouped.
- F111: Assault's DC 12 is `Hybrid.dc(&"medium", ...)`, the shared check rung (CheckTuning), already editable: no change.
- Left const: AI.MELEE, JudgementTuning already tuned.
## Tests
Tests reading old consts now read the Tuning. New: stars.test_siphon_priced doubles siphon_power_hp, price drops (mutation: hard-coding 0.5 fails it).
