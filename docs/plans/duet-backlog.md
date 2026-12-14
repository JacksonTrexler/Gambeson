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
- [w54-ai-and-rules] Units/GarbulonPriest.png: placeholder colour sprite, no poses - gain: art - size: S
- [x] (w55) [w54-ai-and-rules] Scripts/AI.gd `_radiate`: only a foe in sight triggers Dread; a priest could stir unease while it waits for a foe to come (a calm turn) - gain: the priest looks prepared - size: S
- [x] (w55) [w54-ai-and-rules] Scripts/Mirage.gd: Illusion Damage is recoverable, so the AI weighs a fooled walker's illusory damage as full HP; a smaller worth per point of Illusion Damage (a knob) - gain: bolder crossings - size: S

## w55-controller
- [x] (w58) [w55-controller] Scripts/GamutsTower.gd: the walkable hall is click-to-walk only (menus take the pad); a pad cursor/step on the hall's map - gain: the whole game on a pad - size: S
- [x] (w58) [w55-controller] Scripts/Pad.gd: rebinding pad buttons (KeyBinds binds keys only) - gain: remappable pad - size: M


## w55-content-and-rules
- [w55-content-and-rules] Items/*.tres: the four mystery items use placeholder icons and flavour-only mystery texts (no rule claims); real facts (a hidden curse, a skill) wait for a design - gain: Identify matters mechanically - size: M


## w56-perf-and-tools
- [w56-perf-and-tools] Scripts/Unit.gd, AI.gd, Battle.gd: epoch economy: `Unit.begin_read()` as the outermost stretch flushes every unit's effect cache; ~100 flushes an AI turn (~35% of its time, ~94k per-unit gathers in a 15v15). A phase-level stretch over AI._full with `Unit.suspend()/resume()` at Battle's mutating entries (cast, cast_at, travel, equip, study, pop, place, unshackle, sighted, toggle, afflict) would keep the caches between phases; an experiment that kept one epoch per act took mean 34 to 21 ms, p95 83 to 60 (but changed decisions, so it is an upper bound). Needs an audit of every phase for mutations outside those entries; busy_fight DIGEST must stay put - gain: AI turn p95 up to -30% - size: L
- [w56-perf-and-tools] Scripts/Battle.gd `spread`, `_link`: order-dependent walks (suspect() changes who is left; teammates() reads through the links made so far), so a snapshot units_in changes behaviour; a lazy units_in (a cursor that filters as it goes) would take them - gain: one range rule - size: M
- [x] (w57) [w56-perf-and-tools] Scripts/HUD.gd, SettingsPanel.gd, settings scene: the Settings checkbox for `allies_together` (Prefs key, default off; Battle.allies_together()), its SETTING_DEFAULTS entry and a Help line (Playing page: allies' kills hold their tile till the turn ends) - gain: F269's opt-in reachable - size: S
- [x] (w58) [w56-perf-and-tools] Scripts/AI.gd, Battle.gd: a plan-then-resolve split of AI.act (plan without casting, then resolve) would let allies resolve truly together (aims fixed before any blow); today `together` only defers falls - gain: simultaneous play proper - size: L

## w56-hud-reach
- [x] (w57) [w56-hud-reach] Scripts/HUD.gd: the in-battle party panel has no focusable control, so a pad's focus never enters it (it is a read-out; B closes it) - gain: a pad can act on a member from it - size: S
- [x] (w57) [w56-hud-reach] Scripts/Overlay.gd: the siphon band covers the Energy bar only; the reserves a siphon also takes (foresee().taken sums both) get no band - gain: a siphon's whole loss shown - size: S
- [x] (w57) [w56-hud-reach] Scripts/UnitCard.gd: the card's own Energy row has no band for a siphon aimed at its unit (only the map bar) - gain: one signal on both - size: S
- [w56-hud-reach] Scripts/SkillTree.gd: the skills screen's debug LevelUp button is unreachable by the d-pad (the focus walk skips it) - gain: none outside debug - size: S
- [x] (w58) [w56-hud-reach] Scripts/Pad.gd: the layer's modifier is the left trigger's name in glyphs (either trigger works); a rebind of triggers or per-action layer buttons would need a Prefs table - gain: remappable layer - size: M
- [x] (w57) [w56-hud-reach] Scripts/HUD.gd: Help links by pad are LB/RB only; a keyboard has no link stepping (Tab is focus) - gain: keyboard link follow - size: S

## w57-epochs
- [w57-epochs] Scripts/Unit.gd, AI.gd, Battle.gd: the rest of the epoch economy (w57 carried only the effect list/lends; held values and Battle caches still drop each epoch; phase-level stretch with suspend/resume) - gain: AI turn time - size: L
- [x] (w58) [w57-epochs] Tests/run.gd: `reverse quick` fails autoend_test.test_one_beat (also on the pre-w57 baseline) - Tests: an order leak between test files - gain: clean reverse runs - size: S

- [x] (w63) [w62-sample-fix] Assets/parts/anims.json: the sword wind-up (nnw) and strike (ene) frames run past the 32 px cell (top 2 rows, right edge); tune the hand point or allow a weapon overhang margin - gain: whole swing on screen - size: S

- [x] (host) [w65-uv-walk] Util/parts.py new: keeps only the last `--material` given (should append) - gain: multi-material stubs - size: S

## host
- [x] (w57) [host] Scripts/HUD.gd: the unit hover box (name + HP) pops over the left unit card's name (seen in shot_w56/s1: 'Villager3 HP 10/10' covers 'Shrike'); place it by the hovered unit and drop the HP line the bar already shows (streamline rule) - gain: no occluded card - size: S
- [x] (w60) [host] Scripts/HUD.gd end screen: the spoils chip row spaces unevenly (Burning Blade shows two icons and a wide gap before Quartz Ring) and a red X aim marker stays on the map behind the Victory window (shot_w59_after_victory/v3) - size: S
- [x] (w60) [host] Scripts/Overlay.gd: floating combat text in a tight column crosses the unit above; anchor floats per unit with collision - size: S

## w58
- [x] (w59) [w58-together] Scripts/HUD.gd `_act_alone`: open the together window for AI sides too (one line), and one beat/frame while a together batch resolves; Help line and Settings tooltip could add "each aims before any blow lands" - gain: simultaneous play for every side - size: S
- [x] (w59) [w58-ux-pass] Scripts/HUD.gd: audit rows left noted (turn clock has no unit; terrain pane placement and "Through X: +2.1 MV" wording; skills-bar rank numeral on every slot; victory spoils shown twice; start-screen name field holds focus) - gain: first-minute clarity - size: S each

## w60
- [w60-ui] Scripts/HUD.gd: Party drawer title "PARTY 3/3 (?)" hides its help in a tooltip (a pad has no hover) - gain: pad can read it - size: S
- [w60-ui] Scripts/SkillEntry: every passive row says "Passive · Always on"; say only the exception - gain: less repetition - size: S
- [w60-ui] Scripts/HUD.gd Stats tab: a wall of 14 prose lines (no table or headings; "Scenario win rates: play 80% of 10"); Settings Stats dropdown "My games this week" has no summary line - gain: glanceable stats - size: M
- [w60-ui] Scripts/SkillTree.gd: skill wheel circles show two-letter codes (Gr, FE, TS) with no label until hover - gain: readable wheel - size: S
- [w60-ui] Scripts/HUD.gd: Party screen after-battle spoils log line duplicates the chips - gain: one signal - size: S
- [w60-ui] audit: Gamut's Tower not captured in the off-battle audit - gain: coverage - size: S

## w61
- [x] (w62) [w61-sprite] Assets/parts-sample: the 16x16 weapon canvas clips the sword tip (`nnw` loses row 0 against the original) - gain: faithful sword - size: S
- [x] (w62) [w61-sprite] Assets/parts-sample: the duelist's feet sit 1 row higher than the Journeyer's - gain: one ground line - size: S
- [w61-prefab] Assets/parts/anims.json: `fx` frames are missing - gain: effects on attack/cast - size: M
- [w61-prefab] addons/paperdoll PartOps: `fwd` arm poses are missing (stays `down` until a hand-drawn frame exists) - gain: forward reach - size: M
- [x] (w62) [w61-prefab] Util/parts.py check: no seam-through-diagonal check - gain: catches bad seams - size: S
- [x] (w63) [w61-prefab] Util/parts.py check: no body-variant = derivation check (no variants yet) - gain: variants stay derived - size: S
- [x] (w63) [w61-prefab] Assets/parts/anims.json: frame tables for hurt, cast, celebrate, debuffed tuned on the duelist (w63) - gain: motion reads right - size: M
- [w61-prefab] Assets/parts/anims.json: attack.heavy, polearm, bow, unarmed still untuned (no part of those classes yet); check them in the cell with `parts.py anims` once one exists - gain: motion reads right - size: M
