# Plan: the unbuilt systems

How to build what's still open in `docs/todo/systems.md`, plus the systems the class, item and monster entries depend on. Each phase unlocks content that is already designed, so a phase ends with something playable, not just plumbing.

Each system lists:
- **Approach:** where it goes in the code.
- **Unlocks:** what content it enables.
- **Blocked by:** the open questions (`?N`) to answer before it's built. Systems with no questions can start at once.
- **Size:** S is under a session; M is about a session; L is several sessions.

Every system gets a test file in `Tests/` like the existing ones, and its entries move from `docs/todo/` to `docs/done/` when it's finished.

## The round of 2026-11-09: silhouettes, glow, downed units, command skills, exhaustion

Six pieces of work, each built in its own worktree and merged in turn. The first four share no design and run side by side; the last two wait on them. Each has a question number for the calls made on judgement (`todo.md`).

| # | Work | What it is | Waits on | Tests | ? |
| --- | --- | --- | --- | --- | --- |
| A | **Silhouettes and glow** | Black shapes only for what might be a "monster in the brush": a suspected hider, or a unit in darkness or fog. Never an ally in ordinary conditions; a unit in broad daylight the viewer can't identify looks like any other. The faction glow gets four strengths, used by every skill and by commanding: barely (can't be reached), somewhat (reachable after a move that isn't certain), mostly (a certain move brings it in range; clicking makes the move and acts), fully (in range now). Allies out of command range keep their colour with a weaker glow. | — | `hud_test.gd` | 84 |
| B | **Downed** | One Downed condition (down but not out): HP runs below 0 while downed, to a limit of 20% max HP x rank; past it the unit dies. *Tenacity* (Adventurer, Fighter; passive): at 0 HP it lingers downed for rank rounds. *Grudge* (Berserker, low tier): downed, it keeps acting for rank rounds; more than rank actions, or a round ended without a melee attack, and it dies. Healed back above 0, a downed unit is saved (`Battle.rescued()` pays XP). | — | `downed_test.gd` | 85 |
| C | **Command skills and trinkets** | The limits stay at least 1 at low charisma; leadership skills and items stand in for talent. *Strategist*: rank more units a turn. *Tactician*: rank more orders per unit. Trinkets *Strategy Guide* and *Tactician's Playbook* do the same by rank. A Legendary rarity (4x the resources to rank up); *Grand Design*, legendary: +1 cha mod a rank when commanding. | — | `command_test.gd`, `items_test.gd` | 86 |
| D | **Exhaustion** | Each use of a skill in a round raises the next use's cost, AP and resource alike. Full weight on the skill used, half on the rest of its broad kind (physical, technical, mental). A channeled skill counts as one cast however long it's held. A unit recovers one use of each skill a turn; resting recovers its con mod more, or a fraction of a use at con mod 0 or less (at -3, one more every 4 turns rested). | — | `exhaustion_test.gd` | 87 |
| E | **Skill tooling, Kick, CLAUDE.md** | Once Downed is in: a tool (and an agent skill for using it) that takes the repeated, high-friction steps out of adding a skill. Tried on *Kick*: an attack at rank range whose effects depend on the tile between kicker and target. Then CLAUDE.md gets under four lines on how skills are composed. | B | `kick_test.gd` | 88 |
| F | **Clairvoyance** | An Arcalís and Cleric spell, channeled: it pings the silhouettes of unseen foes within the caster's wisdom + rank, building suspicion over the area but telling no more than where they are. Each turn end it's held it updates the places and gains a rank. | A | `clairvoyance_test.gd` | 89 |

**Status.** A to D are built (rows under "Built since"; the pieces' own notes in `docs/plans/`). E and F are built too (487 tests, 0 failed after the merge). Suspicion marks, channels with Jam, and Stamina are built too (38360 checks, 525 tests, 0 failed after the merge); then sight by unit, Focus and Stamina's recovery (38408 checks, 535 tests, 0 failed after both merged); then resources as toggles and the siphon, Overcharge and Sorcerer work (41663 checks, 565 tests, 0 failed after both merged). Then the 2026-11-12 answers, built 2026-11-14: item ranks, tapped and Stun, the small notes, recovery, one god system, Battle UI v2 (as `docs/plans/ui-v2.md`), and rescue (42616 checks, 648 tests, 0 failed after all merged; ?118 to ?124). Then, the same day, six more: tag colours and trim, the Slayer skills, fixes, HUD markers, Pace (which finishes Battle UI v2) and AI support (?125 to ?130). Then two more: skill terms, the cost calculator and modifiers, and the forecast (?131, ?132); `r-route` and `r-param` follow on branches (in progress).

## Built since the plan was written

Answers to ?4, ?7, ?9, ?17, ?22, then ?23 to ?44 unblocked these. They're in `docs/done/`, each with its test file.

| Was | System | Tests |
| --- | --- | --- |
| 1.4 | Disabled skills (Brainfog) | `brainfog_test.gd` |
| 4.11 | Reserve generalisation: reserves from passives, whole-cost payment, refills, skills that need a reserve (Sweet Nothings) | `warlock_test.gd` |
| 4.12 | Energy damage (Smite) | `astral_test.gd` |
| 4.13 | Channeled skills (Metea) | `astral_test.gd` |
| 4.14 | Pillar skills | `brainfog_test.gd` |
| 5.15 | Item effects and a max HP effect | `items_test.gd` |
| 5.16 | Trinket slot (skills on items still to come) | `items_test.gd` |
| 5.17 | Equipping items, from the character sheet (equipping skills still to come) | `items_test.gd` |
| 5.18 | Drops, spoils and rewards | `items_test.gd` |
| 6.23 | Persona descriptors (intention, strategy) | `astral_test.gd` |
| 7.27 | Shared tier 1 row | `warlock_test.gd` |
| 7.29 | Warlock: Elmon's path (Hogel's is a stub) | `warlock_test.gd` |
| 8.33 | Hearts, revival, summoning | `hearts_test.gd` |
| 8.34 | Uncontrolled allies | `hearts_test.gd` |
| 8.35 | Astral Envoy: the Princess, Regeneration Probes, shades, the arena | `astral_test.gd`, `hearts_test.gd` |
| — | Coordinate's pooled reads (part of 6.26) | `coordinate_test.gd` |
| — | Effect arcs, damage dealt, either-side skills (wauaw) | `warlock_test.gd` |
| 13 | Starting items, item AP, potions | `kit_test.gd` |
| 20 | Vision through the player's unit (Synergy still to come) | `hud_test.gd` and the rest, unchanged |
| — | Skill attributes (range, rank, opening AP), level effects, sealed and cursed slots, pinned pillars | `kit_test.gd`, `slots_test.gd` |
| — | Sweet Nothings toggle, one patron, cha for wis | `warlock_test.gd` |
| — | Star lattice, Starmen and Starmotes, neutral sides | `stars_test.gd` |
| — | Last stands, Level Down, Death | `last_stand_test.gd` |
| — | Red Spinel Ring, the player down, Synergy | `revive_test.gd` |
| — | Smite by god, Level Up, levels taken back, tier gates | `smite_test.gd` |
| — | Allies and companions, Dagger initiative | `allies_test.gd` |
| 22 | Warlock, the rest: Chant, Hogel's path (Gasp, Breathtaking, Irradiate) | `hogel_test.gd` |
| — | Cleric (Luun, Sol), Synergy's range, Quartz Ring | `hogel_test.gd` |
| — | Humble, Hogel's rest, Sol's path, Igna and Aetha | `sol_test.gd` |
| 1.2 | Effect strength set when cast (Rejuvinate's decay, `Effect.by_mod`) | `paladin_test.gd` |
| 2.4, 2.5 | Pushes and teleports (Send Off) | `moves_test.gd`, `paladin_test.gd` |
| 5.15 | Investigating on contact | `moves_test.gd` |
| 6.23 | Fighter roots: Protector (Shields Up!, Obstruct, Interdict, Turtle Tactics), Slayer (Jugular); Interject, Snapping Turtle, Warcry, Inspire, Sundering, Silent Strike stubbed | `fighter_test.gd` |
| 6.24 | Paladin roots: Divinity: Eros (Rejuvinate, Send Off, Lovely Caster, Impassioned Fighter), Idealism, Prowess; Final Act and Gallantry stubbed | `paladin_test.gd` |
| — | Executes on any contest, bracing on investigations, hiding and last stands | `check_test.gd`, `bracing_test.gd` |
| — | Wizard and Mage trees laid out, their new skills stubs (?70); the tab row wraps | `casters_test.gd` |
| — | Skill icon boxes, ?? for AI designs, trees picked on the class tab, Wizard Dabblings (?71) | `casters_test.gd`, `paladin_test.gd`, `hud_test.gd` |
| 1.3, 2.7 | Water depth, Flood, grappling and drowning apart (?72) | `water_test.gd` |
| — | The Undine (?73) | `undine_test.gd` |
| 7.27 | Infernal Meadows: maps generated around the party, spawn formations, sight by wisdom, area difficulty, the battle camera; Gamut's Tower (?74) | `meadows_test.gd` |
| — | Key rebinds; Rift's domains and Emergency Exit's pockets (?75) | `keybinds_test.gd`, `pockets_test.gd` |
| — | Sight in every battle and hunting; borrowed trees; Rift unchanneled (?76) | `sight_test.gd`, `casters_test.gd`, `pockets_test.gd` |
| 7.27 | Gamut's Tower walkable, a floor per difficulty; dungeon menus (?77) | `tower_test.gd` |
| — | Eros for Clerics, caster trees from any class, class features (?76) | `hogel_test.gd`, `casters_test.gd` |
| — | Levels: XP from BST and level, n log n requirements (?78) | `level_test.gd` |
| — | Levels revised: (BST + level) / 7, shared near the fall, XP for revivals, once each, cap 20 (?79) | `level_test.gd` |
| — | Units in their own colours, drained by AP, grey once uncommandable; command limits by cha mod (?83) | `hud_test.gd`, `command_test.gd` |
| — | Discipline; the Ranger (Nature trees, Natural Talent); the Druid (biomes, guest trees, Beastshape); shared skills reached tree by tree (?80, ?81, ?82) | `nature_test.gd` |
| A | Silhouettes and the four strengths of glow (?84) | `hud_test.gd` |
| B | Downed; Tenacity and Grudge (?85) | `downed_test.gd` |
| C | Command skills and trinkets: Strategist, Tactician, Strategy Guide, Tactician's Playbook, Grand Design, Legendary rarity (?86) | `command_test.gd`, `items_test.gd` |
| D | Exhaustion (?87) | `exhaustion_test.gd` |
| — | wt29: Soulforge `hold` verified against `FolkItems.fits` (no code fix), two `soulops_test` rows (?989) | `soulops_test.gd` |
| E | Skill tooling (`Util/skill.py`, the behaviour seam), Kick, CLAUDE.md (?88) | `skills_test.gd`, `kick_test.gd` |
| F | Clairvoyance (?89) | `clairvoyance_test.gd` |
| — | Suspicion marks: a "?" and a "!" in plain view, black only for the concealed (?84, ?96) | `hud_test.gd` |
| — | The universal channel rule, helpless ends a channel, Jam (?85, ?89, ?97) | `jam_test.gd`, `clairvoyance_test.gd`, `downed_test.gd` |
| — | Exhaustion kinds by tree, the general share, Stamina, Move ?? (?87, ?98) | `stamina_test.gd`, `move_test.gd`, `exhaustion_test.gd` |
| — | Sight by unit (?96, ?99) | `hud_test.gd` |
| — | Focus, Stamina recovering, Jam draining Focus, Fixation ?? (?97, ?98, ?100) | `focus_test.gd`, `stamina_test.gd`, `jam_test.gd` |
| — | Mana and Stamina as toggles, two bars, switching as a channel (?116) | `resources_test.gd` |
| — | Siphon, Overcharge, Energy Transfer, Powerful's grants, the Sorcerer (?117) | `siphon_test.gd`, `sorcerer_test.gd` |
| — | Rarity rank costs, `enchanted`, `honed` (?97, ?118) | `quality_test.gd`, `items_test.gd` |
| — | Tapped, helpless, Stun, Mindless Fury, Drone (?119) | `stun_test.gd`, `mindless_fury_test.gd`, `drone_test.gd` |
| — | Meditate, Telepathy, Word to the Wise, severe, bump recon, Discipline, Pike (?120) | `telepathy_test.gd`, `word_to_the_wise_test.gd`, `pike_test.gd`, `aquatic_test.gd` |
| — | Burnout, Recovery Endurance, Energize, Heal, Megaheal (?121) | `burnout_test.gd`, `energize_test.gd`, `megaheal_test.gd` |
| — | One god system, Warlock pacts and burns, efficiency stacks, Ranger capstones (?122) | `god_slots_test.gd`, `bargaining_test.gd`, `quarry_test.gd` |
| — | Battle UI v2: intent, slot, hover rows, glow, will-consume bars, foresight, wordless signals (?123) | `hud_test.gd` |
| — | Resuscitate, Intervention, Borrowed Time, friendly fire (?124) | `resuscitate_test.gd`, `intervention_test.gd`, `borrowed_time_test.gd`, `friendly_fire_test.gd` |
| — | Tag colours and trim (?125) | `tag_colors_test.gd` |
| — | Slayer skills: Gank, Peel, Poach, Sutemi, Spike, Hitch, Bludgeon, Slam Jam (?126) | `slayer_test.gd`, `gank_test.gd`, `poach_test.gd` |
| — | Fixes: end_turn pass, helpless reactions, God constants (?127) | `turn_test.gd`, `helpless_test.gd` |
| — | HUD markers (?128) | `hud_markers_test.gd` |
| — | Pace: handover, hurry, collapsed log (?129) | `pace_test.gd` |
| — | AI support: restoring, support, switching, Focus, Clairvoyance (?130) | `ai_support_test.gd` |
| — | Skill terms, cost calculator, modifiers and emblems (?131) | `modifiers_test.gd` |
| — | Forecast: map pips, foresight, trap estimates, HELP reads restores (?132) | `foresight_test.gd`, `hud_test.gd` |
| — | Parameterizing skills; Clairvoyance's pings a behaviour (?133) | `param_test.gd` |
| — | Routing through the modifier reader (?134) | `route_test.gd` |
| — | Item icons (?135) | `item_icons_test.gd` |
| — | Small UI items (?136) | `ui_small_test.gd` |
| — | Paths round hazards (?137) | `path_test.gd` |
| — | AI tactics: hit chance, Focus, Resuscitate, Kick's tiles, Grudge (?138) | `ai_tactics_test.gd` |
| — | Tile marks, Warcry, damage for moving (?139) | `marks_test.gd`, `warcry_test.gd`, `per_tile_test.gd`, `regain_test.gd` |
| — | Reactions and interrupts: Interject, Gallantry, Final Act, Snapping Turtle (?140) | `reaction_test.gd`, `interject_test.gd`, `gallantry_test.gd`, `final_act_test.gd`, `snapping_turtle_test.gd` |
| 1 | Checks and contests (?141) | `check_test.gd`, `hud_test.gd`, `haluca_test.gd`, `intervention_test.gd` |
| 8 | Facing (?142) | `facing_test.gd` |
| 11 | Skills on items (?143) | `item_skills_test.gd` |
| — | Test and logic consolidation (?144) | `sweep_test.gd`, `effect_stats_test.gd`, `capstones_test.gd`, `displace_test.gd`, `whole_test.gd`, `runner_test.gd` |
| 14 | Saving (?145) | `save_test.gd` |
| 6 | Fear, shove and entrance (?146) | `forced_test.gd` |
| — | Item tool (?147) | `tooling_test.gd` |
| — | Polish: describe_as, facing cue, earlier-total rolls, decay (?148) | `sweep_test.gd`, `hud_test.gd`, `check_test.gd`, `paladin_test.gd` |
| — | Reaction and marks gaps (?150) | `reaction_test.gd`, `gallantry_test.gd`, `per_tile_test.gd`, `marks_test.gd` |
| — | Price rebates (?151) | `poach_test.gd` |
| 17 | Dissonance by distance (?152) | `persona_test.gd` |
| — | Forced unshape (?153) | `slayer_test.gd` |
| — | Bio text (?154) | `bio_test.gd` |
| — | Item icons on the card and spoils (?155) | `item_icons_test.gd` |
| — | Test tidy and the `_lose_cover` rename (?156) | `hud_test.gd`, `sweep_test.gd` |
| — | Warcry's foe picker, a pick-N aim mode (?157) | `warcry_test.gd` |
| — | Save follow-ups (?158) | `save_test.gd` |
| 16 | AI search clues (?159) | `evidence_test.gd` |
| — | Param tail and the `missed` hook (?160) | `route_test.gd` |
| — | Look-over (?161) | `bio_test.gd` |
| — | AI prices what it ignores (?162) | `ai_tactics_test.gd` |
| 12 | Equipping skills (?163) | `equip_test.gd`, `save_test.gd`, `sweep_test.gd` |
| — | Checks tail and rebate affordability (?164) | `poach_test.gd`, `last_stand_test.gd`, `bracing_test.gd`, `check_test.gd` |
| — | Equip follow-ups (?165) | `equip_test.gd` |
| — | Tooling guards (?166) | `slam_jam_test.gd`, `tooling_test.gd` |
| — | AI support 2: Move, wear, help orders (?167) | `ai_tactics_test.gd`, `move_test.gd`, `ai_support_test.gd` |
| — | HUD glow and Guide (?168) | `hud_test.gd`, `ui_small_test.gd` |
| — | Param rest (?169) | `route_test.gd` |
| — | Forced moves: forecast and AI (?170) | `forced_test.gd`, `ai_tactics_test.gd` |
| — | Warcry's default-pick preview (?171) | `warcry_test.gd` |
| — | Guide rings and check tests (?172) | `check_test.gd` |
| — | AI tuning: Defense through a lie, Grudge retreat (?173) | `hud_test.gd`, `ai_tactics_test.gd` |
| — | Path foresight (?174) | `path_test.gd`, `facing_test.gd`, `marks_test.gd` |
| 27 | Unbounded maps, camera and spawning (?175) | `meadows_test.gd` |
| — | AI walks: heal wear, shove positioning, route() retreats, Grudge approach (?176) | `ai_tactics_test.gd` |
| — | AI sim and tuning (?177) | `Tests/sims/ai_sim.gd` (outside the suite) |
| — | AI findings: hunt-still, Poach, line-up test, retreat tie-break (?178) | `evidence_test.gd`, `ai_tactics_test.gd` |
| — | Meadows tails: tally, edge-pan, cheaper summon (?179) | `meadows_test.gd`, `hud_test.gd` |
| — | Dictionary and glossary (?180) | none (docs) |
| — | Skeleton and Mortis Arcalís (?181) | `summon_test.gd` |
| — | Deathlust, the `neutralized` and `wearing` hooks (?182) | `deathlust_test.gd` |
| — | Big sims and AI cost budgets (?183) | `sims_test.gd`, `Tests/sims/` |
| — | Traits: the `trait` tag, suppression, HUD column (?185) | `equip_test.gd` |
| — | Glance, Backstab, Glancing Strike, Heavy Strike (?186) | `check_test.gd`, `heavy_strike_test.gd` |
| — | Test stubs, Option A (?187) | none (tooling) |
| — | Facing by move or aim (?188) | `facing_test.gd`, `displace_test.gd` |
| — | Striking Features and Intellect, `attack_stat` (?189) | `general_test.gd` |
| — | Cost profiles (?190) | `costs_test.gd` |
| — | Parameterizing the concrete skills (?191) | `param_test.gd` |
| — | Intentional facing, `shove` and `cc` (?192) | `facing_test.gd`, `displace_test.gd`, `forced_test.gd` |
| — | Per-use strike rules, Chaser (?193) | `check_test.gd`, `heavy_strike_test.gd`, `chaser_test.gd` |
| — | Traits by tooling, Skill Slot +1 (?194) | `equip_test.gd` |
| — | Exhaustion retune, Burnout, Recovery Endurance, Deathlust (?195) | `exhaustion_test.gd`, `recovery_endurance_test.gd`, `deathlust_test.gd` |
| — | Lent skills: enchant, `equipment` armor, prerequisites (?196) | `lent_test.gd` |
| — | Summoned AP, Wake and Rake (?197) | `summon_test.gd` |
| — | Cram and caster bonus slots (?198) | `equip_test.gd` |
| — | Student tree composed into the Caster tree (?199) | `general_test.gd`, `hud_test.gd` |
| — | Power Armor, Scrap Plating, armor slots (?200) | `plating_test.gd` |
| — | Coyote Charm and Scepter, disable and slay hooks (?201) | `coyote_charm_test.gd` |
| — | Strike tag, Chaser's chain, `friction` (?202) | `check_test.gd`, `heavy_strike_test.gd`, `chaser_test.gd`, `fighter_test.gd` |
| — | Density eligibility and `no_density` (?203) | `param_test.gd`, `skills_test.gd` |
| — | Balance knobs: `scaling`, β and d tags (?204) | `param_test.gd`, `kick_test.gd` |
| — | Aggressive tagging, `Cast.put()`, impact reads (?205) | `param_test.gd`, `water_test.gd` |
| — | AI prices cc, friction and pooled blows (?206) | `ai_tactics_test.gd` |
| — | Lapses saved (?207) | `lent_test.gd`, `save_test.gd` |
| — | Student for Mages, Journeyman, `check_equipment` (?208) | `general_test.gd`, `lent_test.gd` |
| — | Burnout is Exhaustion (?209) | `exhaustion_test.gd` |
| — | Difficulty words (?211) | `param_test.gd` |
| — | Density: Clairvoyance, Send Off, Stoneskin (?212) | `param_test.gd` |
| — | Plating, friction and postponement in the AI and HUD (?213) | `plating_test.gd`, `ai_tactics_test.gd`, `coyote_charm_test.gd` |
| — | Equipment links: innate and optional (?214) | `lent_test.gd` |
| — | Multi-slot skills (?215) | `equip_test.gd` |
| — | Roster and Party, Save version 2 (?216) | `save_test.gd` |
| — | The AI casts Skeleton (?217) | `summon_test.gd`, `ai_sim.gd` |
| — | Facing in the glow (?218) | `hud_test.gd` |
| — | Studies UX and the top box (?219) | `prep_test.gd` |
| — | Bard: String Theory, Conductor, Symphony (?220) | `symphony_bard_test.gd` |
| — | Level in the glow (?221) | `hud_test.gd` |
| — | Preparation uses: Surveyor, Evaluator, Inquisitor (?222) | `prep_test.gd` |
| — | Placeholder art from utumno (?223) | `icon.py check` |
| — | Passive signage (?224) | `passive_signs_test.gd` |
| — | Widescreen hotbar and merged leads (?225) | `slot_columns_test.gd`, `sweep_test.gd` |
| — | Party size without the floor (?226) | `save_test.gd` |
| — | Harmony, unique names, ?? on tags (?227) | `harmony_test.gd`, `tag_colors_test.gd`, `save_test.gd` |
| — | Free lends and the band, Hollow Bones (?228) | `lent_test.gd`, `equip_test.gd` |
| — | Coloured and white icons (?229) | `skills_test.gd` |
| — | Band names, tall multi-slot button, spans kept whole (?230) | `slot_columns_test.gd`, `equip_test.gd` |
| — | The AI: Deathlust relief, plate tolls, crit loops, cc dread (?231) | `deathlust_test.gd`, `plating_test.gd`, `chaser_test.gd`, `ai_tactics_test.gd` |
| — | First Chair forecast, Cadence shown, rounding on heals and the log (?232) | `harmony_test.gd`, `passive_signs_test.gd` |
| — | Prep tests, packs, hostnear, AI.LOST, item icons (?233) | `prep_test.gd`, `plating_test.gd` |
| — | Party members' outfits (?234) | `save_test.gd` |
| — | Disturbance and Disturbed (?235) | `disturbed_test.gd` |
| — | Icon states (?236) | `brainfog_test.gd`, `skills_test.gd` |
| — | Siren: Seaborn, only_on, betrayal (?237) | `aquatic_test.gd` |
| — | Undead, Restless Dead, soft cap (?238), Grave Aura (?240) | `undead_test.gd`, `summon_test.gd` |
| — | The band's columns (?241) | `hud_test.gd`, `slot_columns_test.gd` |
| — | Party solo, pack loot (?242) | `save_test.gd`, `plating_test.gd` |
| — | AI turn cost (?243), plate lapse and Deathlust log (?244) | `ai_tactics_test.gd`, `deathlust_test.gd`, `plating_test.gd`, `chaser_test.gd` |
| — | AI turn cost, stretch caches (?245) | `ai_tactics_test.gd` |
| — | Opportunist (?246) | `reaction_test.gd` |
| — | shows_boon and Restless Dead chip (?247) | `undead_test.gd`, `hud_test.gd` |
| — | Typing, 27 declarations (?248) | the whole suite |
| — | AI turn cost, the cast (?250) | `ai_tactics_test.gd` |
| — | Icon check without the import cache (?251) | `tooling_test.gd` |
| — | The AI weighs Opportunist (?252) | `ai_tactics_test.gd` |
| — | The AI prices Opportunist's cost, `_line_up`, `_retreat` (?253) | `ai_tactics_test.gd` |
| — | AI turn cost, the warm read (?254) | `ai_tactics_test.gd` |
| — | The investigation layer rebuilt: unseen hit, Detective, Ambush (?255) | `suspicion_test.gd`, `ambush_test.gd` |
| — | Calm followers drill, a frame per unit (?256) | `ai_tactics_test.gd` |
| — | Turn budget 200 ms, outcome checks for the digest (?257) | `busy_fight` |
| — | Tests loosened and consolidated (?258) | the suite |
| — | A cheaper fresh museum (?259) | the suite |
| — | Far reads and the far turn (?260) | `ai_tactics_test.gd` |
| — | Detective observes, tile word (?261) | `suspicion_test.gd` |
| — | The AI waylays with Ambush (?262) | `ambush_test.gd` |
| — | Opportunist shared Energy (?263) | `ai_tactics_test.gd` |
| — | The AI prices suspected tiles (?264) | `path_test.gd` |
| — | A crowd's cheaper turn (?266) | `ai_tactics_test.gd` |
| — | The Astral Nexus, Power Star (?267) | `tower_test.gd` |
| — | Test segments, risk tier (?268) | `sims_test.gd` |
| — | Ambush as the first roll, Sally, Ambush Fusillade (?269) | `ambush_test.gd` |
| — | Ramut's tree with Ire (?270) | `god_slots_test.gd` |
| — | Vindictive, flirty, pop-ups, `Command.skilled` (?271) | `bio_test.gd`, `ai_tactics_test.gd` |
| — | Herds, `Ranks` (?272) | `ai_tactics_test.gd` |
| — | Auto-equip explicit, `sync_bar` (?273 to ?277) | `equip_test.gd` |
| — | `reverse` crash: `Test.hud()` leak, runner sweep (?278, ?279) | `meadows_test.gd` |
| — | HScroll, the class picker (?280) | `hscroll_test.gd` |
| — | Combat camera gestures, elliptical edge-pan (?281) | `meadows_test.gd` |
| — | Leak list `Tests/leaks.txt` (?282) | the runner |
| — | Nexus circuit, Power Siphon (?283, ?284) | `tower_test.gd`, `stars_test.gd` |
| — | Flex trees, Scout (?285, ?286) | `general_test.gd` |
| — | Astral void, Hop, Floaty, starmen tempers (?288 to ?291) | `hop_test.gd`, `stars_test.gd` |
| — | Jester, inverted page, Jovia (?292 to ?296) | `general_test.gd` |
| — | Fog of war (?297, ?298) | `sight_test.gd` |
| — | Monster class, free path (?299 to ?301) | `monster_test.gd` |
| — | Thesis of Theseus, choice picker (?302 to ?306) | `thesis_of_theseus_test.gd` |
| — | `skill.py` intensity and undeclared fields (?307 to ?309) | `Util/skill.py check` |
| — | The AI prices Power Siphon (?310 to ?312) | `stars_test.gd` |
| — | HUD chips for `Bio.also` (?313, ?314) | `hud_test.gd` |
| — | The AI reads the fog (?315, ?316) | `sight_test.gd` |
| — | NPCs take flex trees (?317, ?318) | `general_test.gd` |
| — | The fog freezes terrain (?319) | `sight_test.gd` |
| — | Monsters pick a path and spend points (?320, ?321) | `monster_test.gd` |
| — | Undead ?? per-rank pierce (?322) | `monster_test.gd` |
| — | Elemental Strike on the shared picker (?323, ?324) | `general_test.gd` |
| — | Floaty does not stall (?325, ?326) | `stars_test.gd` |
| — | The AI weighs Power Siphon's gain (?327, ?328) | `stars_test.gd` |
| — | A foe's further tempers as chips (?329) | `hud_test.gd` |
| — | The AI marks ground walked past (?330) | `sight_test.gd` |
| — | The fog freezes ground effects (?331 to ?333) | `sight_test.gd` |
| — | Menus scroll vertically (?334 to ?336) | `vscroll_test.gd`, `hscroll_test.gd` |
| — | Sprite sheet extractor (?337 to ?339) | `tooling_test.gd` |
| — | Unit state animations (?340 to ?343) | `anim_test.gd` |
| — | Objective panel and fading tile pane (?344 to ?346) | `hud_test.gd` |
| — | Undead rank: instant death and healing (?347, ?348) | `monster_test.gd` |
| — | Pointer hold-off, focus and right-click focus (?349 to ?351) | `hud_test.gd` |
| — | AI foresight: heal, plea, command (?352, ?353) | `ai_tactics_test.gd` |
| — | Autospec by bio, Spec Automatically, Hard (?354 to ?357) | `autospec_test.gd` |
| — | Sprite extractor `--min-size` 4 (?358) | `tooling_test.gd` |
| — | Self-help books, Read, tweaks, new tempers (?359 to ?366) | `books_test.gd` |
| — | Mid-fight autospec save (?367) | `autospec_test.gd` |
| — | AI units read books (?368) | `books_test.gd` |
| — | Astral signal field, Stardust, Nexus platforms (?369, ?370) | `astral_test.gd`, `stars_test.gd`, `tower_test.gd` |
| — | Negative Energy and seal (?371, ?372) | `resources_test.gd` |
| — | Starpower and Mana Resonance (?373, ?374) | `resources_test.gd`, `stars_test.gd` |
| — | Starbuilding tree, Starway (?375, ?376) | `starbuilding_test.gd` |
| — | Starchitect bar, Starnest (?377, ?378) | `starbuilding_test.gd` |
| — | HUD signal readout, Stardust arc, locked marker (?379) | `hud_test.gd` |
| — | Mending by the signal field, mid-walk Starway (?380, ?381) | `stack_test.gd`, `stars_test.gd`, `starbuilding_test.gd` |
| — | Bridge fall, AI reads star terrain (?382, ?383) | `starbuilding_test.gd` |
| — | Second-bar fixes, screenshot pass, skills grid fix (?384, ?385) | `starbuilding_test.gd`, `hud_test.gd` |
| — | Skills grid opens at the highest learned tier, chained Starways, bar re-shot (?390 to ?392) | `hud_test.gd`, `starbuilding_test.gd` |
| — | Ctrl to land on void, the siphon Con check (?393, ?394) | `hop_test.gd`, `stars_test.gd` |
| — | Nexus layout and rare Starnest, fog ranks (?395, ?396) | `tower_test.gd`, `meadows_test.gd` |
| — | Tempers (flippant, Power Hungry, Ire, Princess), group AI, Assault (?397 to ?399) | `stars_test.gd`, `exhaustion_test.gd`, `ai_tactics_test.gd`, `warcry_test.gd` |
| — | Enmity renamed, Starpower regenerates like Mana (?400, ?401) | `resources_test.gd`, `stars_test.gd` |
| — | Ambush as a base mechanic, Backstab, `directional` (?402) | `ambush_test.gd`, `backstab_test.gd` |
| — | Knave, Ruffianism, Snatch (?403) | `snatch_test.gd` |
| — | Pet, Field Training and the Dog (?404, ?405) | `pet_test.gd`, `field_training_test.gd`, `command_test.gd` |
| — | Wary, Hypervigilance, Paranoia (?406) | `wary_test.gd` |
| — | Bonds, perceiving without understanding (?407, ?408) | `bonds_test.gd`, `perceive_test.gd` |
| — | Grievance (?409) | `grievance_test.gd` |
| — | Seeded fights repeat, `Battle.luck` (?410) | `perceive_test.gd` |
| — | Bond emotes, a sheet tie row (?411) | `bonds_test.gd` |
| — | The AI casts Grievance and Paranoia (?412) | `ai_curses_test.gd` |
| — | The Druid's pet, the Dog (?413, ?414) | `field_training_test.gd`, `pet_test.gd` |
| — | AI prices Hypervigilance, party tie rows (?415, ?416) | `ai_curses_test.gd`, `bonds_test.gd` |
| — | Hybrid checks, Brain Drain, fog looks, unrestricted targeting, temper parameters (?417 to ?421) | `hybrid_test.gd`, `brain_drain_test.gd`, `sight_test.gd`, `hop_test.gd`, `bio_test.gd` |
| — | Information table, Numbing, Fireball, Brainfog tile and Fogbank, emote symbols (?422, ?424 to ?427) | `perceive_test.gd`, `numbing_test.gd`, `fireball_test.gd`, `fogbank_test.gd`, `bonds_test.gd` |
| — | Evade, Rest Efficiency, dex dodge, hybrid adoption, Meadows Dogs, fog gloom (?428 to ?433) and the Generator rename (?423) | `evasive_technique_test.gd`, `wary_test.gd`, `dex_dodge_test.gd`, `ai_tactics_test.gd`, `opportunist_test.gd`, `sight_test.gd` |
| — | Recalls, temper tuning resource, squads (?434 to ?436); judged HP, effects, near miss and recalls wired in (?437 to ?445) | `recall_test.gd`, `bio_test.gd`, `meadows_test.gd`, `perceive_test.gd`, `fireball_test.gd` |
| — | Resting HP, Opportunistic rename, forecast dodge, spawn luck, memory tiers, swarm shortcuts (?446 to ?451) | `wary_test.gd`, `opportunist_test.gd`, `dex_dodge_test.gd`, `meadows_test.gd`, `recall_test.gd`, `ai_tactics_test.gd` |
| — | Bellows, Demon tree, Surge, Dark Form, Lurch, frail, Tuning constants, commander promotion, Scout, Glossary terms, near-miss paths, HUD panel, test health (?452 to ?465) | `bellows_test.gd`, `scout_test.gd`, `ai_tactics_test.gd`, `glossary_test.gd`, `fireball_test.gd`, `tooling_test.gd` |
| — | Polish rounds 2 and 3: tooling, Glossary links, left card scroll, AI reads the dex dodge, predator tag (?466 to ?475) | `hud_test.gd`, `dex_dodge_test.gd`, `meadows_test.gd`, `stars_test.gd` |
| — | Wave 32: sprite split, heads, placeholders, camera, Olent, Meadows Lakes and Reeds, Sting, true colors, prediction budget, encounter polish (?476 to ?492) | `olent_test.gd`, `reeds_test.gd`, `venomous_sting_test.gd`, `prediction_test.gd`, `ai_tactics_test.gd`, `meadows_test.gd` |
| — | Wave 33: scoped prediction budget, armies and partner control, sprite recategorizing, skill design rules, the Olentian Incursion (?493 to ?505) | `prediction_test.gd`, `army_test.gd`, `incursion_test.gd` |
| — | Wave 35: camera settings and reset key, the Skills bar, Party window and AP bar, judgement tiers and the hexagon, prediction blur, Tea Talk and rest skills, Sirens and Illusion spells (?515 to ?541) | `pan_zoom_test.gd`, `skills_bar_test.gd`, `judgement_test.gd`, `prediction_test.gd`, `tea_talk_test.gd`, `rest_test.gd`, `illusion_test.gd` |
| — | Wave 36: evaluation by stat and Trained Eye, terrain (Weeds, Foliage, temples, gravity rank), rank-scaled behaviours and Defiant, tag-driven armies and Hexbinder, tick counters and the compact left card, the sprite review tool (?546 to ?569) | `judgement_test.gd`, `reeds_test.gd`, `incursion_test.gd`, `bio_test.gd`, `army_test.gd`, `tick_counter_test.gd`, `hud_test.gd` |
| — | Wave 37: walking paid in AP only, the layered AP bar, Con AP and the Athlete tree, estimation skews, prediction confirm time and Trailblazer, neutral bonds, art names (?570 to ?592) | `movement_test.gd`, `skills_bar_test.gd`, `athlete_test.gd`, `estimation_test.gd`, `prediction_test.gd`, `olent_test.gd` |
| — | Wave 38: generals with source armies, editor ranges and earned Loyal, Sprite FX and death effects, Illusion spells with Subtle, Anticipation, Illusion Damage, Anxiety, suggestion glow (?593 to ?624) | `army_test.gd`, `death_fx_test.gd`, `illusion_test.gd`, `danger_zone_test.gd`, `prediction_test.gd`, `illusion_damage_test.gd`, `anxiety_test.gd`, `suggestion_test.gd` |
| — | Wave 39: stats collection and meta sim, Bedlam, pro-social weights, Arena, meta advice and hunches (?625 to ?643) | `stats_test.gd`, `social_test.gd`, `arena_test.gd`, `meta_advice_test.gd` |
| — | Wave 40: AI hot paths, one set-piece generator, boon suggestions, earned Loyal, burst effect (?644 to ?648) | `ai_tactics_test.gd`, `arena_test.gd`, `suggestion_test.gd`, `army_test.gd`, `bio_test.gd` |
| — | Wave 41: army strategies and Generalship, command skills and the strategy picker (?649, ?650) | `strategy_test.gd`, `orders_test.gd`, `army_test.gd`, `sweep_test.gd` |
| — | Wave 42: order costs, Bond, discovery and charts, the Librarium and Battlestack, the Demonologist and Skill Tomes, auto battle, AI command skills, illusion tiles, knobs onto Tuning, foresight, social damping, meta advice screens (?651 to ?664) | `orders_test.gd`, `army_test.gd`, `knowledge_test.gd`, `librarium_test.gd`, `battlestack_test.gd`, `tomes_test.gd`, `auto_battle_test.gd`, `mirage_test.gd`, `social_test.gd`, `prediction_test.gd`, `meta_advice_test.gd` |
| — | Wave 43: the script load cycle and a sim load guard, the demon pool, AI Pop and the stack badge, late sides getting a turn (?665 to ?667) | `tooling_test.gd`, `tomes_test.gd`, `battlestack_test.gd`, `auto_battle_test.gd`, `astral_test.gd` |
| — | Wave 44: Request and drones, Resolve (Mutual Respect, Resolute, Leader Among Men), Doom and evil, Settings tabs and pan curve, the Help menu (?668 to ?672) | `request_test.gd`, `resolve_test.gd`, `anxiety_test.gd`, `army_test.gd`, `doom_test.gd`, `pan_zoom_test.gd`, `ui_small_test.gd`, `hud_test.gd`, `glossary_test.gd` |
| — | Wave 45: the pan floor x8 and curve, an export preset, generated Help pages, the AI casting Doom, the Jammer's hunt and the Scanner's shared reads, the unease chip (?673 to ?678) | `pan_zoom_test.gd`, `meadows_test.gd`, `doom_test.gd`, `request_test.gd`, `hud_test.gd` |
| — | Wave 46: the shared Settings scene and the Entry Options button, assist credit, healing and mitigation counters, scenario and difficulty win rates (?679 to ?683) | `ui_small_test.gd`, `hud_test.gd`, `stats_test.gd` |
| — | Wave 75: fullscreen HUD space (dock left, one Auto), stat one-liners and psychopathic / anxious temperaments, Command rank / range / complexity, basic commands, Command and Marching Orders, Routine, Core, implied tags (?800 to ?802) | `hud_test.gd`, `temperament_test.gd`, `command_test.gd`, `orders_test.gd` |
| — | Wave 76: Recon rank and Trickery rank (wisdom in the recon net, charisma in a liar's rank, deceive margin 2, Hide III dex knack), recall [place|force], eye pips and rank rows, the dirty-set cache measured and declined (?803 to ?809) | `perception_test.gd`, `recall_test.gd`, `hud_test.gd`, `persona_test.gd`, `stars_test.gd`, `sweep_test.gd` |
| — | Wave 77: slop pass on the other screens, one bar (the right bar gone, the log a window, full screen with whole-pixel scaling), lures found per search, Vanishing Act III cha knack (?810 to ?813) | `tower_test.gd`, `focus_walk_test.gd`, `hud_test.gd`, `pace_test.gd`, `illusion_test.gd` |
| — | Wave 78: input schemes (desktop, console, mobile), the Skills bar layout Default / Left / Bottom, square bottom grid, slot numbers (?814) | `skills_bar_test.gd` |
| — | Wave 79: the risk icon and Certain Death, Reflex ?? and the `cast` reaction, Glare / Dread / Grave Sight ??, the summon tether and Dazed, Libranium and the Library phase 1, camera and bottom bar, shot driver, prep banner symbols (?815 to ?820) | `risk_death_test.gd`, `reflex_test.gd`, `glare_test.gd`, `summon_test.gd`, `library_test.gd`, `skills_bar_test.gd`, `prep_test.gd` |
| — | Wave 79 part 2: analytics and the skill-use sim, glyph icons and Leashbell ??, the journal, snapshots, undo and replays, Luun and Garbulon (fret, Unnerved ??, Phantom Pain ??), shared AI scoring fixes, Mindpalace and Strained ?? (?821 to ?827) | `analytics_test.gd`, `replay_test.gd`, `gods_test.gd`, `smite_test.gd`, `anxiety_test.gd`, `ai_tactics_test.gd`, `ai_support_test.gd`, `mindpalace_test.gd` |
| — | Wave 80: Luun's Intricacy ??, Long Night ?? and Complicate ??, undo follow-ups (pad undo, commanded replays), skill-use map scenarios, the cast as a plan (Stage A), WalkHall, quick cast and the Exhaustion split, Library phase 2 (?828 to ?834) | `intricacy_test.gd`, `long_night_test.gd`, `replay_test.gd`, `pad_test.gd`, `cast_plan_test.gd`, `quickcast_test.gd`, `library_test.gd` |
| — | Wave 81: the turn clock on real time and the HUD presentation queue, the AI budget on work time, shared AI paths for zones, guards, prayers and forms (and the recheck), Library follow-ups, undo restores orders, Intricacy and Long Night in the forecast, the quick-cast cost preview (?835 to ?841) | `clock_test.gd`, `combat_test.gd`, `ai_tactics_test.gd`, `long_night_test.gd`, `library_test.gd`, `replay_test.gd`, `hud_test.gd`, `cast_plan_test.gd`, `quickcast_test.gd` |
| — | Wave 82 to 83: cast rework Stage B part 1 (plan moments, `skill.py fold`, 14 folds, caster passives, the Strike rider; fields 107 to 93, Effect stats 169 to 157), Home and lettered builds, Library ideas, studies and papers (?842 to ?846) | `cast_plan_test.gd`, `gods_test.gd`, `coordinate_test.gd`, `fighter_test.gd`, `last_stand_test.gd`, `lure_test.gd`, `general_test.gd`, `stance_test.gd`, `items_test.gd`, `home_test.gd`, `ideas_test.gd`, `library_test.gd` |
| — | Wave 83 to 85: cast rework Stage B (`chain`, humble, flamecharmed, guard as tagged stats, evade, save_status, roll_tweak and jam folds: behaviours 113 to 107; the skill tweak and the Ring of Blue Blazes as data), Ideas in slices, never-cast balance 33 to 31, the guard-reach AI fix (?847 to ?852) | `sol_test.gd`, `fighter_test.gd`, `dex_dodge_test.gd`, `check_test.gd`, `numbing_test.gd`, `brain_drain_test.gd`, `slam_jam_test.gd`, `stun_test.gd`, `modifiers_test.gd`, `ideas_test.gd`, `ai_tactics_test.gd` |
| — | Wave 85 to 86: the layer family and on-hit riders folded (behaviours 107 to 106), debuff renewal (Interdict 3.3 to 1.3 casts) and the Ring in Loot/alabaster, Death's roll bonus and Humble's price (dominance 95 and 87% to 58-67%), XP on undo, glare tiers, the fang glyph, the plan hotbar, Reflex foresight, the tether price, Certain Death's replies (?853 to ?858) | `fogbank_test.gd`, `undine_test.gd`, `venomous_sting_test.gd`, `ai_tactics_test.gd`, `last_stand_test.gd`, `sol_test.gd`, `hud_test.gd`, `glare_test.gd`, `library_test.gd`, `reflex_test.gd`, `summon_test.gd`, `risk_death_test.gd` |
| — | Wave 86 to 87: timing tests robust to load (`Test.load_factor()`), the shared hotbar row and `Unit.bar_refusal`, studies from a pack, `chain.gd` owning its hit loop, `contest_rider`, `cast_paced()` for the player's orders, Level Down's roll bonus, the Gist lead; the cast rework (F281: A, C, B) complete bar the AI, tile and choice casts and threads (?859 to ?861) | `ideas_test.gd`, `sight_test.gd`, `stats_test.gd`, `autoend_test.gd`, `pace_test.gd`, `cast_plan_test.gd`, `clock_test.gd`, `last_stand_test.gd`, `gist_test.gd`, `general_test.gd`, `hitch_test.gd`, `snatch_test.gd`, `check_test.gd`, `hud_test.gd`, `library_test.gd` |
| — | Wave 87 to 88: Level Down -4 levels a hit with low costs (L5 duel 3% to 63%), timing mutation checks recorded (?862) | `last_stand_test.gd`, `stats_test.gd`, `autoend_test.gd`, `pace_test.gd` |
| — | UI check tool and the HUD layout pass with Adjust UI (PRs #2 and #4; ?863, ?864) | `ui_adjust_test.gd`, `autoend_test.gd`, `hud_test.gd`, `tooling_test.gd` |
| — | Wave 89 to 90: cast fill and feedback (the user's 2026-12-23 request): the reticle, the `Feedback` sound system and clock tint, `CastFill` with half-baked casts and Slapdash ??, the fill cues (?865 to ?869) | `reticle_test.gd`, `feedback_test.gd`, `cast_fill_test.gd`, `fill_cues_test.gd`, `tooling_test.gd` |
| — | Reticle contrast, the builder screens and kit (PR #5), global UI sound and controller feel, the Sound Lab (?870 to ?873) | `reticle_test.gd`, `builders_test.gd`, `ui_feel_test.gd`, `focus_walk_test.gd`, `sound_lab_test.gd` |
| — | The forges plan, `Pattern` and the Picker: the Crucible's hard requirements and six waves, targeting patterns as one atom, search in every kit list (?874 to ?876) | `pattern_test.gd`, `fogbank_test.gd`, `builders_test.gd` |
| — | Forges waves 1 and 2: the kit's history and drafts, player content (`Content.gd`), the Crucible hub, `ContentCheck` and the parity table (?877 to ?880) | `forge_kit_test.gd`, `content_test.gd`, `crucible_test.gd`, `content_check_test.gd` |
| — | Forges wave 2 to 3: the forge shell and its signals, the pixel canvas and icon editor, the kit wired to content, Trap and Rift as behaviours (?881 to ?884) | `forge_shell_test.gd`, `pixel_test.gd`, `content_check_test.gd`, `sweep_test.gd` |
| — | Forges wave 3 and 4: Skillforge v1, Worldforge's Tile and Set piece tabs (`SetPieces` from files), Soulforge v1 (Unit, Persona, Look), the forge keys and the Fibrous Tonic (?885 to ?888) | `skillforge_test.gd`, `worldforge_test.gd`, `soulforge_test.gd`, `keys_test.gd` |
| — | Forges wave 4 and 5: Worldforge's Map tab, Allforge v1, scenarios as data with `Play`, Soulforge species and facial hair (?889 to ?892) | `worldforge_test.gd`, `allforge_test.gd`, `scenarios_test.gd`, `species_test.gd` |
| — | Forges wave 5 and 6: the editor plugin, `skill.py wire` and `god build --recipe`; Channel and grip as behaviours; Journeyforge (?893 to ?895) | `forge_editor_test.gd`, `sweep_test.gd`, `astral_test.gd`, `water_test.gd`, `journeyforge_test.gd` |
| — | Forges wave 6: the unit card as `UnitCard.info_for` and in Soulforge, forge UI polish and Persona vocabularies, forge kit polish (?896 to ?898) | `unitcard_test.gd`, `soulforge_test.gd`, `allforge_test.gd`, `skillforge_test.gd` |
| — | Forges wave 7: recipes for unit, setpiece and journey, one icon publish (?899) | `forge_editor_test.gd`, `allforge_test.gd` |
| — | Cloud batch: Help pages for the cast fill, reticle, clock and Adjust UI; the deslop pass; Humble AP 6; Haluca cost 1; the dictionary audit; rank-I prayers (?903 to ?908) | `hud_test.gd`, `gods_test.gd`, `sweep_test.gd` |
| — | Wave 103: per-pid test folders, HUD tooltip deslop, Brain Drain's worth (?912 to ?914) | `forge_editor_test.gd`, `hud_test.gd`, `ai_tactics_test.gd` |
| — | PR 7: the Arena as a Home option, merged by the user (?915) | `Home.gd`, `ArenaScreen.gd`, `home_test.gd` |
| — | ase-import (main); PR 15 review + fix branches for the Duet (?916, ?917) | `Util/ase.py`, `Assets/imports/`; `origin/folk-review-fixes` |
| — | Folk branches for the Duet: perf, parity, code (?918; not on main) | `origin/folk-review-fixes-3`, `origin/folk-code-3`; `folk_test`, `folk_face_test` |
| — | Pattern lift, Tonic between battles, DOES hooks (?919) | `pattern_test.gd`, `keys_test.gd`, `content_check_test.gd` |
| — | Help kit page, Crucible scrolls, slop sweep (?920) | `sound_lab_test.gd`, `docs/help/builders.md` |
| — | Plain ContentCheck messages, Help for Home and Arena (?921) | `content_check_test.gd`, `docs/help/` |
| — | w106-checks: ui_check aim and tonic states, per-run drafts, reverse leak (?922) | `ui_check`, `forge_shell_test.gd`, `skillforge_test.gd` |
| — | folk-stable-4, folk class animation styles (?923, ?924; on main with PR 15) | `origin/folk-stable-4`, `origin/folk-classes-6`; `folk_test`, `folk_twohand_test` |
| — | w107-small: per-run drafts mark, ideas budget by work done (?925) | `Drafts.gd`, `ideas_test.gd`, `forge_kit_test.gd` |
| — | Soulforge 2 and tile parts: the two specs (?927, ?928) | `docs/plans/soulforge-2.md`, `docs/plans/tileparts.md` |
| — | ws1: `Ops` and `SoulOps` wave-1 verbs, `UnitStage ??` (?929, ?930) | `soulops_test.gd`, `soulforge_test.gd` |
| — | ws2: unit and persona verbs, `wear`/`hair`/`garb`/`hold` and `SoulDresser ??` (?931, ?932) | `soulops_test.gd`, `soulforge_test.gd` |
| — | ws3: Soulforge roster mode and the Home Tavern door, the Starter tab (?933, ?934) | `soulforge_test.gd`, `home_test.gd`, `prep_test.gd`, `save_test.gd` |
| — | wt1: tile parts and the composer, the `Ground ??` dual-grid layer, `TileOps ??` and the words CLI (?935 to ?937) | `tilecompose_test.gd`, `groundlayer_test.gd`, `tileops_test.gd` |
| — | wt2: Tileforge part cards and views, `tile_qa.py` (?938, ?939) | `tileops_test.gd`, `tilecompose_test.gd`, `Util/tile_qa.py` |
| — | wt2-dress and wt2b-art: the tag dresser, `Over ??`, cliffs and wash on the dual grid, art for every terrain, the fog edge (?940, ?941) | `dress_test.gd`, `tilecompose_test.gd`, `groundlayer_test.gd` |
| — | wt3: `WorldOps ??` and `god map`/`god piece`, the Scenario tab through `ScenarioOps ??` (?942, ?943) | `worldops_test.gd`, `worldforge_test.gd`, `journeyforge_test.gd` |
| — | wt4: the Journeys board, saved journey and `JourneyOps ??`, world bundles (?944, ?945) | `journeyforge_test.gd`, `home_test.gd`, `bundle_test.gd` |
| — | wt3-painter-preview and wt4-scale: painters draw the composed ground; Meadows chunks streamed, the idle prewarm (?946, ?947) | `painter_test.gd`, `groundlayer_test.gd` |
| — | wt5: the tile verbs know the power words; powered tiles show a sigil by effect sign, the Map tab preview composed (?948, ?949) | `tileops_test.gd`, `tilecompose_test.gd`, `builders_test.gd` |
| — | wt6: load budgets best of 3 scaled by the machine load; the Ground Help page lists powered tiles and the sigil legend (?950) | `dress_test.gd`, `groundlayer_test.gd`, `tilecompose_test.gd` |
| — | wt7: map tools (outline, brush 5, anchor drag, the ghost, side in water) with the worldforge Help; drawn, decal and prop parts, the part sliders, pond and flowing water, the contrast ramps (?951, ?952) | `worldops_test.gd`, `worldforge_test.gd`, `tilecompose_test.gd`, `tileops_test.gd` |
| — | wt8: stamp hover ghost, part-slider Help, a drawn part's `pixels` at parity, zone shading through the masks (?953) | `worldops_test.gd`, `tilecompose_test.gd`, `sight_test.gd` |
| — | wt9: the Delete key hides the UI (?954); a subtle starry sky and twinkle for void tiles (?955) | `hide_ui_test.gd`, `tilecompose_test.gd` |
| — | wt10: the `px` verb and the Tile tab's Draws canvas write a drawn part's pixels (?956); `Test.timed` scales the dress and ground-layer load budgets (?957) | `tileops_test.gd`, `dress_test.gd`, `groundlayer_test.gd` |
| — | wt11: `Util/tile.py px` writes a drawn part's pixels from Python (?958); scenario and map recipe examples, a replay test and Help (?959) | `tileops_test.gd`, `forge_editor_test.gd` |
| — | wt12: the icon editor on Ops (`pen`, `line`, `fill`) with icon recipes (?960); work counts beside the load budgets (?961) | `pixel_test.gd`, `forge_editor_test.gd`, `dress_test.gd`, `groundlayer_test.gd` |
| — | wt13: a folder form of the world bundle (?962); the Party ui_check state, saved res:// icons read off disk, a `tag` verb that refuses beard (?963) | `bundle_test.gd`, `pixel_test.gd`, `soulops_test.gd` |
| — | wt14: CheckBox icons and colours in the theme, Share menu folder export and import (?964); `unit.py new --say`, Look rows on verbs (?965) | `bundle_test.gd`, `tooling_test.gd`, `soulops_test.gd` |
| — | wt15: the unit card in the Persona and Look previews, scenario icons (?966); the AI turn as one read stretch (?967) | `unitcard_test.gd`, `journeyforge_test.gd`, `epochs_test.gd` |
| — | wt16: arenas in the content store, the unit build check, one place call (?968); AI cast turns under budget (?969) | `worldforge_test.gd`, `skillforge_test.gd`, `epochs_test.gd` |
| — | wt17: `Battle.lured()` and `foresee()` pure under planning (?970); verify hangs explained, the Icon tab owner picker (?971) | `epochs_test.gd`, `lent_test.gd`, `skillforge_test.gd` |
| — | wt18: ui_check skillforge states reach the screen, prewarm frame measured (?972); `Battle.planned()` replaces the AI rng save/restore copies (?973) | `sweep_test.gd` |
| — | wt19: the Siren balance pass changes no number, the drop is noise (?974); builder chrome 8 pt text and 44 pt taps on mobile (?975) | `sweep_test.gd` |
| — | wt20: the walk-AP invariant checks what walks paid, `SOAK_SEEDS` 100 (?976); icon tab anchors, landscape forge head row (?977) | `combat_test.gd`, `sweep_test.gd` |
| — | wt21: forge tab bodies fit a finger on mobile, Icon tab landscape clean (?978); first load: memory refuted, prewarm takes the scenario's terrains first (?979) | `sweep_test.gd` |
| — | wt22: forge Preview text and form taps on mobile, Picker popup checked per size (?980); `Scenario.terrains_in` warms a scenario's terrains first, ai_sim tether lines rerun (?981) | `sweep_test.gd` |
| — | wt23: Icon tab tools and the Crucible fit a finger (?982); Rift ranks IV and V raise the clamp, cold load re-measured unchanged (?983) | `forge_shell_test.gd`, `pockets_test.gd`, `route_test.gd` |
| — | wt24: `Chrome._size` re-reads a control's font size each fit, icon_builder top bar 5 -> 0 warnings (?984) | `forge_shell_test.gd` |
| — | wt25: both export presets include the runtime JSON globs (?985); `item.py loot` and ForgeEditor.loot, the item form "Drops from" picker (?985) | `forge_editor_test.gd` |
| — | PRs 27 to 29 reviewed, fixed and landed: exhaustion diminishing returns and Overtime, rank/stat standing and lore needs, unit judgement and Disposition (?986) | `astral_test.gd`, `sweep_test.gd` |
| — | wt27: `Battle.dodge_stakes` plans through `planned()`, so AI scoring and the HUD forecast draw no rng (?987) | `sweep_test.gd` |
| — | wt28: `Exhaustion.open` is `Array[Skill]`, so a reaction paid mid-cast keeps the outer cast's held strength (?988) | `exhaustion_test.gd` |
| — | Cloud batch follow-ups: sweep reads `Skill.lasts()`, blessing mutations, Help numbers from tuning and a scrolling page list (?909, ?910) | `sweep_test.gd`, `gods_test.gd`, `glossary_test.gd`, `focus_walk_test.gd` |
| — | HUD polish, Exhaustion explains the cast refusal (?386, ?387) | `hud_test.gd` |
| — | Reach across a Starway, AI leaves a lapsing bridge (?388, ?389) | `starbuilding_test.gd`, `hud_test.gd` |

## Questions to answer first

| Question | Blocks |
| --- | --- |
| ?13 Fighter (Interject trigger, Sundering threshold, Silent Strike scope) | Reactions, Silent Strike, Sunder |
| ?12 Paladin (Final Act, Send Off, Rejuvinate's decay) | Effect strength, Teleport, Reactions |
| ?45, ?46 Humble's duration, Sol's gaps | Small fixes to built skills |
| ?2, ?11 Stat caps, Trade Skills and Grind | Adventurer core passives |

## Phase 1: Foundations

1. **Checks and contests** (M) *(built 2026-11-15, ?141)*
   - Approach:
     - Make one `Battle.check(a, stat, b, against, opts)` helper that returns totals and the winner.
     - It takes advantage or disadvantage (the same rule `doubt()` uses), per-tile range penalties, the caster winning ties, and `offensive` / `defensive` tags for Turtle Tactics.
     - Move Drown's contest, Sing's `resisted`, the `save` skills (Haluca, Brainfog) and `doubt()` onto it.
     - A skill declares its check with a small `Check` resource (stat, opposing stat, edge, range penalty) in place of today's separate `save`, `resisted` and `drags_to` contest fields.
   - Unlocks: Jugular, Interdict, Gallantry, Turtle Tactics, Snapping Turtle, the Siren's Charm.
   - Blocked by: ?14, for Charm only.
2. **Effect strength set when cast** (S)
   - Approach: `Unit.Applied.scale` exists and multiplies an effect's amount; set it at cast time from the distance.
   - Unlocks: Rejuvinate's distance decay.
   - Blocked by: ?12.
3. **Tile marks** (M) *(built 2026-11-14, ?139)*
   - Approach:
     - Snares, zones, debris and earthworks are each their own per-tile dictionary in `Battle` today.
     - Give them a common `Mark` base: owner faction, turns left, what triggers it (entry, turn end, stepped on), and whether it's used up.
     - One tick in `end_turn()` and one entry hook in `travel()` would serve all of them.
   - Unlocks: one-use tile effects (Warcry's Charge! and Routed!), damage for moving.

## Phase 2: Moving units around

4. **Pushes** (S): the reverse of `pull()`, stopping at blockers and holes. A pushed unit that hits something might take damage; that's a design choice to settle when Shove is designed.
5. **Teleport** (S): `Battle.place(u, c)`, which skips `walk()`. It springs traps but leaves no debris trail. Unlocks Send Off (?12: who picks the tile, and does it work on enemies).
6. **Fear, shove and entrance** (M) *(built 2026-11-15, ?146)*: effects that make a unit move, or let go of a grapple. Fear is a forced move away, built on Pushes (and the AI's `_away()`); entrance is a forced move toward, reusing `pull()`. Each ends a grapple through the existing `_let_go()`.
7. **Damage for moving** (S) *(built 2026-11-14, ?139)*: an effect hurts per tile walked, hooked into `travel()` through tile marks or a `per_tile` effect stat. Meander's top rank wards it off (`passes_by()` already counts tiles).
8. **Facing** (M) *(built 2026-11-15, ?142)*
   - Approach: `Unit.heading` exists but is only used by Eyes Forward. Add `Unit.facing`, set by moves and by Shields Up!, and a cone test in `Unit.hit()`.
   - Unlocks: Shields Up!.

## Phase 3: Reactions

9. **Reactions and interrupts** (L) *(built 2026-11-14, ?140)*
   - Approach:
     - Before `cast()` resolves a hit on a target, collect reactions from units whose passives listen: Interject (an ally is hit), Gallantry (an adjacent ally is attacked), Final Act (it reaches 0 HP; the hearts code's `downed` hook is the place).
     - Each reaction can swap the target or take an action, resolved in a fixed order, at most once each per trigger.
     - Final Act needs an "interrupt" turn: `_acting()` must allow a unit outside its side's turn, as it already does for posing traitors.
   - Unlocks: Interject, Gallantry, Final Act, Snapping Turtle.
   - Blocked by: ?12 (Final Act after its action), ?13 (Interject trigger and frequency).

## Phase 4: Resources and items, the rest

10. **More resources** (S each): Stamina (built), Focus (built), Rage, Hype, Clout, Gold, as `Reserve`s with the fields Sweet Nothings added. Unlocks Field Experience and Everyman. To be designed.
11. **Skills on items** (M) *(built 2026-11-15, ?143)*: `Item.skills`, granted while equipped (added to the unit's slots, flagged so they can't be ranked); Urlo's enchantment then covers trinkets and item skills.
12. **Equipping skills** (L) *(built 2026-11-15, ?163)*: learned vs equipped; the hotbar becomes the equipped set, passives filling from the bottom (Brainfog's order already assumes it); auto-equip and a Settings toggle; drag-to-slot on the skills screen. Blocked by ?3.
13. **Starting items** (S): built.
14. **Saving** (M) *(built 2026-11-15, ?145)*: the stash, the starter's outfit and hearts to a save file.

## Phase 5: Perception follow-ups

15. **Investigating on contact** (S): moving next to a hidden unit triggers `investigate()` against its stored roll. Hook it in `travel()`, beside the debris cleanup.
16. **More contextual clues** (S) *(built 2026-11-15, ?159)*: last-seen positions, where attacks came from (`_expose`), and the tiles a hidden unit could reach since it was last seen, in `AI._search()`.
17. **Dissonance by how far the lie is** (M) *(built 2026-11-15, ?152)*: a distance between the persona's claimed words and tags and the unit's own, from a small similarity table.
18. **Hard to read, by debuffs** (S): more effects like Haluca's `scrambled`, through `Perception._dim()`.
19. **Commitment to the bit** (S): a passive that lets a posing traitor really attack its own allies; `cast()`'s whiff branch checks for it.
20. **Synergy**: built, within command range.

## Phase 6: Trees and classes

21. **Divinity trees** (M): one tab per god, with Pray on a shared row (`Role.shared`). Eros gets Renew and Rejuvinate. Other skills are to be designed.
22. **Warlock, the rest** (S): more Elmon and Hogel skills.
23. **Fighter roots** (L): Protector needs Checks, Facing and Reactions; Vanguard needs Tile marks; Slayer needs Checks and Silent Strike (Disabled skills are built; ?13).
24. **Paladin roots** (M): Send Off needs Teleport; Final Act needs Reactions; Smite could join its list (?29).
25. **Rangers** (M): a new class with Observe and Eyes Forward on its tree. To be designed.

## Phase 7: Encounters

26. **Astral Envoy tuning** (S, later): balance waits until more of the game exists; Sunder once Sundering exists (?13).
27. **Unbounded maps, camera and spawning** (L): a map that streams chunks, a camera that pans and follows units, and spawning out of view (`Battle.summon()` is the start). Unlocks Infernal Meadows (30 kills open the escape portal). **Built (?175);** the 30-kill portal battle stays later.

## Suggested order

1. Phase 1, Checks first: it touches the most code, and five Fighter skills and the Siren's Charm wait on it.
2. Phases 2 and 3 next, so the Fighter and Paladin roots can be built (with ?12 and ?13 answered).
3. Phase 5's small items (15 to 19) fit between larger pieces.
4. Phase 4's equipping skills once ?3 is settled.
- [x] **Pan and zoom camera as an addon, drag and inertia, left panel width (w34-panzoom)**. (?509 to ?514)
- [x] **Wave 35: camera settings, Skills bar, judgement, prediction blur, Tea Talk and rest, Sirens and Illusion spells (w35-*)**. (?515 to ?541)
- [x] **Wave 36: evaluation by stat, terrain, behaviours, dynamic armies, counters, sprite review (w36-*)**. (?546 to ?569)
- [x] **Wave 37: movement AP, AP bar, Athlete, estimation, prediction time, neutral bonds, art names (w37-*)**. (?570 to ?592)
- [x] **Wave 38: Sprite FX, illusion spells, Anticipation, Illusion Damage, Anxiety, suggestions (w38-*)**. (?593 to ?624)
- [x] **Wave 39: stats, Bedlam, social weights, Arena, meta advice (w39-*)**. (?625 to ?643)
