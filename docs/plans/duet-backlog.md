# Duet backlog

One line per item: file, gain, size (S/M/L). Both duet tracks append; waves draw from it.

## w50-flow
- [x] (w51) [w50-flow] Scripts/HUD.gd: auto-end the player's turn when no party unit can order (Settings knob, cancellable delay) - gain: removes the commonest dead click - size: M
- [x] (w51) [w50-flow] Scripts/HUD.gd: move TRANSITION, SIGN_HOLD(S) and the end-of-turn wait into Tuning/hud.tres (HudTuning) as knobs; shorter band when a side showed nothing - gain: tunable, faster enemy phase - size: S
- [x] (w51) [w50-flow] Scripts/HUD.gd: `_act_alone` skips the paced wait for a unit whose AI.act log is empty (idle unit) - gain: no dead waits when together is off - size: S
- [x] (w51) [w50-flow] Scripts/HUD.gd, Overlay.gd: one grouped "beat" line/camera framing for a cause's follow-up blows (Pack Hunt, Opportunist, Chaser) - gain: readable enemy phase - size: M
- [x] (w51) [w50-flow] Scripts/AI.gd: the planner prefers opening with a Pack Hunt holder when packmates are in reach (Behaviour.forecasting hook, f.bonus per follower) - gain: wolves coordinate on purpose, not by chance - size: M
- [x] (w51) [w50-flow] Behaviours/pack_hunt.gd: followers step into reach (a free walk before the aimed cast) instead of sitting out - gain: packs close in as one - size: M
- [x] (w51) [w50-flow] Units: a wolf pup/alpha pair (alpha Pack Hunt II, pups pack tag) and a Ranger wolf pet scene - gain: Pack Hunt on the Ranger path is playable - size: S

- [w50-flow] Units/Wolf.png: placeholder drawn with Util/paperdoll.shade; needs Util/anim.py poses and a real quadruped part set - gain: art - size: M
- [x] (w51) [w50-flow] Roles/monster.tres: a Beasts ?? path tab (tree) with Pack Hunt, so monster players can take it - gain: Pack Hunt on the monster tree as asked - size: S

## w50-ui-audit
- [x] (w51) [w50-ui-audit] Scripts/UnitCard.gd:184,190 + theme Chip: 4 and 5 px text is illegible at 720p (x2) - gain: legibility on small screens - size: M
- [x] (w51) [w50-ui-audit] Scripts/HUD.gd, Overlay.gd, UnitCard.gd: leftover literal font sizes (clock 10, die 8, world labels 8/12, card face 12) - gain: one size scale in the theme - size: M
- [x] (w52) [w50-ui-audit] Scripts/HUD.gd tooltips (28 sites): facts that live only in hover tips - gain: streamline rule, touch screens - size: M
- [x] (w51) [w50-ui-audit] Scripts/HUD.gd windows: translucent with no scrim, the HUD bleeds through - gain: legibility, a clear modal - size: S

## w51-pack-and-compose
- [x] (w52) [w51-pack-and-compose] Scripts/Battle.gd, Behaviours/chant (Unit.gd): chant_up / chant_gains / `&"warlock"` literal -> a generic primed-boost status - gain: any waiting skill primes any tagged skill - size: M
- [x] (w52) [w51-pack-and-compose] Scripts/Battle.gd `_smite()`: per-god `match` -> a smite hook on each God resource - gain: a god adds no Battle code - size: M
- [x] (w52) [w51-pack-and-compose] Scripts/Unit.gd, HUD.gd:4562: fury_acts -> Unit.tally - gain: one bespoke counter fewer - size: S
- [x] (w52) [w51-pack-and-compose] Scripts/Battle.gd, Behaviours/pack_hunt.gd: the HUNTED once-a-side-turn meta -> `Battle.once_a_turn(u, key)` for the next follow-up cause - gain: reuse - size: S
- [x] (w52) [w51-pack-and-compose] Scripts/*.gd: 38 more `"" if n == 1 else "s"` -> Prep.s(n) - gain: one plural rule - size: S
- [x] (w52) [w51-pack-and-compose] Behaviours/{danger_zone,hazard,projection,slam_jam,request,theseus}.gd: the describe() bridge kept because their parent has its own describe() - gain: -12 lines - size: S
- [x] (w52) [w51-pack-and-compose] Scenes/wolf_alpha.tscn, wolf_pup.tscn, ranger_wolf.tscn: placeholder Wolf.png for all three; a larger alpha and a smaller pup sprite - gain: art - size: S
- [x] (w52) [w51-pack-and-compose] Behaviours/pack_hunt.gd: a pack's followers could pick their own best foe-adjacent tile (flank) rather than the nearest open one - gain: tactical flavour - size: S
- [x] (w52) [w51-pack-and-compose] Scripts/HUD.gd: the close-in walk is announced by Battle.traveled only; a one-line "follows" beat for the free step - gain: readable pack turn (rides the grouped-beat item) - size: S

## w51-hud-flow
- [x] (w52) [w51-hud-flow] Scripts/HUD.gd: auto-end counts AP-tapped units only; a unit with AP it cannot spend keeps the turn open - gain: auto-end fires in more turns - size: S
- [x] (w52) [w51-hud-flow] Scripts/UnitCard.gd, Scenes/UI/hud.tscn: the subtitle ("Lv 8 Human Adventurer") is 66 px in 54 and still scrolls; split the level into a chip or give the Names column the width - gain: nothing clipped at rest - size: S
- [x] (w52) [w51-hud-flow] Scripts/SkillSlot.gd, TickCounter.gd: the bottom card's name (5) and the badge count (5) are under the Ui.SIZE_SMALL floor - gain: legibility at 720p - size: M
- [x] (w52) [w51-hud-flow] Scenes/UI/hud.tscn: literal font sizes 14, 16, 6 as theme_override - gain: one size scale - size: S
- [x] (w52) [w51-hud-flow] Scripts/HUD.gd: the left card on a six-slot leader fits with 3 px to spare; lay the card out in the space it has (a pane that scrolls whole rows, not clips a hexagon) - gain: robust at any unit - size: M
- [x] (w52) [w51-hud-flow] Tests/sims/busy_fight.gd: mirrors the turn timing as a const; read HudTuning - gain: no drift - size: S
- [x] (w52) [w51-hud-flow] Scripts/HUD.gd: Fast enemy turns could also skip the Initiative intro and the band for unseen sides entirely - gain: fastest enemy phase - size: S

## w52-hud-legibility
- [x] (w52) [w52-hud-legibility] Scripts/*.gd (not HUD, UnitCard, SkillSlot: done): the remaining `"" if n == 1 else "s"` sites - gain: one plural rule (w52-compose has the rest) - size: S
- [x] (w53) [w52-hud-legibility] Scripts/SkillSlot.gd, UnitCard.gd, Overlay.gd: tooltips on effect icons, trims and slots (hover-only) not audited, only HUD.gd's - gain: streamline rule, touch screens - size: M
- [x] (w53) [w52-hud-legibility] Scripts/HUD.gd: Hold/Invite greyed reasons (`_why_no_hold`, `_why_no_join`) stay hover-only; a reason on the hint line when the unit is selected - gain: no hover needed to learn why - size: S
- [x] (w53) [w52-hud-legibility] Scripts/UnitCard.gd: the Name marquee and the left skills list still scroll names mid-cut while they run (resting state is clean) - gain: nothing cut at any frame - size: S

## w52-compose
- [x] (w52) [w52-compose] Scripts/HUD.gd (19), Scripts/SkillSlot.gd (1): the rest of the `"" if n == 1 else "s"` plurals -> Prep.s(n) - gain: one plural rule - size: S
- [x] (w53) [w52-compose] Behaviours/pack_hunt.gd: forecasting() prices a follower's blow from where it stands, not from the flank tile closing() will walk it to (a rear attack's edge) - gain: the AI opens with the pack when the backstab makes it worth it - size: M
- [x] (w53) [w52-compose] Scripts/Battle.gd: a `can_act(side)` predicate (no member that is not stopped or asleep with AP or a channel) so the HUD can skip the band of a side that cannot act, and auto-end reads the same rule - gain: fewer dead waits - size: S
- [x] (w53) [w52-compose] Units/WolfAlpha-ai.png, WolfPup-ai.png: one still each, no poses (Util/anim.py), drawn from the Wolf's art by a scratch script - gain: art - size: M
- [x] (w53) [w52-compose] Scripts/Unit.gd: primed statuses show on the unit card like any status ("Primed ??", tags in the tip): the HUD may want a tag chip - gain: legibility of a Chant - size: S

## w52-floater
- [x] (w53) [w52-floater] Scripts/HUD.gd, UnitCard.gd: in the w52 auto-end shot the Skills list still cuts "Working Knowledge" on the left mid-scroll ("·rking Knowledge"); rest on the start or shrink to fit - gain: nothing cut at any frame - size: S
- [x] (w53) [w52-floater] Units/WolfAlpha-ai.png, WolfPup-ai.png: check them in a battle frame (only previews were seen) - gain: art sanity - size: S

## w53-flow-and-compose
- [w53-flow-and-compose] Scripts/AI.gd `_opportunist`: kiting opportunists still make a fight run 9-10 rounds; a "concede / foe flees when hopeless" rule (question) - gain: shorter fights - size: M
- [x] (w54) [w53-flow-and-compose] Scripts/Battle.gd: `units_in(cell, r, pred)` for the ~20 inline "units within r tiles" loops (mind units.values() order) - gain: one range rule - size: M
- [w53-flow-and-compose] Units/Wolf*.png: poses are shifted-pixel variants of one drawing; real quadruped parts and an attack lunge - gain: art - size: M
- [x] (w54) [w53-flow-and-compose] Tests/sims: a scratch watcher (log per act, idle and kite counts) would make flow audits repeatable; the one used lives outside the repo - gain: tooling - size: S

## w53-defaults (from the follow-up.md defaults pass, 2026-12-12)
- [x] (w54) [w53-defaults] Scripts/HUD.gd `right_click`: F61 cancel the armed skill on right click, focus only when none is armed - gain: one click to disarm - size: S
- [x] (w54) [w53-defaults] Scripts/HUD.gd `intent`: F103 hint "Ctrl: land on void" when a tile skill aims at void - gain: legibility - size: S
- [x] (w54) [w53-defaults] Scripts/HUD.gd: F173 stop the camera safe-rect shift when the left bar fades (a card holds its space) - gain: no map jump - size: S
- [x] (w54) [w53-defaults] Scripts/HUD.gd, Battle.gd `prepare`: F180 a button on the unit card while rest-eligible to spend prep uses - gain: prep uses reachable - size: M
- [x] (w56) [w53-defaults] Scripts/HUD.gd: F228 show the place in the stash and an in-battle Read button for charts - gain: discovery reachable - size: M
- [x] (w54) [w53-defaults] Scripts/Battle.gd: F230 area skills hit every rider in a battlestack and the HUD shows a stack's height - gain: stack reads right - size: M
- [w53-defaults] Scripts/AI.gd, Battle.gd: F233 per-job snapshot so whole leader plans can run in parallel (the thread spike was 3.5x slower) - gain: AI turn time under the 200 ms budget; also the F213 Olent Brute `_retreat` 4.9 s turn - size: L
- [x] (w54) [w53-defaults] Scripts/AI.gd: F234 allies avoid a known illusion tile in pathing - gain: sensible AI - size: S
- [x] (w54) [w53-defaults] Scripts/AI.gd, Social.gd: F238 scale craven_hp and the fear reach with unease; F239 reserve-aware AI strike scoring and an Energy loss band - gain: AI fidelity - size: M
- [x] (w54) [w53-defaults] Scenes, Scripts/AI.gd: F260 a Garbulon priest unit (name ??) and an AI plan for Dread - gain: Garbulon in play - size: M
- [x] (w54) [w53-defaults] Scripts/HUD.gd: F267 apply the streamline lean readings (drop the "SKILLS" header, the turn bullet, placeholder abbreviations, the repeated unit name in the moving-through note) - gain: less redundant text - size: S
- [w53-defaults] Scripts/Unit.gd `look`, Dolls: F267 wire the doll into `Unit.look` so players compose units live - gain: sprite composition - size: L
- [x] (w54) [w53-defaults] Scripts/Unit.gd, Battle.gd: F268 tag astral and void arrivals `planar ??` when Portitis meets them - gain: consistent Portitis - size: S

## w53-ui-screens
- [x] (w54) [w53-ui-screens] Scripts/HUD.gd `_begin`: the Initiative-intro skip for an unseen first side still has no test (a paced opening needs a timed HUD) - gain: coverage - size: S
- [x] (w54) [w53-ui-screens] Scripts/StatsView.gd: skill ids ("slam_jam") shown raw in the top lists; use skill names - gain: legibility - size: S
- [x] (w54) [w53-ui-screens] Scripts/ArenaScreen.gd: Start/Back/Add side are equal small buttons; make Start the primary action and group the form in sections - gain: clearer setup - size: S

## w54-hud-defaults
- [w54-hud-defaults] Scripts/SkillSlot.gd, Icons/Skills: skills with only placeholder (white letter) icons now show their name alone; real art would bring the icon back (art() returns coloured icons only) - gain: art - size: L
- [x] (w55) [w54-hud-defaults] Scripts/HUD.gd, Battle.gd: prep uses are per side not per unit (uses_left reads the side's `prepped`), so two Surveyors share one pool in the Prep button's count - gain: correct counts for a multi-Surveyor party - size: S

- [x] (w55) [w54-hud-defaults] docs/help: a Help line for the Prep button (in-battle prep uses) and its use in the hotbar/play pages - gain: discoverability - size: S

## w54-ai-and-rules
- [x] (w56) [w54-ai-and-rules] Scripts/HUD.gd: F239 the Energy bar's loss band from Battle.foresee().taken {lo, hi} (data exists; the AI half is built) - gain: shows what a siphon takes - size: S
- [w54-ai-and-rules] Units/GarbulonPriest.png: placeholder colour sprite, no poses - gain: art - size: S
- [x] (w55) [w54-ai-and-rules] Scripts/AI.gd `_radiate`: only a foe in sight triggers Dread; a priest could stir unease while it waits for a foe to come (a calm turn) - gain: the priest looks prepared - size: S
- [x] (w55) [w54-ai-and-rules] Scripts/Mirage.gd: Illusion Damage is recoverable, so the AI weighs a fooled walker's illusory damage as full HP; a smaller worth per point of Illusion Damage (a knob) - gain: bolder crossings - size: S

## w55-controller
- [x] (w56) [w55-controller] Scripts/HUD.gd, Scripts/PadControls.gd: Hold, Invite (party), Hurry and Auto battle have no pad button (all 14 are used); a modifier layer (hold LT) or a radial/context menu on A over your own unit would reach them - gain: a pad plays every order - size: M
- [w55-controller] Scripts/GamutsTower.gd: the walkable hall is click-to-walk only (menus take the pad); a pad cursor/step on the hall's map - gain: the whole game on a pad - size: S
- [x] (w56) [w55-controller] Scripts/Spellbook.gd, SkillSlot.gd: hotbar slots are filled by drag (pad: A twice equips/unequips by auto-slot only); a pad "put it in slot N" pick - gain: choose the slot from a pad - size: M
- [x] (w56) [w55-controller] Scripts/HUD.gd: Help links inside a page (page:/term:) are mouse-only RichText meta; the page list reaches every page - gain: follow a Glossary link from a pad - size: S
- [x] (w56) [w55-controller] Scripts/HUD.gd, PersonaPanel.gd, CharacterSheet.gd: not driven by a pad in a test (focus default only); a headless focus-walk sim over every window - gain: no pad dead ends - size: M
- [w55-controller] Scripts/Pad.gd: rebinding pad buttons (KeyBinds binds keys only) - gain: remappable pad - size: M


## w55-content-and-rules
- [w55-content-and-rules] Scripts/UnitCard.gd: F227 show a keeper's Bond (Unit.bond_points()) on the card - gain: Bond legible beside the pet's loyalty - size: S
- [x] (w56) [w55-content-and-rules] Trees/monster.tres, Scripts/Battle.gd: F269's rest: allies resolving their orders together at turn end (opt-in); the Beasts ?? path half is built and tested (w51), so only this half is open - gain: simultaneous play - size: M
- [x] (w56) [w55-content-and-rules] Util/skill.py: a `tag <id> +bond` subcommand (Bond's four skills were hand-edited tag lines) - gain: new-skill process covers tag edits - size: S
- [x] (w56) [w55-content-and-rules] Util/unit.py: a `--pack item` option (the Dean's book was a hand-written scene line) - gain: one tool for carried items - size: S
- [x] (w56) [w55-content-and-rules] Tests/sims/skill_scaling.gd: measures only damage per AP; heals, buffs and cc per AP are not swept - gain: whole skill balance leads - size: M
- [x] (w56) [w55-content-and-rules] Scripts/Battle.gd `_link`, `spread`, Perception brood aura, Behaviours/pack_hunt.gd followers: range loops that mutate as they go or need a per-unit value stay inline; a lazy `units_in` (yield-as-you-go) would take them - gain: one range rule - size: M
- [w55-content-and-rules] Items/*.tres: the four mystery items use placeholder icons and flavour-only mystery texts (no rule claims); real facts (a hidden curse, a skill) wait for a design - gain: Identify matters mechanically - size: M


## w56-perf-and-tools
- [w56-perf-and-tools] Scripts/Unit.gd, AI.gd, Battle.gd: epoch economy: `Unit.begin_read()` as the outermost stretch flushes every unit's effect cache; ~100 flushes an AI turn (~35% of its time, ~94k per-unit gathers in a 15v15). A phase-level stretch over AI._full with `Unit.suspend()/resume()` at Battle's mutating entries (cast, cast_at, travel, equip, study, pop, place, unshackle, sighted, toggle, afflict) would keep the caches between phases; an experiment that kept one epoch per act took mean 34 to 21 ms, p95 83 to 60 (but changed decisions, so it is an upper bound). Needs an audit of every phase for mutations outside those entries; busy_fight DIGEST must stay put - gain: AI turn p95 up to -30% - size: L
- [w56-perf-and-tools] Scripts/Battle.gd `spread`, `_link`: order-dependent walks (suspect() changes who is left; teammates() reads through the links made so far), so a snapshot units_in changes behaviour; a lazy units_in (a cursor that filters as it goes) would take them - gain: one range rule - size: M
- [w56-perf-and-tools] Scripts/HUD.gd, SettingsPanel.gd, settings scene: the Settings checkbox for `allies_together` (Prefs key, default off; Battle.allies_together()), its SETTING_DEFAULTS entry and a Help line (Playing page: allies' kills hold their tile till the turn ends) - gain: F269's opt-in reachable - size: S
- [w56-perf-and-tools] Scripts/AI.gd, Battle.gd: a plan-then-resolve split of AI.act (plan without casting, then resolve) would let allies resolve truly together (aims fixed before any blow); today `together` only defers falls - gain: simultaneous play proper - size: L
- [x] (w56) [w56-perf-and-tools] Util/nightly.sh: the nightly sim reads busy_fight's unit-turn p95 against the last night with no check that the last night ran clean (2026-12-12's log was script errors, units without skills, and read as a 'regression' a day later); have the report warn when a step's log has SCRIPT ERROR / Parse Error lines - gain: no false baselines - size: S
- [w56-perf-and-tools] .claude/skills/new-skill, new-unit: one line each for `skill.py tag <id> +t -t` and `unit.py new --pack item` (not edited by this builder: .claude/ is off limits) - gain: the tools are findable - size: S

- [x] (w56) [w55-content-and-rules] Scripts/UnitCard.gd: F227 show a keeper's Bond (Unit.bond_points()) on the card - gain: Bond legible beside the pet's loyalty - size: S
- [w55-content-and-rules] Trees/monster.tres, Scripts/Battle.gd: F269's rest: allies resolving their orders together at turn end (opt-in); the Beasts ?? path half is built and tested (w51), so only this half is open - gain: simultaneous play - size: M
- [w55-content-and-rules] Util/skill.py: a `tag <id> +bond` subcommand (Bond's four skills were hand-edited tag lines) - gain: new-skill process covers tag edits - size: S
- [w55-content-and-rules] Util/unit.py: a `--pack item` option (the Dean's book was a hand-written scene line) - gain: one tool for carried items - size: S
- [w55-content-and-rules] Tests/sims/skill_scaling.gd: measures only damage per AP; heals, buffs and cc per AP are not swept - gain: whole skill balance leads - size: M
- [w55-content-and-rules] Scripts/Battle.gd `_link`, `spread`, Perception brood aura, Behaviours/pack_hunt.gd followers: range loops that mutate as they go or need a per-unit value stay inline; a lazy `units_in` (yield-as-you-go) would take them - gain: one range rule - size: M
- [w55-content-and-rules] Items/*.tres: the four mystery items use placeholder icons and flavour-only mystery texts (no rule claims); real facts (a hidden curse, a skill) wait for a design - gain: Identify matters mechanically - size: M

## w56-hud-reach
- [w56-hud-reach] Scripts/HUD.gd: the in-battle party panel has no focusable control, so a pad's focus never enters it (it is a read-out; B closes it) - gain: a pad can act on a member from it - size: S
- [w56-hud-reach] Scripts/Overlay.gd: the siphon band covers the Energy bar only; the reserves a siphon also takes (foresee().taken sums both) get no band - gain: a siphon's whole loss shown - size: S
- [w56-hud-reach] Scripts/UnitCard.gd: the card's own Energy row has no band for a siphon aimed at its unit (only the map bar) - gain: one signal on both - size: S
- [w56-hud-reach] Scripts/SkillTree.gd: the skills screen's debug LevelUp button is unreachable by the d-pad (the focus walk skips it) - gain: none outside debug - size: S
- [w56-hud-reach] Scripts/Pad.gd: the layer's modifier is the left trigger's name in glyphs (either trigger works); a rebind of triggers or per-action layer buttons would need a Prefs table - gain: remappable layer - size: M
- [w56-hud-reach] Scripts/HUD.gd: Help links by pad are LB/RB only; a keyboard has no link stepping (Tab is focus) - gain: keyboard link follow - size: S
