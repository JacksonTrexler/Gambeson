# w70-gist: computed one-line skill summaries, qualitative words, numbers gated by perception

Card: host scratchpad `briefs/w70-gist.md`. The user's words: `docs/agents/answers-2026-12-17.md` (F284).

## Goal
- `Skill.gist()`: "Verb range target, doing-this." computed from data; a `gist` override only where data can't say it.
- `Tuning/words.tres` (WordsTuning): numbers -> qualitative words, stat nouns, status phrases, verbs, range words.
- `Perception.details(viewer, holder)`: the one gate for numbers (markup) on every HUD surface.
- `skill.py check`: gist coverage (computed / fixed / weak) via `Util/terms.gd gist-check`.

## Files
- Scripts/Gist.gd (new), Scripts/WordsTuning.gd + Tuning/words.tres (new)
- Scripts/Skill.gd (gist field, gist(), tip()), Scripts/Behaviour.gd (gist_parts hook), some Behaviours/*.gd
- Scripts/Glossary.gd ({g:stat|word} gradient token), Scripts/Perception.gd (details())
- Scripts/SkillSlot.gd, SkillEntry.gd, SkillGrid.gd, SkillWheel.gd, SkillDetail.gd, HUD.gd effect_icons
- Util/terms.gd (gist, gist-check), Util/skill.py (check coverage, `gist` subcommand)
- Tests/gist_test.gd (table + gating truth table)

## Decisions (calls)
1. **Shape:** "Verb [article] range-word target, phrase and phrase." Max 2 phrases (`WordsTuning.max_phrases`). Passives read "Empowers itself, ..." (all-harmful: "Burdens itself"). Plural or "its ..." targets take no article ("Summons nearby companions", "Orders its army").
2. **Verb** = first `WordsTuning.verbs` key the skill has: its tags plus derived keys (damage, magic_damage, heal, trap, buff, debuff, shield, conceal, cc, fear, execute, summon). Order: summon, trap, execute, curse, heal, fear, magic_damage, damage, move, cc, debuff, shield, conceal, reveal, buff, mark. A behaviour may set the verb outright. Fallback "Affects" counts weak. Effects on a non-hostile or self skill always key `buff` (Frenzy reads "Bolsters itself", not "Weakens").
3. **Range word** from tiles at rank I with a typical mod 1 / score 12 (`range_cuts` 1.5, 3.5, 6.5: adjacent, nearby, distant, far-off). Tint: `{r:}` gold for rank range, `{x:<stat>|word}` the stat's Tags colour for mod or score range, a new `{g:<stat>|word}` per-letter gradient gold -> stat colour for both (Glossary token `g`).
4. **Qualitative words:** |change| / per-stat baseline (`baselines`, default 1 flat, 0.1 share; mul 0.25, scale 0.5) through cuts 0.75 / 1.75 / 3.5 -> slightly, somewhat, greatly, hugely. Baseline = a typical rank-I value, so rank I mostly reads "somewhat", rank III "greatly". Direction: improving / lowering (good up / good down), raising / reducing (a harmful stat). Damage: average per hit (dice + power + typical mod, x hits per rank) / 5 -> minor, solid, heavy, massive.
5. **`<tags>` substitution:** an effect's tags fill `<tags>` in its noun (a god by name: "Luun skill rank"; an element coloured).
6. **Status phrases** live in the same table (`phrases`: "taking damage over time", "preventing healing"); `HUD.status_line()` reads them for status tooltips without detail.
7. **Gate, `Perception.details(viewer, holder)`** at `DETAIL = &"high"` (14), per F284's host reading: own = int; ally = int + ally's cha; foe = int + own wis. `Unit.information()` leads, so a positive `information` effect lifts it and Brainfog / Numbed lower it. No viewer (tests, menus): everything.
8. **Training:** one generic rule, `Perception.trained()`: a known skill tagged `trained` (new tag, the user's word, `--human`; on Tactician and Strategist) or `information` > 0. It stands in for exactly one missing stat (not two).
9. **No digits without detail:** the gist only, no "???" and no time-left count on status tooltips; the spec line (AP, cost, range) goes too. Question: should AP/cost stay visible on one's own skills regardless of int (they're the price, not the minutiae)? Kept strict for now.
10. **Sense 1** (an ally's kit read by name): now name + gist (was name + "can't make out more"); sense 0 unchanged.
11. **Viewer** = `Glossary.viewer` (the unit the HUD sees through, already set by `HUD._show_units`); the skills screen / SkillDetail use the screen's unit (own skills).
12. **`Skill.gist` field** (+1, FLAG_CEILING 106 -> 107 with a note): fixed text, set only through `skill.py gist <id> "text"` (validates: one line, no digits, no double quotes; `--clear`; no text prints the computed one). One set: Ramut's Ire (its `ire` stat is a one-skill counter). Question: confirm the field.
13. **Behaviour hook `gist_parts(c, p: Gist.Parts)`**: verb, target, keys, phrases, `reach` off. Added to 85 behaviours: the parametrized ones say it from their exports (command, star_place, efficiency, summon_per_rank, illusion, hazard, heal, zone, cone, boost, displace); the one-of-a-kind ones carry a hand phrase beside describe() (counted computed, listed below as refactor candidates).
14. **Coverage lint:** `skill.py check` prints "gist: N computed, N fixed, N weak" and a `lint:` line per weak gist (a phrase that only echoes a stat name: no noun or phrase in words.tres and no Effect title). Problems (failing): a gist with a digit, or empty.
15. "Cast tooltips" (the hover forecast's damage range) are left alone: they already read `Perception.hp_unsure` and the forecast is the cast's maths; not skill minutiae. Flag if the user meant the log line (`HUD._understood`, unchanged).

## Coverage (306 built skills; stubs excluded)
- **287 computed, 1 fixed, 18 weak.**
- Weak (a one-skill Effect stat echoed by name; fix by a noun in words.tres or by folding the stat, stage B): ambush_fusillade (fusillade), brood, constitution_ap (con_ap), detective, double_bluff + embellish (embellish), endurance_runner (movement_ap), leader_among_men (leader), meander, mutual_respect (respect), relay, resolute, spy, starkind, synergy, trailblazer (foresight), trained_eye, transmit.
- Fixed: ramuts_ire (`ire`, the Ramut's Ire preload in Battle: worst-ten #10).

## Refactor candidates (cross-ref `docs/plans/review-cast-composition.md`, stage B)
- **One-skill Skill fields** (`Gist.FIELDS`, phrase per field): disables (Brainfog), grapples (Drown), levels_down, kills (Death), binds (Judgement), engulfs (Coalescing), respecs (Meditate), prays (Pray), links (Coordinate), rifts (Rift), channel (Metea), recast_on_crit (Jugular), god_tag (Smite), investigated, studies. = stage B item 1.
- **Strike-family `_chain` stats** (decisive, brutal, steady, featured, recording, restrike, elemental, single): all read "upgrading Strike" - the data can't tell them apart. = stage B item 2.
- **Bespoke behaviour phrases** (hand phrase in gist_parts), by the review's families: save-or-status (stun, numbing, hitch, snatch, brain_drain); evade tweaks (blade_dance, evasive_technique, limbo); roll and hit tweaks (backstab, spike, gank, bludgeon, sutemi, poach); reaction strikes (opportunist, chaser, final_act, pack_hunt, interject, gallantry, peel, snapping_turtle); layers (flamewall, fog_bank, well_up, waltz); transfers (energize, energy_transfer, jam, slam_jam); command (word_to_the_wise, telepathy). Folding a family into one parametrized component lets its gist come from its exports, as `command` and `displace` do now.
- **Singletons that are fine as behaviours** but still hand-phrased: warcry, grievance, paranoia, doom, dread, deathlust, theseus, projection, pet, beastshape, scout, retrieve, identify, imbue, humble, disturb, mentalist, illusionist, harmony, load_bearing, emergency_exit, switcheroo, tea_talk, resuscitate, request, coyote_*, venomous_sting, wake_and_rake, scrap_plating, power_armor, armor, bandwagon, assault, kick, heavy_strike, jump, move, sprint.

## Sample: 30 gists (every 10th skill, plain)
| id | gist |
|---|---|
| aficionado_demon | Demon Aficionado ??: Empowers itself, somewhat improving demon awareness and somewhat improving demon checks. |
| backstab | Backstab: Empowers itself, ambushing from behind. |
| brain_drain | Brain Drain: Curses an adjacent enemy, draining its mind. |
| chaser | Chaser: Empowers itself, striking again after a critical. |
| coordinate | Coordinate: Bolsters itself, linking its teammates and pooling sight. |
| deathlust | Deathlust: Empowers itself, feeding on deaths nearby. |
| dread | Dread ??: Works itself up, trading unease for strength. |
| energy_transfer | Energy Transfer: Blasts a distant enemy, draining minor energy and siphoning its resources. |
| fireball | Fireball: Blasts a distant area, dealing solid fire damage. |
| fools_luck | Fool's Luck ??: Empowers itself, somewhat improving luck. |
| grave_aura | Grave Aura: Empowers itself, somewhat improving persona and putting forward a persona. |
| heel | Heel: Orders its companions, setting their strategy. |
| igna | Igna: Blasts an adjacent unit, dealing minor fire damage and giving it skill AP. |
| irradiate | Irradiate: Empowers itself, irradiating foes. |
| level_up | Level Up: Bolsters a nearby ally, somewhat improving level. |
| mana_resonance | Mana Resonance: Empowers itself, turning one pool into another and hugely improving energy paid in ap. |
| megaheal | Megaheal: Heals a nearby ally, greatly restoring health. |
| mutual_respect | Mutual Respect: Empowers itself, somewhat improving respect. |
| pack_hunt | Pack Hunt: Empowers itself, attacking in sequence with its pack. |
| poach | Poach: Strikes an adjacent enemy, dealing solid pierce damage and preying on the bloodied. |
| rally | Rally: Bolsters a nearby ally, somewhat improving luck. |
| request | Request: Summons a nearby drone, of a kind it picks. |
| self_evaluation | Self-evaluation: Empowers itself, somewhat improving self-evaluation. |
| slam_jam | Slam Jam: Strikes an adjacent enemy, dealing solid blunt damage and interrupting it. |
| sprint | Sprint: Hastens itself, gaining dex AP at a cost of exhaustion. |
| startile | Startile: Lays an adjacent startile, sealing Power. |
| striking_features | Striking Features: Empowers itself, upgrading Strike and somewhat improving attack stat. |
| switcheroo | Switcheroo ??: Swaps with a nearby unit, trading places in a blink. |
| tonefoolery | Tonefoolery: Empowers itself, somewhat improving sound trickery. |
| vaporize | Vaporize: Empowers itself, turning to mist and hugely improving physical damage resistance. |

## Screens
`<host scratchpad>/shot_w70-gist/gating.png`: Brainfog's real skills-bar tooltip at int 16 (gist + numbers, "nearby" in the gold->cha gradient) vs int 6 (gist only); a Venom status at int 16 vs 6; a foe's Strike at wis 16 vs 6 (through the same `Skill.tip()` the slot calls; the foe's bar isn't drawn in the preparation phase).

## Done
- Scripts/Gist.gd, WordsTuning.gd, Tuning/words.tres; Skill.gist + tip(); Behaviour.gist_parts + 85 behaviours; Glossary `{g:}`; Perception.details()/trained(); tag `trained` (Tactician, Strategist).
- Surfaces: SkillSlot, SkillEntry, SkillGrid, SkillWheel, SkillDetail, HUD.effect_icons (status_line()).
- Util/terms.gd gist, gist-check; skill.py check_gists, `gist` subcommand.
- Tests/gist_test.gd: shapes table (8 rows + gradient + status phrase + no digits), details truth table (8 rows). Mutations: training ignored -> 3 fail; rank ignored in degrees -> rally III fails. Reverted.
- Tests changed: hud_test.test_self_evaluation_ui (viewer int 16: it reads the numbers), skills_test.test_flags_described (compares tip(), so a gist counts as said).

## Next
- Nouns for the 18 weak stats, or fold them (stage B). Decide the AP/cost question (call 9).
