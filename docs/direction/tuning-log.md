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

## Wave 79 part 2 (2026-12-22)

### `Util/analytics.py`, `Tests/sims/skill_use.gd` - w79-analytics
- [T0] MIN_HELD 30 unit-turns, RARE_RATE 2% casts per held turn, 14-day window, 8 skills per unit, 5v5, 25 rounds, 16 nightly seeds (`ANALYTICS_N`).

### `Items/leashbell.tres` - w79-icons-items
- [T0] Leashbell ??: `tether_ease` 2.0 (1.6 ranks' worth at `ease_per_rank` 1.25), rare; loot weight 1.0 in `Loot/demonologist.tres` inside its 0.08 chance.

### `Snapshot`, `Journal` - w79-replay
- [T0] `Snapshot.STATE_NODES` (Unit, PortalMark), `NODE_PROPS`, `SKIP`; `Journal.DIR`, `Journal.NEUTRAL`.

### `Gods/`, `Effects/unnerved.tres`, `Skills/phantom_pain.tres` - w79-gods
- [T0] Illusion tab colour #9e73c7; Garbulon smite unease_per_rank 0.5, pain_share 0.25, pain_unease 0.5 (rank V on a quarter-HP blow: 3 unease); `fret` 1; Phantom Pain: touch_turns 3, placate 1 per rank, range 3, cost "even".

### `AiTuning` - w79-ai-unused
- [T0] turn_blows 2.0, debuff_worth 0.15, debuff_turns 3, area_odds 0.75, friendly_fire 1.0, heal_fit 0.5.

### `Effects/strained.tres` - w79-mindpalace
- [T0] Strained: `check` -3 per rank, 1 turn (a copy of `CheckTuning.rung_dc` 3: set both); undo key Backspace.

## Wave 80 (2026-12-22)

### `Skills/intricacy.tres`, `long_night.tres`, `complicate.tres`, Glossary - w79-luun
- [T0] Intricacy per_condition 1, counts_self true; Long Night rounds_per_step 2, per_step 1, least 1; Complicate fret 1, luck -1/rank, turns 2 + 1/rank, range 3 + 1/rank, "low ap"; Complexity colour #8f7fd6.

### `Exhaustion` - w80-quickcast
- [T0] `Exhaustion.QUICK` 0.5 of the universal pressure for a quick cast; spam in full.

### `Tuning/library.tres` (`LibraryTuning`) - w80-library-2
- [T0] upgrades [2] (Libranium per level past 1), sim_level 2, sim_seeds 6, sim_seeds_max 20, sim_side_max 6, sim_rounds 30, sim_field 24x14, sim_gap 8, sim_ms 25000.

### `Tests/sims/skill_use.gd`, `nightly.sh` - w80-sim-maps
- [T0] Scenario knobs: rounds (choke 20, water 30, long 40), bias 0.5 (long 0.7, stars 0.9), 6 draws on stars, map sizes and walls as in the plan; nightly: open n=6 (`ANALYTICS_N`) plus two of five maps, n=3 each (`ANALYTICS_SC_N`).

## Wave 81 (2026-12-22)

### `Scripts/TurnClock.gd`, `HUD` - w80-cast-c
- [T0] `PLAY_MS` 2.0 (the presentation queue's share of a frame), `HOLD_FRAMES` 2.

### `AiTuning`, behaviours - w80-ai-zones
- [T0] debuff_role 0.5, pray_worth 3.0 (2.0 never paid Pray's 2 AP + 2 cost at rank I), zone_turns 3, zone_lane 0.5, zone_foes 3; guesses FOG_WORTH 0.5/rank, WATER_WORTH 0.5/rank, Flamewall 4.5 + wis mod, LEVEL_WORTH 1.0/level (Darkstone), FORM_WORTH 2.5, LOST 0.5.

## Wave 82 to 83 (2026-12-22)

### Code names, no `??` - w82-cast-b, w82-cast-b1b, w83-cast-b1c
- [T0] `moments`, `act`, `reaches_others`, `spreads` (gone in b1b), `crits`, `forecast`, `foresees`, `again`, `stands_in`, `takes`, `odds`, `slays`, `stand_roll`, `CastPlan.Act`, `drag`, `lost`, `drags()`, `unpaid`, `drag_spot_to`, `investigated`, `disable`, `disables()`, `save_bonus`, `prevails`, `engulf`, `vies`, `won`, `mist_form`, `mist_only()`, `god_rider`, `blow_tags`, `carries`, `aids`, `carry_of`, moment `struck`, `passive_moments`, `passive_act`, `aided`, `blown`, `cursed`, moments `mended`/`blown`/`followed`/`closing`, `held`, behaviours `irradiate`, `breathless`, `lovely`, `refill`, `StrikeRider`, `riding`, `Volley.strike`, `strike_rider`.

### `LibraryTuning` (group Ideas) - w83-library-ideas
- [T0] ideas_base 1, ideas_per_wis 1, ideas_max 6, samples_base 2, samples_per_int 4, sample_noise 6, cost_weight 1, posture 4, synergy 1, depth 0.5, bar 1, trend 3, trend_min_held 10, trend_days 14, study_weight 6; `Loot/librarium_study.tres` chance 0.25.
- [T0] `LibraryTuning.locked` false (w83-home).

## Wave 83 to 85 (2026-12-22)

### Code names, no `??` - w83-cast-b1d, w84-cast-b4, w84-skill-tweak
- [T0] `chain`, `chains`, `heal_from`, `evade.gd` (exports reach, ease, stay, slack, efficiency), `save_status` (exports status, stat, rung, landing, blur, already, note, impactful, says, term, gist, gist_key), `roll_tweak` (needs, unless, rolls_rank, edge_by, bonus_rank, unspent, backed, says, gist), `jam.gd` exports `drains`, `contests`, `gives_back`, `SkillTweak` (`adds`, `tint`), `Effect.tweak`, `Unit.skill_tags()`, `skill_tint`, `tint_for`, `tweaks()`, `SkillTweak.seen`, `Cast.stags()`.

### `LibraryTuning` (group Ideas) - w84-ideas-chunk
- [T0] ideas_ms 4.0.

### Skill numbers and `AiTuning` - w84-balance
- [T0] Stun `roll_bonus` -3 (was -5); Interdict `edge` 1, AP 2 (was 3); Haluca `edge` 1, AP 3 (was 4); Shields Up! AP 2 (was 3); `AiTuning.pray_worth` 4.5 (was 3.0: a rank I prayer nets `3W - 4`).
- [T0] Tried and reverted: `debuff_role` 1.0 (no change), `debuff_worth` 0.25 (woke Heckle and Jape, lost Igna, not Humble, Brain Drain or Haluca), `turn_blows` 2.5 (a level 1 turn is capped by the caster's HP).

## Wave 85 to 86 (2026-12-22)

### Code names, no `??` - w85-cast-b4b
- [T0] `layer.gd` (exports terrain, shape, size, falloff, harm, term, says, verb, gist), `on_hit.gd` (needs, status, says, term, gist), `Battle.lay_ranked`, `ranked`, `AI._wells`, `AI._added`, `AI._renewal`, `Behaviour.breaks()`, `Behaviour.tethered()`, `humble.gd` exports `cut_share` and `cut_min`.

### Skill numbers - w86-dominance
- [T0] Death `roll_bonus` 0 to -7 (L1/L5/L10 duel wins 87/92/93 to 58/62/63; AP 6, cost 6 unchanged).
- [T0] Humble ap 1 to 5, cost 0 to 3, hand-priced (the calculator gave 1/0 because the impactful effect counts 0 points); duel wins 95/97/100 to 67/70/65. `cut_share` 0.01, `cut_min` 1 unchanged.

### `AiTuning` and tuning files - w86-ai-follow
- [T0] `CAST_FOIL` 0.7 (reflex.gd); `TetherTuning.ai_loss` 0.5 (0.7 left rank I Skeleton unraised and broke `test_ai_raises_host`); `RiskTuning.reply_seen` 10.

### Tried and left - w85-ai-debuffs
- [T0] A `harm_worth` knob (0.25) was built and removed: Brain Drain duel 40%, Humble 95%; harm price 0.15 to 0.4 took Brain Drain 47% to 12%. `more` stays at `debuff_worth`.

## Wave 86 to 87 (2026-12-22)

### Code names, no `??` - w87-cast-b-rest
- [T0] `chain_hits`, `contest_rider`, `cast_paced`, `resolving`, `lead`, `RESTRIKE_AT` 12, `RESTRIKES` 3, `Test.load_factor()`, `SkillSlot.rebuild`, `Unit.bar_refusal`.

### Test budgets - w86-timing-tests
- [T0] Budgets scale by `Test.load_factor()`: ideas frame `(ms*2+3)*lf` median; fog move 1 ms x lf (median of 20); autoend idle-units under `0.15 + 0.1*lf` s; pace hurry under `min(0.4*lf, 0.55)` s.

### Tried and left - w87-cast-b-rest
- [T0] Level Down `roll_bonus` +4 (L1 8%, L5 2%) and +8 (7% / 3%) probed on copies: no help; it stays 0.

## Wave 87 to 88 (2026-12-22)

### Level Down - w88-small
- [T0] Effect_level amount -1 to -4; costs low ap, low sweet nothings only (L5 duel 3% to 63%, L7 52%, L1 about 10%).
- [T1] At level 1 there is nothing to drain (`lv()` floors at 1); no AI change.

## Wave 89 (2026-12-23)

### Feedback - w89-feedback (`docs/plans/w89-feedback.md`)
- [T0] Clock tint: amber_at 7, red_at 3, amber #f0a830, red #e8305a (the spec); tint_rest 0.55, tint_peak 1.0, pulse_secs 0.35, pulse_steps 6, label_grow 1, contrast_border 1 (`Tuning/feedback.tres`).
- [T0] Volumes 80 / 80 / 80 / Music 50, volume_curve 2.0 (50% = -12 dB), voices 12, jitter 0.02.
- [T0] Music layer_in 0 / 0.35 / 0.7, layer_ramp 0.25, music_fade 1.5/s, tension_span 15 s.
- [T0] Cues: lock_fill 0.9 to 1.3 by progress, cooldown 0.1, 1 voice; tick 0.9 to 1.3 from 7 to 1 s; haptics 20 ms on lock_ready and ticks at 3 s or less; turn_start cooldown 0.3.

### `Tuning/reticle.tres` (`ReticleTuning`) - w89-reticle
- [T0] diamond 22, line 1 (2 high contrast), hover_alpha 0.6, base_alpha 0.3 (held 0.55), inner_alpha 0.55, held_lighten 0.45, shadow 0.35, tick 0.15 + 0.2, trace_steps 6, dash 3 / gap 2.
- [T0] Locked: flash 0.2 s lighten 0.8, pulse 1.2 Hz, alpha 0.25, scale 0.04. Commit 0.15 s to 125%; cancel 0.1 s to 70%, grey (0.6, 0.6, 0.62). Seen at 4x, not played.


## Wave 90 (2026-12-23)

### Cast fill cues - w90-cast-cues (`docs/plans/w90-cast-cues.md`; `Tuning/feedback.tres`, `Cues/*.tres`)
- [T0] `lock_fill_after` 0.08 s (the spec's: a quick pass stays silent), `lock_fill_every` 0.1 s (the tone re-fires; same as the cue's own cooldown).
- [T0] Pitch and volume stay as w89-feedback set them in `Cues/`: lock_fill 0.9 to 1.3 by progress at -10 dB; confirm 0.8 to 1.4 by stat; lock_ready buzz 20 ms behind Haptics. No change this wave.

### Reticle contrast - w91 (`docs/plans/w91-reticle-contrast.md`; `Tuning/reticle.tres`)
- [T0] `halo_extra` 1.0 px, `halo_max` 0.7 (halo alpha where line and ground are alike in luminance), `halo_ok` 0.25 (gap at which it falls to `shadow` 0.35), `halo_flip` 0.05 (white halo under lines darker than this).

## Wave 92 to 93 (2026-12-23)

### UI feel - w92-ui-sound (`docs/plans/w92-ui-sound.md`; `Scripts/UiFeel.gd`, `Cues/ui_*.tres`)
- [T0] `UiFeel.OPEN_WAIT` 3 frames (a screen lands focus 3 frames after it opens).
- [T0] Cue volumes: hover -14 dB, focus -11, slide -10, error -8, back -7, toggle / tab / pick -6, press -5; cooldowns .03 to .12 s in the `Util/sfx.py` recipes; UI family root A 440 Hz, 50 to 230 ms.

### Sound Lab - w92-sound-lab (`docs/plans/w92-sound-lab.md`; `Scripts/SoundShape.gd`, `Scripts/SoundLab/SoundLab.gd`)
- [T0] `SoundShape.DECLICK` 4 ms (dead-zone edges), `SoundLab.DEAD_ZONE` 50 ms (D key), `SWEEP` 5 fires 0.18 s apart (`SWEEP_GAP`), draft saved 0.5 s after an edit, wheel zoom 1.25x, grab 4 design px.

### Pattern - w93-pattern (`docs/plans/w93-pattern.md`; `Scripts/Pattern.gd`, `Scripts/Builders/PatternView.gd`)
- [T0] PatternView 11x11 cells at 12 px, caster (2,5), aim (6,5); `Pattern.EPS` 0.0001.

### Forges plan - w92-forges-plan (`docs/plans/forges.md`; seams not yet built)
- [T0] `Home.CRUCIBLE` cell; `Drafts.autosave_delay` 0.5 s; recent drafts shown 5; PixelCanvas zoom 1 to 8; `forge_place` throttle 0.08 s.
- [T0] `StashTuning.limit` 200; Fibrous Tonic loot weight = the tables' uncommon weight; event merge window 0.6 s.

## Wave 93 to 95 (2026-12-23)

### Kit edit - w93-kit-edit (`docs/plans/w93-kit-edit.md`; `Tuning/forge.tres`)
- [T0] `ForgeTuning` `autosave_delay` 0.5 s, `merge_ms` 900, `shown_max` 4, `shown_len` 24.

### Content - w93-content (`docs/plans/w93-content.md`)
- [T0] `Tests/run.gd` points `Content.ROOT` at `user://content_test_<pid>`; `content_test` removes what it writes.

### Kit shell - w94-kit-shell (`docs/plans/w94-kit-shell.md`)
- [T0] `ForgeTuning.place_gap` 0.07 s.

### Pixel - w94-pixel (`docs/plans/w94-pixel.md`)
- [T0] PixelCanvas ZOOM 1 to 8, FIT 192 px, SWATCH 9 px, COLUMNS 8, PLACE_GAP 0.08 s; `IconBuilder.HISTORY_ROWS` 40.

### Verbs a - w95-verbs-a (`docs/plans/w95-verbs-a.md`)
- [T0] `Assets/content/known_tags.json` regenerated (the `rifts` literal is gone); `Skill.gd` `FLAG_CEILING` 92 to 90.

## Wave 95 to 96 (2026-12-23)

### Skillforge - w95-skillforge (`docs/plans/w95-skillforge.md`)
- [T0] `SkillCompose.KIND_DEFAULTS` (a cone starts 60 degrees wide, a chain 2 hops), `ICON_PX` 24.
- [T0] `SkillCompose.DICE` by intensity word: faint 1d4, mild 1d6, moderate 1d10, strong 2d6, intense 2d8, severe 2d12, overwhelming 4d12.

### Worldforge tiles - w95-worldforge-tiles (`docs/plans/w95-worldforge-tiles.md`)
- [T0] SetPieceBuilder MIN 2x2, MAX 24x24, START 7x7, SWATCH 22, LAID_SEED 3, trial arena 32x24 to 48x36; RowsView CELL_MIN 10, CELL_MAX 24; TerrainBuilder ZOOM 4, PATCH 3; TileSwatch MIN 72.
- [T2 in the plan, a number] `SetPieceBuilder.SIZES`: Small up to 5, Medium up to 9, Large above.

### Soulforge - w95-soulforge (`docs/plans/w95-soulforge.md`)
- [T0] none new.

### Keys - w96-keys (`docs/plans/w96-keys.md`)
- [T0] Fibrous Tonic loot weight: `demonologist` and `icor` 1.0, `astral_princess` 0.4 (about 4% of a drop; `items_test.test_loot` broke at 0.5, 0.6, 0.75 and 1.0 there).

## Wave 96 to 97 (2026-12-23)

### Worldforge Map - w96-worldforge-maps (`docs/plans/w96-worldforge-maps.md`)
- [T0] Map painter CELL_MIN 4, CELL_MAX 14; shade alpha 0.5 low to 0 high; anchor mark 3x3 at alpha 0.35, centre 0.9.

### Allforge - w96-allforge (`docs/plans/w96-allforge.md`)
- [T0] `ItemBuilder.FREE_RANK` 3, `MAX_RANK` 6 (chips), `PREVIEW_SCALE` 3.

### Scenarios - w97-scenarios (`docs/plans/w97-scenarios.md`)
- [T0] none new.

### Species - w97-soul-species (`docs/plans/w97-soul-species.md`)
- [T0] none new.

## Wave 97 to 98 (2026-12-23)

### Editor - w97-editor (`docs/plans/w97-editor.md`)
- [T0] Watch timer 0.5 s (`screen.watch`).

### Verbs B - w97-verbs-b (`docs/plans/w97-verbs-b.md`)
- [T0] `builders_test`'s Vector2i "pair" field reads `effect.dice` now `drowns` is gone from Skill (rule unchanged).
- [T0] `Assets/content/known_tags.json` regenerated (`grapples` literal gone, `grip` in).

### Journeyforge - w98-journeyforge (`docs/plans/w98-journeyforge.md`)
- [T0] `ScenarioTab.GOAL_WORDS` 5.

## Wave 98 to 99 (2026-12-23)

### Unit card - w98-unitcard (`docs/plans/w98-unitcard.md`)
- [T0] none.

### UI polish - w98-polish-ui (`docs/plans/w98-polish-ui.md`)
- [T0] `SoundLab.WIDE_GRID` 560 to 440 design px (wide is 480, mac 504, mac_big 512, so 560 never fired below ultrawide).

### Kit polish - w98-polish-kit (`docs/plans/w98-polish-kit.md`)
- [T0] `Util/tres.py` FLOATS drops `strike_ap`, keeps `blast`.

### Recipes - w99-recipes (`docs/plans/w99-recipes.md`)
- [T0] none.

## Cloud batch (2026-12-24)

### Help pages - help-today
- [T0] none (the pages copy tuning defaults today).

### Deslop menus - claude/deslop-menus
- [T0] none.

### Humble - duet-humble-tuning (`docs/plans/duet-humble-tuning.md`)
- [T0] `humble.ap` 5 to 6 (+20%); cost 3 unchanged.

### Never cast - claude/never-cast-balance (`docs/plans/never-cast-balance.md`)
- [T0] `haluca.cost` 2 to 1 Energy (0.5x); AP 3 kept.

### Dictionary audit - dictionary-audit
- [T0] none.

### Rank-I prayers - w85-pray-rank-one (`docs/plans/w85-pray-rank-one.md`)
- [T0] Eros regen 0.05 a rank; Sol damage 0.1 a rank; Vetruvis Defense 1 a rank; Drael move AP 1 a rank; `turns` 1; `bless_worth` 1.0 a unit.

### Brain Drain worth - w103-brain-drain
- [T0] `AiTuning.forget_seen` 2.0 and `forget_sighting` 2.0 HP a turn (x fail odds x rank); `duel.gd` `fog=N` option.

### Test isolation - w103-forge-load
- [T0] none.

### HUD deslop - w103-deslop-hud
- [T0] none.
