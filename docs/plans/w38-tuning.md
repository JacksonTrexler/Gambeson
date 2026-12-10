# w38-tuning (Card E)

## As built
- Generals stay with source armies: each general scene carries `source_<army>` (warden: olent_vanguard; paladin: reach_defenders; ranger_general: voidriders; witch_general: witch_corp and hexbinder) and each army's `general_tags` = [general, source_<id>]. Data only; tags coloured (grey) for tag_colors_test. Troops/commanders stay dynamic.
- `Tuning/army.tres` now holds every ArmyTuning default explicitly (script defaults stay as fallback).
- F185: `@export_range` on chances, noise thresholds, powers, squad_budget (Locale/Army/Void tuning). Per-instance rank: `Battle.tile_ranks` (Vector2i -> int) over a terrain's own `gravity_rank`; `Locale.rank` (>0) fills it for tiles a locale lays; Gravity reads it.
- F186: `void_pit.gravity_rank` 9 -> 1 (filler). Incursion lifts its cloud cores via `VoidTuning.cloud_rank` 9 into `tile_ranks`.
- F187: Loyal (and any temper with a positive control bonus) is earned: `Partners.trusts()`: bond rung >= `PartnerTuning.trust_rung` (1) and keeper's `trust_stat` (coordinates, Field Training) >= `trust_rank` (2.0). Penalties (defiant) always count. Before: loyal dog/dragon had the flat +0.25 at any bond (authored on scene).
- Glossary: dex_ap, con_ap; Guide: "Action points" section. Weeds and Foliage entries already existed.

## Calls (guesses)
1. Source tag naming `source_<army id>`; hexbinder shares witch_general with witch_corp (no other magic general exists).
2. trust_rung 1, trust_rank 2.0 (Field Training rank 2); gate applies to all positive control tempers (compliant, coordinated, sycophant too), not loyal only.
3. cloud_rank 9 kept for the Incursion; tile_ranks name (Battle.ranks was taken).
4. Colours: con_ap #f4eeb4 (ApTuning.con_color), dex_ap green, source tags grey.

## Tests
army_test: pool_draw (+general source rules; warden not a Reach Defenders general), partner_control rebuilt around earned loyalty; incursion_test gravity rank line. Mutations: ungated trust fails 2; source tag removed fails 1.

## Undone / F-items
- AI Loyal behaviour (follow leader) is not gated, only partner control; Loyal still authored on dog/dragon scenes. Gaining Loyal as a temper through play (a skill that raises rank) not built.
- Not surveyed for ranges: Hud/Camera/Judgement/Look/Swarm/Prediction tunings (no ranges anywhere else); Terrain per-instance overrides other than gravity rank (level, enter) need a per-tile dict like tile_ranks.
- Hexbinder-specific general could be added later.
