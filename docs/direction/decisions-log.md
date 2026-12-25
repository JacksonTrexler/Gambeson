# Decisions log: every Tier 1 reading a builder made, grouped by system, so later agents grep for precedent (`autonomy.md`)

## Wave 79 (2026-12-22)

### Risk icon and Certain Death (w79-risk-death, plan `docs/plans/w79-risk-death.md`)
- [T1] Severity: a skill's failure = a miss costing `spend_weight` x its share of AP or Energy; a walk's = the harm it expects against its HP (1 = death). -- alt: counter-blows once a counter estimate exists.
- [T1] A walk's chance of failing = 1 when it expects any harm, else 0; brightness carries how bad. -- alt: chancy hazards as a partial chance.
- [T1] An attack whose Defense can't be made out, or whose guess is still confirming, gets no band.
- [T1] No colourblind preset exists; the High contrast switch swaps to a blue-to-red CVD-safe ramp. Patterns always show.
- [T1] "Convinced": self-aware units read the confirmed range's `aware_edge`, others the middle of the blurred range, off by `blur_share` of the spread by a keyed die (same estimate, same answer).
- [T1] Paranoia = Wary; anxiety = `u.unease`; both bias multiplicatively. -- alt: an additive share of HP.
- [T1] Belief reads the unit's own tile reads (`Battle.read(u, c)`); a hidden trap costs nothing in its eyes.
- [T1] Losses counted: walk hazards only (`Battle.hazard()`); not foes' replies nor ticking wounds. `cast()` has no gate until a skill costs its caster HP.
- [T1] One check per action key a turn; a balk is not re-rolled by clicking again. Rolls on `Battle.rng`, defensive wis, flat standard DC. Skulls on HP bars: the player's side only.
- [T1] Stat name `foreboding` (a stat has no shown name, so no ??).

### Reactions (w79-react-cast, `docs/plans/w79-react-cast.md`)
- [T1] "reserve dex AP" = the unspent `&"move"` pool; "noticed" = `Perception.noticed` plus `Read.located()`; "casters" = a `magical` cast; "leftmost" = first active on the hotbar.
- [T1] Trigger `&"cast"` fires once per cast in `_cast_moment()` after payment, before any roll; not for `_detonate` nor a spreading call. Generic; Reflex filters. 
- [T1] Cancel: `Battle.interrupt()` counts per unit; a moved count or a fallen caster fizzles the cast (paid, nothing lands). Covers Jam and Stun with no per-skill branch.
- [T1] No `cast` moment while `_reacting > 0`: one level of answer, generic.
- [T1] The leftmost skill must be hostile and `for_foes()`; paid from the reserve only (`react_cast()` swaps the AP list for one pool); `_acting()` lets `_reactor` act out of turn.
- [T1] AI: holders react automatically; no foresight of Reflex in target weighing yet.

### Glare, Dread, Grave Sight (w79-death-skills, `docs/plans/w79-death-skills.md`)
- [T1] Glare is one generic block in `Battle._cast` (any skill or modifier tagged `glare`), not Dread's behaviour; its share scales the cast's `strength`; damage tiers aren't scaled.
- [T1] Mental save stat = the skill's SkillCheck `against`, else `glare_save_stat` (wisdom): no new Skill field.
- [T1] "Noticed" = `Perception.noticed` and the target can react; the dodge is all or none.
- [T1] Dampens: armor Defense less its dex part (sturdiness), blurred by the target's own Prediction spread, keyed (caster, target, skill, round).
- [T1] Host review fix (the user: "units are expected to not quite make it even with sturdy armor"): a flat impact DC 12 with a wide blur (`Check.blur()` gained an optional band share); rank grows the stacks, not the DC.
- [T1] Dread's old self-anxiety folds into a flat `dread_gain` unease per cast, landing or not.
- [T1] Convinced (stacks x (1 - sight) > wis mod + 2, at least 3) believes any action and staying fatal; casts have no gate.
- [T1] Dread stacks decay like a `fades` status. -- alt: anxiety's per-side-turn calm.
- [T1] Grave Sight helps its own side only, itself included. AI: no new code; Dread scores through `hit_chance` and `foresee`.
- [T1] Names: tag `glare`, terms Glare, Dampens, Dread (the user's, no ??); stat `death_sight` (no shown name).

### Summons (w79-summon-tether, `docs/plans/w79-summon-tether.md`)
- [T1] One rule = static `Tether.bind()` called where a summon is placed (`summon_per_rank.apply_at`, `pet.gd`), not a Unit signal.
- [T1] Strength = unit level; "summoner rank" = the summoning skill's impact rank, not the summoner's level.
- [T1] Steps = the unborne share of the weight, of `max_steps` (a flat per_step capped out at high rank and favoured whichever side capped first, per the sim).
- [T1] Recomputed on each arrival for all the summoner holds; only deepens (permanent).
- [T1] Portitis stays its own arrival shock, reached through `Tether.bind` for summons; non-summon arrivals still call `Battle.portitis`.
- [T1] Undead rule is the shared path: Skeleton's undead are Dazed, undead companions are Pets (bonded) and carry none.
- [T1] Dazed is not tagged `cc`.
- [stamp] `summon_per_rank.in_hand()` delegates to `Tether.held()`.

### Library (w79-library, `docs/plans/w79-library.md`)
- [T1] The Library is reached by an Entry button (a scene of its own like the tower) until a home area exists.
- [T1] Libranium is a plain stash Item, not a currency field on Game.
- [T1] The scene is always enterable; the gate shows held / cost and Unlock spends; a sealed place stays visible.
- [T1] A build is a class's plan (learned, purchases, trees, picks, bar); it loads only onto a roster member of that class whose level's points cover its spending.
- [T1] A plan's hotbar is what auto-equip arranges as it buys; hand arrangement not built.
- [T1] `Dungeon.prize` is a generic field (a Loot a dungeon may drop on a win).

### Camera, shots, prep banner (w79-ui-follow, `docs/plans/w79-ui-follow.md`)
- [T1] The camera's safe rect is cut whole-width by the bottom bar's top, only while the bar shows; edge-pan and scroll skip the bar.
- [T1] `HUD._place_bottom` plans the bar's height from the width it is about to have (`SlotColumns.fit_width`, two passes).
- [T1] The shot driver lives in the repo (`Util/shot.gd`) and waits out the opening before turn shots.
- [T1] Choice and Settings at four sizes needed no change.
- [T1] `HUD.prep_uses` returns a row of chips (`{glyph: [names], n}`); Study leaves out a kind with none.

## Wave 79 part 2 (2026-12-22)

### Analytics (w79-analytics, plan `docs/plans/w79-analytics.md`)
- [T1] "held" = an active on the hotbar, not disabled, at the start of the unit's AI turn; "idle" = a held turn with no cast of it that turn (a reaction's cast counts as cast only).
- [T1] The nightly runs daily and the reader windows 14 days: weekly roll-ups come from the same files.
- [T1] metrics.csv early rows with result `ok` count as landed.

### Skill icons and Leashbell (w79-icons-items, plan `docs/plans/w79-icons-items.md`)
- [T1] "Initials in the square bar" = any white-placeholder icon (325 of 369); `icon.py auto` picks a glyph by id words, then tags, else chevrons (passive) or a rune (spell); coloured art is never overwritten.
- [T1] A status icon is `Icons/Effects/<skill id>.png` when it exists, else the skill's letters (`HUD._status_mark`).
- [T1] Leashbell joins `Loot/demonologist.tres` by hand (`item.py --loot` needs an existing `items` line).

### Journal, snapshots, undo, replays (w79-replay, plan `docs/plans/w79-replay.md`)
- [T1] Save.gd holds between-battle progress only, so the snapshot is a generic reflective walker (new state joins without a list); Save's forms are reused for items and the roster.
- [T1] Undo = a stack of one unit's actions in a row; cleared by another unit's action, a turn end, or a sealing reaction, interrupt or nested action; opening looks are neutral; once another unit acted, earlier steps stay sealed.
- [T1] A retry has the same rolls (the snapshot holds the rng state).
- [T1] An undo is its own log entry; the undone entry is flagged.
- [T1] Replays re-run concrete actions, not the AI (its wall-clock budgets could decide differently); each entry re-syncs the rng; `gap` marks an entry with a draw before it.
- [T1] Effect caches are found afresh after a restore (`Unit.invalidate()`); cascading setters store quietly while `Snapshot.restoring`; a restore refuses, changing nothing, if a state node it holds was freed.
- [T1] Determinism: no new leak; digests of combat_test and busy_fight unchanged.

### Gods (w79-gods, plan `docs/plans/w79-gods.md`)
- [T1] Garbulon keeps `tag = dark` (its damage tag); "dark" leaves only its domains. Its pool takes an Illusion school in Dark's place; Luun's gains Dark.
- [T1] Glossary: Luun and Ramut verbatim; Garbulon from F255 only, with domains "illusion, pain" since F290.
- [T1] Garbulon's smite is unease with no check (Resolute and Cool still apply); the pain half scales with gross damage.
- [T1] `fret` is one generic Effect stat (unease at its side's turn start, after calming, no check); Trickery links to anxiety with no Garbulon-only counter.
- [T1] Illusion gists name their touch.

### Shared AI scoring (w79-ai-unused, plan `docs/plans/w79-ai-unused.md`)
- [T1] The six Star skills never cast = the harness (no Power), not the AI: `skill_use.gd` no longer holds a skill the unit can't fund.
- [T1] Solar hits its caster (d20 a rank + wisdom): the area path prices it, so frail casters rarely fire it; design, not AI.
- [T1] The forecast's Death odds are now real (was 100%).
- [T1] Stun, Interdict and the debuffs are priced right but still lose to Strike at level 1 (Stun 2.40 vs 3.30): a balance reading, left for a tuning pass.
- [T1] Gank cast once in 92 held turns: needs an ambush, as designed.

### Mindpalace (w79-mindpalace, plan `docs/plans/w79-mindpalace.md`)
- [T1] An active self-cast skill, intercepted by `Behaviour.rewinds()`: never a journal entry.
- [T1] Uses per battle (the user's "uses per battle (or turn)").
- [T1] The clock refund = the clock run down since the previous logged step, capped at `turn_seconds()`.
- [T1] The rung is a flat `check` penalty on wisdom checks (`CheckTuning.rung_dc`); the refund and strain apply once per undo, after the restore; replays run them through `mind.rewind(force)`.
- [T1] The AI does not use it (F289 (5)); `mind.spent` is the counter. On the Wizard's `options`, not an Arcane-root branch.

## Wave 80 (2026-12-22)

### Luun (w79-luun, plan `docs/plans/w79-luun.md`)
- [T1] Ramut's Wrath isn't in the code, so nothing was lifted; `Unit.complexity()` is where it reads from when built.
- [T1] "A lot going on" = distinct conditions in `timed` (statuses others or skills put on it), not passives, toggles, gear or Reserves.
- [T1] Intricacy counts holder and target, capped at rank; damage only.
- [T1] Moon theme is flavour only: Long Night's steps grow by round; no phase cycle, no night tiles.
- [T1] Skills sit on Luun's own tree, not a new tab.
- [T1] The HUD forecast doesn't show Intricacy's target-dependent bonus (`striking` isn't in `damage_range()`); the AI sees it via forecasting, reading true statuses (minor omniscience, as Heavy Strike).
- [T1] "Complexity" comes from the user's words ("complexities"): no ??.

### Undo and replays (w80-undo-follow, plan `docs/plans/w80-undo-follow.md`)
- [T1] Pad: all fourteen buttons are taken, so Undo takes the order layer (trigger + Select); Select alone stays the log.
- [T1] Command bookkeeping is logged (`cmd` entries), not snapshotted: Command lives in the HUD; the replay re-runs the same calls on its own Command.
- [T1] AI memories are not logged: a replay re-runs concrete actions, not AI decisions.
- [T1] Undoing a battle-ending blow is allowed (phase and victor come back); the victory screen is the HUD's.
- [T1] Undoing a summon needs no fix: new units are freed, tiles, tether and raised_by come back.
- [T1] `cmd` entries are neutral for undo: no seal, no snapshot; Command's `ordered` / `locked` are not restored.

### Skill-use sim maps (w80-sim-maps, plan `docs/plans/w80-sim-maps.md`)
- [T1] The six Star skills were "no Power" in the open sim; the lever is the Powerful passive (Energy is Power), not Starpower (a Mana view; `power_pool()` stays null).
- [T1] Walls are cells off the map; the star gap is painted astral_void, so `_span` looks for the `void` terrain tag.

### Cast plan, Stage A (w80-cast-a, plan `docs/plans/w80-cast-a.md`)
- [T1] Steps whose inputs an earlier step can change (Mend, each hit) are planned up front and again as they apply: exact old order kept.
- [T1] Determinism: all 149 sweep actives cast before and after give the same targets, HP, effects, Energy and rng state.
- [T1] The combat digest moves 2542604935 to 1964445086 by Rake's betrayal in the forecast alone; resolution unchanged. Host-stamped.
- [T1] Host-ordered: `blow_of()` scales dice by `dice_per_rank` / `dice_scale` so resolution and forecast match Gist; digests combat 1964445086 and busy_fight 2780140116 unchanged.
- [T1] Intricacy and Long Night run inside apply unchanged; their forecasts fold onto the Blow in Stage B.

### WalkHall (w80-walk-hall, plan `docs/plans/w80-walk-hall.md`)
- [T1] Library's close save moves to the `_closed()` hook (the Tower's does nothing); behaviour the same. Host-stamped consolidation (802 to 704 lines).
- [T1] No new test: tower_test and library_test drive step, walk_to and move through the base; one mutation survived (the menu guard in `step`).

### Quick cast (w80-quickcast, plan `docs/plans/w80-quickcast.md`)
- [T1] One combined penalty split into `spam()` and `universal()`; `of()` unchanged for a non-quick cast.
- [T1] A self skill's second press takes the quick rate too: same gesture, same rule.
- [T1] The target is the Suggestion planner (what the glow shows), not `AI._pick()`; area via an `AI._blast` probe. Skills the planner has no choice for refuse "No target for X", nothing spent.
- [T1] No walking: the pick must be in reach from where the unit stands.
- [T1] A second press on an aimed area skill casts (it used to step back out).

### Library phase 2 (w80-library-2, plan `docs/plans/w80-library-2.md`)
- [T1] The ladder is `upgrades[]` (index = level - 1), one level now; sims open at level 2; `open` stays level 1 so v2 saves load.
- [T1] Nothing counted foes: a minimal record on `met` / `killed`; "beaten" = killed. Counts live in `Game.library`, not Knowledge's per-place tables.
- [T1] Sim foes all fight as Nemes; build units use the class's starting outfit; level is the build's own.
- [T1] The sim runs in-process, a frame per side-turn, not a thread (nodes aren't thread-safe).
- [T1] The Bestiary lists by most beaten; no filter or silhouettes (thin).

## Wave 81 (2026-12-22)

### The turn clock (w80-cast-c, plan `docs/plans/w80-cast-c.md`)
- [T1] Godot 4.8 has no input timestamps (probed): an input's time is the last frame's start, the earliest it could have been; errs to the player by one frame at most.
- [T1] The clock charges every real second between orders, slow frames included (real thinking); only an order's input to the start of the frame after the one drawing it is held. A click made before the deadline but read late is taken.
- [T1] `cast_paced()` not built: plan_landing is 0.05 ms a cast; the cost is the gates, rolls, the `&"cast"` moment and apply listeners, which stay atomic. After Stage B.
- [T1] Floater and log text are still computed at the moment (reads of what the player's side sees then); only drawing is queued. `_taken` / `_healed` keep their deferred lifetime.

### The AI budget (w80-cast-c-fix)
- [T1] The Necromancer's missing raise was the AI's budget on wall time, not the clock: the budget reads `Pace.work_ms()` (real time less the frames paced work lets go). The remaining 50 ms budget still varies with CPU load.

### AI paths for zones, guards, prayers (w80-ai-zones, plan `docs/plans/w80-ai-zones.md`)
- [T1] Shields Up! is the only guard skill and guards its user; tested as "guards when threatened".
- [T1] The role factor applies to every debuff (Heckle etc.), as asked.
- [T1] Starpanel, Starnest, Generator stay player-only (a Power grid the AI has no model of); Starway joined `_spans` as a pair.
- [T1] The `laid` meta lasts 2 x the zone's turns of `turns_begun` (two sides).
- [T1] Still never cast, readings: Shields Up! (AP goes to blows), Pray at rank I, Humble and Brain Drain (Hex wins), Starway (rare setup); Haluca, Judgement, Nadira, Send Off, Smite, Sting dropped to 0 from seed shifts, then recovered in ?841.

### Library follow-ups (w81-library-3)
- [T1] `foe_level` 0 = the scene's own (old callers unchanged); the desk defaults it to the build's level.
- [T1] Arenas: open, choke, water; fog needs hidden-start state, stars a lattice.
- [T1] The silhouette list is the dungeons' enemies (the only foe catalogue); the sim page lists met foes only.

### Undo (w81-undo-2)
- [T1] Auto toggles are UI settings, not journal entries or snapshots (undoing a blow must not flip them).
- [T1] An undo takes back orders and locks given after the undone action too.
- [T1] Spoils leave the stash on close, else re-winning pays twice.

### Forecast and quick-cast preview (w81-previews)
- [T1] Resolution order unchanged (adds after crit/glance, before mitigation; spared after): digests untouched. The forecast has no mitigation, so Long Night applies to the pre-mitigation number.
- [T1] Molothrus and Interject are not forecast (side effects in `hurt()`).
- [T1] The quick preview is the slot's pips only; the hover's cost is for a normal click.

### The AI recheck (w81-ai-recheck, plan `docs/plans/w81-ai-recheck.md`)
- [T1] The lay value scale (trap hit x foes x area_odds vs `score()`) was not the culprit once a lay stops standing in for the walk: no new knob.
- [T1] Long Night in the AI: `_taken` reads `Behaviour.spared` for the guessed blow only, once per foe blow, on the average damage (a multi-hit skill softened once: a slight undercut).

## Wave 82 to 83 (2026-12-22)

### Cast rework Stage B part 1 (w82-cast-b, w82-cast-b1b, w83-cast-b1c; plans `docs/plans/w82-cast-b.md`, `w82-cast-b1b.md`, `w83-cast-b1c.md`)
- [T1] Moments are named by where the legacy steps sat (opens, effects, landed, settled, then struck, mended, blown, followed, closing), so each fold keeps its place in the order (rng and listener order unchanged).
- [T1] `behaviours.is_empty()` is an AI proxy for "does something besides its effects" (`_self_buff`, `_line_up`, `Battle._foresee`); each fold checks it. `foresees()` (false for a behaviour with no `foresee()`) holds `_line_up`, the AI's foe-skill read and `Battle._foresee`.
- [T1] HOST-APPROVED: the AI no longer casts Coordinate as a defensive self-buff (its effect pools sight and guards nothing): busy_fight DIGEST 3158950425 to 2238026440, outcome ok; `spreads()` removed.
- [T1] `link.gd`'s describe says the rank its effects go on (`{r:}`): the sweep holds a rank_impact behaviour to say it.
- [T1] HUD `_contests()` is `Skill.contests()`: Death's forecast reads "N% to win" (HUD only).
- [T1] `carry` stays a generic drain rule (`Skill.carry_of()` sums behaviours' `carries()`), not Smite-only.
- [T1] The Eros heal reads the caster's own rank, not `Cast.rank` (which adds a friend's boon), as before.
- [T1] `vies()` / `won()` are shaped for any pre-landing contest (the drag used them next); Brainfog's stake is read in `vies()` so it keeps its place before the save.
- [T1] A drag's spot is read before payment (`unpaid()`), as before: reading it after moved the combat digest.
- [T1] Passives get their own pair (`passive_moments` / `passive_act`), not a rank parameter on `moments()` / `act()`.
- [T1] Lovely Caster, Breathtaking and Starblade act outside a plan too, so each is a generic passive hook (`aided`, `cursed`, `blown`) the plan moment calls: one rule, every caller.
- [T1] The folded passives keep `impact() == &""` (priced as the stat was); their description lines keep the old form.
- [T1] Starblade's refill is a lent passive skill (the Coyote Charm pattern; named as the item, not AI-made: no `??`; tags [astral]; `no_density`); `Item.refills` is gone.
- [T1] One parameterised `strike_rider` behaviour, not 8; built afresh at each `_chain` call, so a passive lost mid-use drops out at the restrike.
- [T1] Friendly fire is a hit tag (`ally`) read by mitigation only: the same cut except under a `mitigate` scale, where Mitigation Defeated now cancels Conspire's share too (one rule for all mitigation). A later "resists allies' blows" effect is plain data.

### Home, lettered builds (w83-home, plan `docs/plans/w83-home.md`; the user's F286 answers)
- [T1] Gate: `LibraryTuning.locked` (default off); off, `Builds.level()` is at least 1; existing gate tests turn it on.
- [T1] Letters live in the roster entry / `Unit.to_dict()` (`builds`, `build`), not the named-build list (`Game.library.builds`, still the shared presets and the sim desk's source); the unit's KEYS are the letter it is in.
- [T1] A PREP swap persists (the chosen letter stays the unit's build; A is only the default until swapped); the old letter is kept as it stood.
- [T1] A letter whose points the unit's level can't pay is greyed in PREP and refused by `swap_build` / `Builds.make`.
- [T1] The count uses the class's int stat at the desk (roster entries hold no live stats); PREP needs no count.
- [T1] Esc on Home goes to the entry screen; no drawn exit, since the user named two options. Venture on is Continue's flow into the scenario the entry had picked (`Home.next_scene`); the bench asks.
- [T1] PREP letters sit in the Preparing box for the selected party unit else the leader, only when 2+ are made; letters only.

### Library ideas (w83-library-ideas, plan `docs/plans/w83-library-ideas.md`)
- [T1] Quality is best-of-N by a heuristic score, not a BuildSim fight (a draw is about 0.1 s); search depth is the draw count; draw k is seeded by (unit seed, k), so more draws never score worse.
- [T1] wis and int come from the class's stat table (roster entries hold no live stats). The ideas seed is hash(name, role, level): stable on the desk, fresh after a level-up or a new study; no refresh button.
- [T1] Studies are kept, not consumed (the stash holding them is the reading; a second copy doubles the lean); a study lends ideas in two ways (options in each draw, and score).
- [T1] The trend is a nudge (weight 3 of a typical 25) and a pure read of `reports/analytics`; absent files change nothing.
- [T1] Papers are a second Loot on the Dungeon (`papers`), so their chance is its own knob and Libranium's stays as was.
- [T1] `Item.study` is an Item field (not Skill.gd: no creep alarm); a tag could not name the tree. Six studies, one per general tree a class opens, named "<tree> Study" (user's word, no `??`).

## Wave 83 to 85 (2026-12-22)

### Cast rework Stage B, point 3 rest and point 4 (w83-cast-b1d, w84-cast-b4; plans `docs/plans/w83-cast-b1d.md`, `w84-cast-b4.md`)
- [T1] `chain` is a behaviour hook (`chains()`), not a tag: its text and pricing move with it. Strike now has behaviours, so its `_cast` builds a Cast and each chain hit asks hit reactions (Interject) as a plain attack's roll did.
- [T1] Humble is a plain negative `max_hp` (untagged; a later `max_hp` mul would scale the cut: one rule for max HP).
- [T1] `heal_from` heals by the overflow of the holder's whole mitigation against the blow: same numbers for Flamecharmed alone; other fire or ally resistance on a Flamecharmed unit feeds it, and so does any unit given `heal_from` and resistance past 100%.
- [T1] Shields Up's cut is `mitigate [guard]`, the blow tagged `guard` only while the shield is raised; a later "+N% guard" item or status is data and stacks.
- [T1] HOST-DECIDED: Asphyxia stays the condition's own stat (option b): a reusable status with a Glossary term, and `max_hp` has no exact scale form (float error at .5 ties). Reopen when a second share-of-max-HP effect wants a scale.
- [T1] Evade is one component with switches (reach, ease, stay, slack) and a number (efficiency); texts kept word for word.
- [T1] `save_status` `landing` carries the rider (foes only, a SAVE with the hit's tags) and the whole cast on anyone but the caster (plain check, shown as a contest; Brain Drain). An interrupt on a stop is generic: any `save_status` target left stopped breaks attention (Stun only today). Bag key `stunned` to `afflicted`.
- [T1] `roll_tweak`'s `needs` / `unless` gate every number it adds. Bludgeon, sutemi and poach keep their own behaviours (conditions are not hit tags).
- [T1] Judged not families, kept: `reaction_strike` (three trigger rules behind a switch), `transfer` (energize and energy_transfer: source, timing, overflow differ), command/affinity, hitch, snatch.

### Ideas chunks (w84-ideas-chunk; `docs/plans/w84-ideas-chunk.md`)
- [T1] The progress mark is a gold strip on the Ideas button's foot (no text); ideas show as found; one member thinks a frame, a second press queues.
- [T1] `Unit.gd` touched only by two optional parameters (`unlock(s, given)`, `spec_options(given)`).

### Balance (w84-balance; `docs/plans/w84-balance.md`)
- [T1] Humble and Brain Drain are not fixed by numbers: their only AI value is `_debuff(harms)` (rank I: at most one harm-turn). A real fix is the debuff valuation (code) or rank II+ play.
- [T1] Pray at rank I is a content gap (Eros, Sol, Vetruvis, Drael have nothing near at level 1), not forced.
- [T1] The AI recasts Interdict on an already-Interdicted foe (`score()`'s `effects[0] in r.effects` misses it): a drag, not dominance; card `w84-interdict-repeat`.

### The skill tweak (w84-skill-tweak; `docs/plans/w84-skill-tweak.md`)
- [T1] Tint is a read with one consumer (a blow's damage number takes its dealer's tint) until the sprite dye pass lands; it will read the same call.
- [T1] The Ring of Blue Blazes is `Items/ring_of_blue_blazes.tres` (item.py, `--human`, epic, ring and water): no bespoke code existed, so "becomes data" is the item; in no loot table (none named). Its line: "Skill rank: +1 (fire); gains Water; drawn blue" (`SkillTweak.hue_name`).
- [T1] `skill_stat` asks with `skill_tags` when the unit carries a tweak (a water rank effect counts a fire skill made water).
- [T1] 52 raw tag reads routed through the user; 28 left for stated reasons (build-time reads, hotbar slot types, display, static per-skill terms).

### The AI's guard reach (w85-shields; `docs/plans/w85-shields.md`)
- [T1] A guard's radius is an aim range, not a reach to act from: `AI._reach` skips guard skills rather than lowering Shields Up!'s radius 8 (`_guard` needs it to face a foe that can strike next turn). Other long-radius non-strikes (a heal, a far buff) still widen `_reach`: intended.

## Wave 85 to 86 (2026-12-22)

### Stage B point 4, the rest (w85-cast-b4b; `docs/plans/w85-cast-b4b.md`)
- [T1] The layer family is two real members (fog_bank, well_up); `Behaviours/layer.gd` (shape x ranked ground payload) and `Battle.lay_ranked` / `ranked` replace `Battle.fog()` / `flood()` (kept as one-line wrappers). Flamewall (fire is `Battle.flames`) and zone (a `Battle.Zone`) lay different things by different rules: kept, not folded.
- [T1] layer.gd's occupant rule is general (whoever stands on a laid tile meets the ground, `ground_afflicts`; was Fogbank only). Re-laying matches by base terrain (`ranked_from` meta). Footprints drop off-map tiles. Digests unchanged.
- [T1] On-hit riders: one afflict rider (venomous_sting) and one damage-pooling rider (heavy_strike): no family. venomous_sting generalised into `on_hit.gd` (a passive's constants as data); heavy_strike kept.
- [T1] Spawners are already a family by inheritance (`summon_per_rank`); pet has no count, cap or tether. Nothing left to fold without switches. Guard is not a layer. Behaviours 107 to 106.

### Debuff renewal and the Ring (w85-ai-debuffs; `docs/plans/w85-ai-debuffs.md`)
- [T1] Debuff valuation: no price change. The premise (the AI undervalues Humble, Brain Drain, Haluca) failed the duel evidence: pricing Brain Drain higher is worse play (harm price 0.15 to 0.4: 47% to 12%); Humble was already over-cast (92%). The lever was not the valuation.
- [T1] A debuff is worth what a cast would add to its target: `AI._added()` (turns lasted less what the target bears; its own side's cast read with turns left, else read on it) and `AI._renewal()` (scales cc and the effects floor in `score()`); `_debuff()` sums `_added()`. Replaces `_pick`'s flat -1. Interdict casts 3.3 to 1.3 a fight; Haluca now casts (Hex is no longer recast).
- [T1] Ring of Blue Blazes (epic trinket) is in `Loot/alabaster.tres` (the mixed table holding the other epic insignias), weight 1.

### Dominance (w86-dominance; `docs/plans/w86-dominance.md`)
- [T1] Death's roll read `req[0]` only: `Skill.roll_bonus` / `roll_per_rank` were ignored for stands_in skills. `slay.gd` takes() and odds() now add them (forecast and roll agree). No new Skill field. Level Down (`level_drain.gd`) still ignores it.
- [T1] Humble's cap `cut_share` / `cut_min` became `@export` knobs on `humble.gd`; a cut of 0 (a pure heal lock) wins 20/12/13%, too weak, so the 1 HP cut stays and price was the lever. Resolves the T3 ask in w85-ai-debuffs (a number, so T0).

### Follow-ups (w86-misc-follow; `docs/plans/w86-misc-follow.md`)
- [T1] The battle hotbar's arrange code lives inside HUD; the Library desk reuses the shared parts (SkillSlot drag/drop, `Unit.bar_place` / `bar_clear`), not HUD.
- [T1] A glare's decay also scales damage (strength carries both).
- [T1] Fang redraw only on icons byte-equal to the old auto draw (none was hand art).

### AI follow-ups (w86-ai-follow; `docs/plans/w86-ai-follow.md`)
- [T1] New Behaviour hooks `breaks(c)` and `tethered(c)` (default 0, like `foils()` / `bodies()`), not Skill fields: the AI asks the behaviour, no per-skill branch.
- [T1] Reflex foils only a skill that breaks concentration (Jam, Stun); a Strike-leftmost holder foils nothing. Only `_pick()` (single-target blows) weighs it; `_blast` and `_lay` do not (20/80).
- [T1] Tether: a new body's level comes from the scene root's `level` (pool: its first unit); Theseus (a Monster) reads level 1 per body, so its price stays crude.
- [T1] Replies use the unit's int-gated planner (`Anticipation.depth`): a dull unit fears only the ground. Doomed-anyway: a fatal bleed also gates walks; a flee out of foes' reach loses the replies, so fleeing works. No worse-than-staying exemption (logged for review).

## Wave 86 to 87 (2026-12-22)

### Timing tests (w86-timing-tests; `docs/plans/w86-timing-tests.md`)
- [T1] Median over worst: a regression that slows every frame shows in the median; an unsliced search shows in `frames >= 5`.

### Tidy (w87-tidy; `docs/plans/w87-tidy.md`)
- [T1] A fixed render_fight budget is none: any ms limit, even on work time (`Pace.work_ms`), still moves with CPU load; 0 is the only reproducible setting, and AI turn costs now show whole in frame times.
- [T1] A unit takes a study by carrying it (its pack, the existing carried-items list): it counts for its own ideas, the stash's for everyone's; kept, not used up. No learn-an-item mechanic exists, so "learned" is not used.
- [T1] Named builds are a shared shelf (any member of the class, `fits`); letters are one member's own slots. Folding would drop the sharing or duplicate it per member: kept apart on purpose, no save migration.

### Cast rework, the rest (w87-cast-b-rest; `docs/plans/w87-cast-b-rest.md`)
- [T1] The hook is `chain_hits()`, not `strikes()` (that is Opportunist's). The chain's landing tail (land, miss, expose, cover, kill, striding, used, hurt_by, struck) stays in `_cast` as the stands_in() branch's does: the behaviour owns its rolls, Battle owns the landing.
- [T1] Slam Jam's contest gate stays on `jam.gd` (a `contests` switch): it gates jam's interrupt, not a status of its own; joining contest_rider would split jam in two for no reader. contest_rider's `$contest/$rank/$s` are filled with `String.format`, as save_status's `says`.
- [T1] `cast_paced()` is built because the card's condition holds (pre-apply 5.0 ms mean on the M3, about 20 ms on the target, over a frame). The plan step alone would save nothing (0.15 ms); the steps before it are the cost, and they pace safely between themselves: the HUD takes no order and the clock stops while one resolves.
- [T1] Only the player's unit-target orders are paced. Tile casts, choice casts and the AI's casts stay whole (about 20 synchronous AI helpers: a coroutine cascade through AI.gd). Inputs pressed during a paced cast are held and replayed, not dropped: the user's F281 words: "if player clicks at 1 second mark, they did something at 1 second mark".
- [T1] Level Down is weak in duels (L1 13%, L5 3%), not dominant, so the card's tune does not apply; `roll_bonus` stays 0.
- [T1] The Gist lead applies to all five investigated.gd skills: their pre-fold gists also led with it.

## Wave 89 (2026-12-23)

### Feedback (w89-feedback, plan `docs/plans/w89-feedback.md`)
- [T1] *`Feedback` is a class_name with a static API (`fire`, `set_param`); its node is the autoload `FeedbackHub`. With no node (headless tests) a cue decides but plays nothing; `Feedback.fired` records the wiring.*
- [T1] *turn_start: one cue, two stingers picked by `ctx.side` (ally / foe). confirm: one sound pitched by the skill's stat (six pitches), not six files.*
- [T1] *Buses: interface cues on UI, cast outcomes (half_baked, fizzled) on SFX, music on Music.*
- [T1] *turn_end plays when the player ends the turn with time left; out of time plays out_of_time instead.*
- [T1] *Heartbeat at the last three ticks' marks; ticks at 7, 3, 2, 1 s. The label's 1 px grow rides the pulse, steady under Reduce motion.*
- [T1] *Music plays from the first player turn to the HUD leaving; tension = 1 - left / 15 s on the player's turn, else 0.*
- [T1] *A cue part's Settings toggle is one generic field (`CueComponent.pref`); SettingsPanel tells Feedback of every change in `_put`.*
- [T1] *Clock numbers in a new `FeedbackTuning`, not HudTuning (w89-reticle owns HudTuning edits this wave).*
- [T1] *Target lock speed a picker on Gameplay (Normal 1.0, Relaxed 2.0); Reduce motion on Display; Audio a tab before Stats.*

### Targeting reticle (w89-reticle, plan `docs/plans/w89-reticle.md`)
- [T1] Two stats: a left-to-right gradient (as `{g:}` in summaries), not a hard split. -- alt: split diamond halves.
- [T1] Lock flash and pulse run from when Overlay first sees a cell locked (`_locked_at`); the interface has no timestamp.
- [T1] A cancel shrinks the reticle as last set, even after the list dropped it (`_gone`).
- [T1] Reduce motion (pref `reduce_motion`, default false, read each second): no scale or pulse; fades, grey and the lock's one flash stay. *Read "colour changes only" as allowing alpha fades.*
- [T1] A dark shadow line under the outline so white reads on pale ground (`shadow` knob; 0 drops it).


## Wave 90 (2026-12-23)

### Cast fill cues (w90-cast-cues, plan `docs/plans/w90-cast-cues.md`)
- [T1] *One listener (`FillCues`, HUD `fill_cues`) answers `fill_event`; HUD input code fires no cue. The kind-to-cue table is data (`FeedbackTuning.fill_cues`), so a new kind or a swapped cue is a resource edit.*
- [T1] *The lock_fill gate is seconds into the fill (charge / `CastFill.rate()` at the number filling), not charge: with three targets each fills slower, so the 0.08 s still means 0.08 s. A resumed fill (kept charge) is audible at once.*
- [T1] *lock_fill is silent once full (the chime takes over) and fires at most every `lock_fill_every` s from the listener (progress ticks every frame), so `Feedback.fired` is not flooded.*
- [T1] *A half-baked cast plays half_baked and then the confirm (both events fire; the confirm is the commit); a fizzle plays only fizzled.*
- [T1] *Reticles draw on `Overlay.top` (z 10, above units and their bars, below the HUD's CanvasLayer panels), not a new node; Overlay's interface is unchanged. Drawing there also puts them above the odds brackets, picks and targeting wash they already covered (they were drawn after them).*

### Reticle contrast - w91 (`docs/plans/w91-reticle-contrast.md`)
- [T1] *One always-on rule: a black halo under the reticle outline (white under very dark lines), strong when the stat colour and the tile's average colour are close in luminance, easing to the old `shadow` when they differ. Inner lines stay bare so the diamond stays light and thin.*
- [T1] *The halo colour follows the line, not the ground: black under every shipped stat colour (a white halo washed them out in the first try).*

## Wave 91 to 93 (2026-12-23)

### Builders (w92-builders, PR #5; `docs/plans/w92-builders.md`)
- [T1] Shortcuts are Ctrl/Cmd+S, +Shift+S, +Enter through `Builder._shortcut_input`, not input-map actions (`project.godot` belonged to w92-ui-sound); pad shortcuts wait for actions.
- [T1] One Help page for all four builders (`docs/help/builders.md`), listed after Terms.
- [T1] `ui_check.gd` changes are checker fixes (a threshold or walk reading), not game changes.
- [T1] Regenerated `docs/help/generated/checks.md` (stale on main; `help.py check` failed before the change).

### UI feel (w92-ui-sound; `docs/plans/w92-ui-sound.md`)
- [T1] One cue per role, nine in all; hover and focus apart (a pad has no pointer, so its focus tone is louder than a mouse's incidental hover). Rate limits read from the cue's own `CueSound.cooldown`, not a second table.
- [T1] Opt-out is the meta `ui_silent`, checked up the parents at fire time. Marked: `SkillSlot` (its use is the cast fill's cues). End turn keeps its press: `turn_end` is a different, conditional sound, layered.
- [T1] "Back" is by text or node name starting back, close or cancel, overridable per button with meta `ui_cue`; `ui_cancel` sounds back only when a control holds focus.
- [T1] A tab sound on `tab_clicked` and on the shoulder action; programmatic `current_tab` changes stay silent. Sliders sound only held or focused, for the same reason.
- [T1] The hub reorders itself to the root's last child because Godot calls `_input` on later nodes first; that lets LB/RB mean tabs when a tab bar shows and units otherwise. `Controls`' "hears every input first" comment is left alone.
- [T1] Focus ring: pale 2 px, 1 px outside, because the old 1 px gold ring was indistinguishable from the gold selected border. Gold stays "chosen", white is "here".
- [T1] No neighbour dead ends found on Entry, Settings, Party, Arena, Home's bench menu or the Library (`focus_walk_test.test_halls`): no neighbour edits.

### Sound Lab (w92-sound-lab; `docs/plans/w92-sound-lab.md`)
- [T1] *Non-destructive shaping lives on `CueSound`* (host): one shaping path `SoundShape`; the cue caches its shaped stream, so Feedback plays what the Lab previews; default shaping plays the stream untouched.
- [T1] Dead zones are in source seconds (they stay put when the trim moves); fades run from the trim's start and to its end, linear in amplitude.
- [T1] `loop` counts as shaping (a looping cue bakes so the WAV's loop is set). No cue in the game loops today.
- [T1] *Export* (host): `SoundExport.write_all` writes the Cue .tres, a baked 16-bit WAV and an AudioStreamPlayer .tscn that embeds the baked stream (works at once, in both places).
- [T1] Folders: a source run writes `res://Assets/Audio/`, `res://Cues/`, `res://Scenes/Sounds/`; an exported game `user://sounds/` and `user://cues/`; the draft in `user://sound_lab/`.
- [T1] A baked WAV never overwrites a stream its own cue shapes (`<name>_shaped.wav`). OGG export waits on an encoder.
- [T1] Never writes in `Assets/Sounds/` except a Keep/Reject click setting `"review"` in `manifest.json` (whole numbers written back as integers). A raw library file loads from its bytes.
- [T1] Shortcuts read in `_input`, off while a text field has focus. Undo is Godot's UndoRedo (a drag is one gesture; opening another sound clears it). Portrait stacks the library over the editor.
- [T1] Title "Sounds" (plain word); names typed in the Lab are the person's (no ` ??`). `ui_check.gd` gains a `sounds` state and the `sound-lab` region.

### Forges plan (w92-forges-plan; `docs/plans/forges.md` section 8)
- [T1] *Forges are `ForgeShell` scenes of Builder tabs on PR #5's kit, not five apps.*
- [T1] Players compose rules, never author them: tags, Effect stats, behaviours, hooks and knobs stay code-owned; an unknown tag is refused (precedent `skill.py check_tags`).
- [T1] "Targeting patterns" is a `Pattern` resource read by area behaviours, not a `Skill.gd` field (precedent: `layer.gd`'s shape and payload split). Kind ids burst, square, ring, line, wall, cone, cross, chain; layer's `disk` is `burst`, `line` is `wall`; `chain` is only a pattern kind, not `Behaviours/chain.gd`.
- [T1] *Player content refers by `user:<id>` / `user://content/...`, beside shipped ids; old saves load unchanged; no version bump. Additive, so not a save-rule change; if the user reads it as one it joins D2.*
- [T1] Player files with scripts outside `res://Scripts`, `Behaviours` or `addons` are refused (embedded GDScript).
- [T1] Editing an AI-made thing keeps `ai` until its name is edited (changes PR #5's adopt).
- [T1] Editor saves never re-serialize shared Roles, Trees or Loot with `ResourceSaver`; wiring goes through a new `skill.py wire` (changes PR #5's "Its class can learn it").
- [T1] Validation: one GDScript rule set the game runs; parity with Python proven by a mutation table (`Util/parity.sh`); later the Python checks call it. Known tags ship as `Assets/content/known_tags.json` written by `skill.py`.
- [T1] Forge actions are registered at run time by `Keys.gd`, not in `project.godot`; tabs use UiFeel's `ui_tab_prev` / `ui_tab_next`.
- [T1] *The event log is the History (host reading, adopted): `ForgeLog` replaces the planned `History.gd`; undo, redo, rewind, replay and recipes are one system.* Titles come from atom names and field labels, unique per resource; the compacted log is `<file>.recipe.json`, the full log `user://forge/logs/<gid>.json`.
- [T1] Hidden unique id and Keyed live in resource metadata (`metadata/gid`, `metadata/keyed`), no `Skill.gd` or `Item.gd` field (the field route would be the T3 one).
- [T1] Keys are items with a new `key` slot, tagged `key` + the forge's id; one gate `Expanded.open(forge)`.
- [T1] The Fibrous Tonic instils a property (`Properties/bearded.tres`, tag `beard`) through a new Book-group field `instils`; used up; used out of battle. *"halflingnot male" read as "halflings, and units that aren't male".* It drops from existing humanoid loot tables at the uncommon weight.
- [T1] Facial hair is `Assets/parts/facial_hair.json` (species x presentation; presentation = the sprite tags masculine, femme, neutral). Species = `Race` (gains `body`, `beards`); dwarf and elf added as Races. *Animation style = the figure kind (pose sheet, prefab doll, UV doll).*
- [T1] `Game.stash` becomes an `ItemStore` (dict by gid + tag index); the save stays a list plus gids (additive).
- [T1] *Entry's starter creation becomes Soulforge's Starter tab; New game opens it.* *Sound Lab is a tool on the Crucible hub and a jump target, not a sixth forge.* `./gui` is a hub dev tool in debug builds only (*reading: the five forges don't list a UI forge*).
- [T1] Help pages (`docs/help/crucible.md`, one a forge) are owned by the card that builds the screen (*host to confirm in the card*).

### Pattern (w93-pattern; `docs/plans/w93-pattern.md`)
- [T1] The footprint is one atom: layer's `size` and `falloff` moved into its `pattern` with `shape`.
- [T1] Migration: Fogbank (default disk) is an explicit `burst`; Well Up was `square` (no shipped skill used `line`), carried as `square`, size 1, falloff 1.
- [T1] All five behaviours take `@export var pattern: Pattern`; none = their built-in, so any area payload takes any pattern (.tres only).
- [T1] Beyond the plan's fields: `widen` (cone degrees a rank past I), `levels()` trailing `wide` and `occupied` (chain's hops); `width` is cone-only; line and cone start at the caster; `from_caster` moves the centred kinds onto the caster.
- [T1] `size` -1 means what the behaviour's rank reaches (layer rank range + radius_mod's mod, zone rank impact, cone area_reach, fireball `Blast.size`, flamewall range rank).
- [T1] zone keeps "a tile left at 0 isn't in it"; layer keeps level-0 tiles in its footprint, as before.
- [T1] A cone lands on units by footprint membership (was `Battle.in_cone`), its expose walks the footprint, not `map.get_used_cells()`; `Blast.blow` likewise. Same set, digest unchanged.

### Picker (w93-kit-pick; `docs/plans/w93-kit-pick.md`)
- [T1] Rows are Buttons in a ScrollContainer (not Tree or ItemList): UiFeel's cues and the focus style come free; rows are dressed lazily within 4 ms a frame.
- [T1] The popup is a `CanvasLayer` (layer 90) with a dim backdrop, not a `Window`: stretch, theme and focus match every screen, a click outside closes.
- [T1] Tags load lazily and only when a filter needs them, so an unfiltered open never loads 375 skills. No `Form.gd` change was needed.

## Wave 93 to 95 (2026-12-23)

### Kit edit (w93-kit-edit; `docs/plans/w93-kit-edit.md`)
- [T1] Title = the row's label, one per path (`Form.title_for`); the atom title ("Curly Hair") is a `title` option a builder passes; the recipe keeps the last event per path (title-only compaction replays wrong when a path has two titles).
- [T1] Start from is one whole-object event (path ""), undoable; a resumed draft with no readable log begins from "Start from: Draft".
- [T1] Name edits are diffed from the form snapshot (`note_all`), so whichever field holds the name works.
- [T1] Recipe file `<id>.recipe.json` (not `<id>.tres.recipe.json`) so `.tres` lists ignore it; written beside Save and Add to game.
- [T1] Saved drafts stay in `<kind>s` folders; `Catalogue.DRAFTS` moved, old drafts copied once.
- [T1] The UI builder does not autosave (it edits live game settings).

### Content (w93-content; `docs/plans/w93-content.md`)
- [T1] Skills save as `user:<id>`; items, factions, roles by `user://content/...` path; every Save load goes through `Content.load_path()` (scan first); no VERSION bump.
- [T1] `Content.all()` lists on every call; `Army.scenes()` re-reads on `Content.stamp`, so Content never reaches into Army.
- [T1] Scan verdicts cache by path + text md5; the scan fails closed (non-text, empty, a foreign ext path, nesting past 8, a uid that resolves elsewhere).
- [T1] `user://arenas` stays a read dir of the arena kind and `save_preset()` still writes there; new arena saves move to `user://content/arenas` when w95 points the builders at Content.
- [T1] Player icons at `<ROOT>/icons/<kind>/<id>.png`; a game unit's icon is `Units/<PascalCase id>.png`.
- [T1] `res.duplicate()` copies metadata, so a runtime copy keeps its template's gid; "save as new" must `remove_meta(&"gid")`.
- [T1] A unit's gid is on its scene root; `PackedScene.pack()` of an instantiated unit flattens it, so Soulforge writes `instance=ExtResource(unit.tscn)` text as `unit.py` does.
- [T1] `Skill.ICONS` / `Item.ICONS` consts kept; `Save.ITEMS` removed (unused).

### Crucible (w94-crucible; `docs/plans/w94-crucible.md`)
- [T1] The hub opens the Sound Lab hosted (Back over a ground; `closed` or B / Esc returns); no lab edit beyond `ui_silent`.
- [T1] The four builder scenes carry `back_scene = Crucible.SCENE`; the test makes every later non-hosted forge scene do the same.
- [T1] `CrucibleTuning.locked` shuts every forge at once; `gates` words other than `open` count as unmet until D1 adds rules.
- [T1] Home returns by `Home.come_back_from(cell)` / `Home.arrive`, replacing `back_from_library`.
- [T1] Home labels all sit 18 px over their mark (the bench's moved up 4 px).
- [T1] A locked tile's press is the error click (meta `ui_cue` = `ui_error`) and opens nothing; no sentence.

### Validators (w94-validators; `docs/plans/w94-validators.md`)
- [T1] `const DOES` in ContentCheck.gd is the one list of "does something" hooks; skill.py's HOOKS reads it.
- [T1] Python `check_names` flags every skill sharing a shown name, not only the first by id.
- [T1] known_tags.json has two lists: `skills` and `scripts`.
- [T1] "An active has a cost" applies to player (user://) skills only: 27 shipped free actives are design.
- [T1] A `behaviour` kind (a Script) covers skill.py check_behaviours' file side; "no skill uses it" stays file-level.
- [T1] Rules left to Python (file-level): refs, uids, stubs, unused behaviours and icons, the field ceiling, declared fields, traits and equipment wiring, cost profiles, loot tables, Bio / unit.py sync.
- [T1] Unit rules read the scene root's own properties (SceneState), as unit.py reads the text.
- [T1] A terrain whose art is gone makes every resource naming it fail to load (Fogbank): forge_check reports them, Python misses them; the parity row uses Foliage.
- [T1] `problems(..., others)` takes player skills' names until `Content.all()` lands (done in w94-wire); `shipped()` is where Content joins.

### Kit shell (w94-kit-shell; `docs/plans/w94-kit-shell.md`)
- [T1] `Builder.check()` is the one problem list; `problems()` stays a `PackedStringArray` of the bad words; warns mark and count, never block.
- [T1] Badges count bad only; status line `N bad  M warn  <last action>`; a problem whose prop has no form row marks the name box or shows only in the count.
- [T1] Save needs only a name (R17: drafts never lost); Add to game and Try it wait on bad. Was: Save refused while any problem.
- [T1] SkillBuilder's `_clash` / `_names` are ContentCheck's `name taken`; a copy of a shipped skill may keep its name (`_came_from`); `others()` = player skills' names.
- [T1] Skill expanded props are `scaling` and `no_density`; the hand price stays open until the cost profile; `ai` is not in the form.
- [T1] A blank skill with only a name reads `density unfit` (bad): it has no effect, so Try it waits (w94-validators' rule).
- [T1] Keyed is sticky (marks, never unmarks); a Start from that already has `scaling` set marks a copy Keyed (R27 as written).
- [T1] `forge_id()` = the shell's `forge` or the builder's own; `Expanded.open(forge)` reads `Expanded.debug` then `owns(forge)` (a stub for w96-keys).
- [T1] No `Tuning/feedback.tres` rows: `Feedback.fire` finds `Cues/<name>.tres` by name.
- [T1] Jump buttons come from `Form.TOOLS` by field class and `opts.jumps`, which only a shell gives; the Icon tab is offered when `IconBuilder.gd` exists, its Back returns to the field.
- [T1] Start from is a `StartButton` with OptionButton's calls, opening the Picker; recents kept under scope `Start`.
- [T1] In a shell the first builder makes the top and bottom bars, the rest `share()` them; handlers go through `me()`; hidden tabs ignore keys.
- [T1] The Sound Lab is hosted over the forge as the Crucible hosts it; the work is flushed first.
- [T1] Recent drafts are scanned in `Crucible.recent_drafts()` (newest by file time, kinds from the FORGES rows); a resumed saved draft is copied over the autosave, the old one `Drafts.retire`d.

### Pixel (w94-pixel; `docs/plans/w94-pixel.md`)
- [T1] ForgeLog needs no new method: one generic `record`, path `pixels`, title "Pixel", shown `[tool, colour]`.
- [T1] IconBuilder is its own Control, not a `Builder` subclass: an icon has no Try it (Save is the primary action) and Builder was being rewritten.
- [T1] In a built game the owner's icon path is the player's folder even for a shipped id; no game code reads that override yet.
- [T1] One event per stroke at release (before / after images), not per pixel; a 32x32 stroke is about 11 KB of JSON.
- [T1] Eyedrop leaves no event and keeps the tool; fill is 4-way, exact colour (clear = any alpha 0); mirror applies to fill too.
- [T1] `Feedback.fire(PLACE)` with a const, not a literal, so `sfx.py check` passes before the cue file exists.

### Wire (w94-wire; `docs/plans/w94-wire.md`)
- [T1] `Drafts.key_of` uses the gid only when the object already has one; it never mints a random key for an unsaved thing (it would orphan its autosave). `ref` always mints.
- [T1] `resolve` tolerates a file with no stored gid and refuses only a different one.
- [T1] The parity test runs python through `OS.execute`; it skips when `python3` is absent.
- [T1] The wipe uses `Drafts._remove`, not a new Content method.
- [T1] The metadata check is `startswith("metadata/")`, as item.py.

### Verbs a (w95-verbs-a; `docs/plans/w95-verbs-a.md`)
- [T1] Landing goes through `apply_at()` (Battle's one `_land()`), not a `cast_at()` that returns handled after payment: every behaviour on a skill still lands, so a forged skill can lay a trap and drop a zone at once.
- [T1] `unchanneled()` hook instead of `end_channel()` reading `rifts`: a channel's end is an event any behaviour may answer.
- [T1] `AI._lay`: a leaving skill with no footprint covers its own tile (the trap's old `[at]`).
- [T1] Rift's rank impact stops at III (`Battle.rift_difficulty()` clamps at 1.5): its line names the rank it reads and the cap; `sweep_test.test_describes_as` unchanged. *Ranks IV and V add nothing (max_rank 5): a balance reading for later.*
- [T1] A bare `trap.gd` (no Terrain) says "Sets a trap".
- [T1] Overlay previews an area skill through its behaviours' `levels()` (zone, layer: their Pattern), falling back to `Battle.zone_levels()`.

## Wave 95 to 96 (2026-12-23)

### Skillforge (w95-skillforge; `docs/plans/w95-skillforge.md`)
- [T1] The atoms are one new file, `SkillCompose`, at the top of the Skill form, not `SkillBuilder` code: damage chips, intensity words, a Pattern block per behaviour, hook chips, an Icon button; a pick is one `Form.atom()` event (titles "Damage type", "Intensity", "Pattern", "Behaviour", "Status"), the generic form below stays reachable.
- [T1] Intensity sets the rank I dice from a word, clears flat power, leaves `Skill.intensity` unset (SkillTerms derives the same word); the price stays live.
- [T1] A blank skill is priced "even" (ap 0), so the hand price (ap, cost) is an expanded option; Expanded = ap, cost, scaling, no_density, ai, Keyed against the skill it was copied from (`_origin`); a resumed draft forgets its origin.
- [T1] Add to game: a source run writes res://, a game publishes to `user://content/<kind>/` after ContentCheck's bad count is 0; `Builder.can_add()` shows the button; `others()` leaves out the skill's own file.
- [T1] The Status tab is `EffectBuilder` (kind `effect`): a Stat Picker, "Put on skill" copies the status in, Try it puts it on foes; a published status joins `Catalogue.of(&"Effect")`.
- [T1] `ForgeShell.pages` is `Array[Control]`: the Icon tab is an `IconBuilder` opened on `icon_owner()`; while a tool tab is up the shared top bar, Undo, Redo, Try it and the status line hide (Back stays); B goes back. A builder names its tab with a const; the host merged this and w95-worldforge-tiles' `TAB` into one, `TAB_NAME` (R75).
- [T1] `Catalogue.KINDS` (class to content kind) reads `Content.all()`; `DIRS` keeps only classes Content has no kind for; `Pattern` joins `INLINE`; a behaviour entry's tags are its hooks.
- [T1] `ContentCheck.check_icons` looked beside the file, not at `icons/<kind>/<id>.png`: the "no icon" warn never cleared; fixed to `Content.icon_path(kind, id, true)`.
- [T1] `./gskill` runs `gun --scene res://Scenes/Forges/skillforge.tscn`; `Util/god` untouched (siblings edit the same line). Crucible row: scene skillforge.tscn, `kinds = ["skill", "effect"]`.
- [taste] Chip labels are tag words as they are; tab "Status" (the user's word in the plan table), class `EffectBuilder`.

### Worldforge tiles (w95-worldforge-tiles; `docs/plans/w95-worldforge-tiles.md`)
- [T1] The two last inline set pieces (`Pillared Hall ??`, `Stacks ??`) moved to `SetPieces/pillared.tres`, `stacked.tres`: files sort after inline, so the draw order and every arena's rng use is unchanged (digest identical); the other ten stay inline.
- [T1] The piece folder is read per `Content.stamp`; a publish calls `Content.refresh()`.
- [T1] Try it uses a static `SetPieces.trying`, consumed by the next `make()`: ArenaSetup (w96's) carries no ground yet, and a draft would pollute the player's folder.
- [T1] A tile's strokes are events of the builder's own log through `TileDraft`, so Undo steps form edits and strokes in one order (R23); saved files are plain Terrain.
- [T1] A player tile keeps its look inline in the .tres (Content's scan refuses a PNG ext_resource); a source-run Add to game writes the PNG and a Terrain naming it, and needs `godot --import`.
- [T1] Both builders show Add to game in a built game (it is publish there); `Builder.gd`'s own `source_run` visibility is left.
- [T1] `_came_from` is the id started from or published: an edit may keep it, a new id is "name taken" if a file has it, renaming drops the gid.
- [T1] A scatter-only shipped piece is not offered in Start from; a bare-area piece starts with blank rows of its area's size.
- [T1] A set piece's check lives in `SetPieceBuilder` (ContentCheck has no "setpiece" kind).
- [T1] The Scenario tab is the arena builder as it is (no tab const: its file is w96's); `Crucible` loses its direct scenario tile; `./gscenario` still opens it.
- [taste] Size words Small up to 5, Medium up to 9, Large above; key characters `#~,sS&%@+*=o^` in order; tabs "Tile" and "Set piece" are the user's words.

### Soulforge (w95-soulforge; `docs/plans/w95-soulforge.md`)
- [T1] Three tabs, one unit, one history: Persona and Look extend `UnitBuilder`; `lead()` holds the unit, autosave and actions; the others borrow its `item` and `history`, `_resync()` re-snapshots their forms so none records an edit twice.
- [T1] Nested event paths ("bio/behaviour", "doll/body"): `ForgeLog._write` follows `a/b`; a unit with no bio gets one by an explicit event, so undo removes it.
- [T1] Persona line as a foe reads it = `Bio.line(unit, Read)` for a Read that makes the unit out plainly; a second line shows only when the Persona fields fool.
- [T1] Titles by atom ("Class", "HP", "Skills", "Temper"); a StringName value shows as words; skill lists by name and rank.
- [T1] `LookSeam` is the Look interface (`bodies`, `body_of`, `default_body`, `beard`, `mounts`); body is editable only on a doll the unit owns; the Tavern dresser is one `LookSeam.mounts` entry later.
- [T1] Expanded = level, max_hp, max_energy, the six abilities, movement, reach, the doll's body; Keyed against `_base`, not blank, so a copy of a shipped unit is not Keyed until a lock opens and a number moves.
- [T1] Add to game publishes to `Content.user_dir(&"unit")` in a game, `Scenes/` in a source run; the gid is kept only when overwriting the file it was opened from.
- [T1] `bio` left the Unit tab (Persona owns it); `look`, `vibe`, `aura` left Who for Look; `doll` joins Look. `gunit` runs `gun run --scene`; `Util/god` unedited; `unit_builder.tscn` stays.
- [T1] `adopt()` deep-copies the unit's `bio` and `doll`, shared sub-resources of the scene, or an edit would change every unit made from it.
- [taste] "Persona" is the button that gives a unit a bio, a verb with no sentence.

### Keys (w96-keys; `docs/plans/w96-keys.md`)
- [T1] The Tonic is tagged `beard` (the table said none new): gives it the trim colour; `has_tag` reads worn items only, so no rule sees it.
- [T1] A key's tags are the forge tag first, `key` second, so `Item.trim()` shows each key in its forge's Crucible tint. All eight tags are `--human`, kind `target`; `key` gold, `stash` and `beard` brown.
- [T1] Humanoid tables = `astral_princess` (human), `demonologist`, `icor` (wizard); `alabaster` and `librarium_*` (golems) skipped. Keys in no table (D4's default).
- [T1] `item.py`: `instils` is its own rule (consumable only), `--set instils=<property id>` writes an ext_resource; a slot `key` item must carry the `key` tag. `icon.py` draws a key (ring bow, shaft, teeth).
- [T1] `Item.instil(target)` takes a Unit or a Bio; a Unit gets its own Bio copy and the property's tags at once (they join at `_ready` only).
- [T1] No Stashkey consumer: the limit is the Stash card's (R67).
- [taste] A key's `describe()` reads "Key item: opens Soulforge".

## Wave 96 to 97 (2026-12-23)

### Worldforge Map (w96-worldforge-maps; `docs/plans/w96-worldforge-maps.md`)
- [T1] `ArenaSide.anchor` added (the card named `ground` only): painting anchors needs a home on the data; unset changes nothing (digest). Not a Skill.gd field.
- [T1] A painted height is exact: the dry-anchor rule applies to noise only, so a side may be put in water by hand.
- [T1] Painted ground is laid after grass and before modifier pieces; pieces still lay over it, `keep_clear` keeps anchors' ground free as before.
- [T1] Painting never crops: rows grow to the cell painted, ground past the map's edge is clipped when laid; resizing the map leaves the ground as painted.
- [T1] Painting down to nothing sets `ground` back to null, so an unpainted map is byte-identical to today's file.
- [T1] Flood is the form's level (event "Flood level"), shown as water on the painter; no flood brush.
- [T1] Anchor events record the whole `sides` array (path `sides`, title "Anchor"); a ground stroke is path `ground`.
- [T1] `ForgeShell.first_tab` plus an inherited scene (`worldforge_map.tscn`) rather than a command-line argument: the shell is the one place a tab is chosen.
- [T1] `RowsView` grown (cap 14 px a tile, 4 px least, no grid lines under 10 px) rather than a second painter; `SetPieceBuilder.grounds()` and `swatch()` static, `_tidy` to `tidy`.
- [taste] Title "Map builder"; tools Ground / Height / Anchor / Fill / Ring; height chip `x` ("Noise") gives a tile back to the generator; event values are the brush alone.

### Allforge (w96-allforge; `docs/plans/w96-allforge.md`)
- [T1] One item, one history across Item and Appearance (Soulforge's `lead()` pattern): Appearance extends `ItemBuilder` and borrows its item and history.
- [T1] Atoms are chips and pickers above the generic form (kept in `ItemBuilder.extend_form`): Slot, Rarity, Rank, `+ Effect`, `+ Lends`, Emblem, Scope; each one `Form.atom` event; the generic form shows only the export groups the slot uses.
- [T1] Armor lends `Skills/armor.tres`: picking armor adds it, another slot removes it, each its own "Lends" event.
- [T1] Expanded options are values, not props (legendary and mythic rarity, rank past 3, the key slot): the chips carry the gate (`open_to`) and `_keyed()` is overridden (Keyed when one is held that the copied-from item lacked); a copy of a shipped item with nothing moved is not Keyed.
- [T1] The key slot is a debug build's alone, not the Allkey's: a key an item makes could carry another forge's id and open it. *The brief said "key in debug only"; the Keyed mark is set anyway.*
- [T1] Ramps are baked from the part's source with the doll's own `PartOps.recolor` pass (no item field holds ramps); the part names its `from` and `ramps` in its sidecar and nulls the baked tones so the wearer's ramps leave them be; no builder state, so undo, resume and replay need none.
- [T1] Ramps show only for component parts (a sidecar names materials); an armor set fills its slots at once; a slot picked again replaces its part.
- [T1] The doll preview is the existing one (`ItemBuilder.preview_doll()`: a prefab duelist copy on the chosen body, else a Paperdoll), dressed by `DollLook.frames`; body chips are a preview's choice, no event; `preview_doll` lives on the parent (a parent naming its subclass is a compile cycle).
- [T1] Try it puts a unit of the class picked wearing the item against foes; a consumable sits in its trinket slot.
- [T1] Add to game: a source run writes `Items/<id>.tres` and a placeholder icon when it has none; a game publishes to `user://content/items/` after ContentCheck's bad count is 0; "name taken" is a shipped item or another player file, the last written file exempt.
- [T1] A copy is a new thing: `adopt()` drops the ` ??` and the `gid`; Keyed stays.
- [T1] ContentCheck unchanged (item.py's twin as before); the name rules are the builder's. Crucible row gains `kinds = ["item"]`.
- [taste] Names "Allforge" (the user's), tabs "Item", "Appearance", "Icon"; no `./gall` (`Util/god` untouched).

### Scenarios (w97-scenarios; `docs/plans/w97-scenarios.md`)
- [T1] Roles stay on `Scenes/entry.tscn` (the Starter tab, w98-entry-soulforge, moves them); `role.py check` unchanged.
- [T1] Order by `Scenario.rank` then name; a player's after the game's whatever its rank.
- [T1] A start-screen choice stays a path string (`Home.next_scene`); `Scenario.by_path` finds the resource for `prepare()`.
- [T1] `Scenario.arena` (an ArenaSetup played on `arena.tscn` through `Arena.chosen`) with no scene: the card's "or arena"; none of the six uses it.
- [T1] Map or screen is decided by the scene (a Battle child), not a Scenario flag.
- [T1] Touched outside the card's list: Stats.gd, Knowledge.gd (`key_of`), Home.gd, GamutsTower.gd, ArenaScreen.gd (`Play.go`), Dungeons/*.tres, ui_check.gd, render_fight.gd.
- [T1] Objective lines are plain text, not names; scenario names are the user's.
- [T1] Host's merge fix: the forge kit's Try it opens `Scenario.ARENA_MAP` through `Play.go`, because the `*_play.tscn` wrappers went (24a22435); help pages regenerated for the new Glossary terms.
- [taste] No icons yet (null).

### Species (w97-soul-species; `docs/plans/w97-soul-species.md`)
- [T1] `Race.body` (empty = by size) and `Race.beards` ("free" / "unlock", empty = the table): a species a player makes needs no JSON edit. Elf: size 3, no `body` (the user named none), medium by size.
- [T1] `facial_hair.json` rows: dwarf free x3 (R49); human masculine free, femme and neutral unlock; halfling, elf, `*` unlock x3. A species is its Race file's name. *Human femme and neutral rows are a reading of plan 6.1.*
- [T1] Presentation = a sprite tag (`masculine`, `femme`, `neutral`) on the unit, else its UV figure's, else the table's `default` (`neutral`); an unmarked human is locked until data changes.
- [T1] Wearing a beard = the `beard` tag, the one the Tonic's property gives; the picker ("None", "Beard") is one event "Facial hair"; no beard art exists, so it draws nothing (L14, PR 8's files).
- [T1] The Unit tab's free-text `tags` can add `beard` past the table (as before).
- [T1] A style is on offer when a figure of that kind exists for the unit's art and every `unit_states` resolves through `DollLook.resolve`; a pick gives the unit a copy of that doll on its body, or none for a pose sheet; one event "Animation"; greyed = disabled chip with a `Form.Lock`, no sentence (R18).
- [T1] Species pick = event "Species"; an owned doll also gets the species' default body as a second event "Body"; the body picker stays an expanded option and `UnitBuilder._keyed` ignores a species-default body.
- [taste] Chips in flow rows; one "Figure" card with the body row; preview lines "Dwarf, Stout" and "Bearded" only when worn.

## Wave 97 to 98 (2026-12-23)

### Editor - w97-editor (`docs/plans/w97-editor.md`)
- [T1] The main screen does not host `crucible.tscn` in place (that needs `@tool` on every forge script and on Skill, Effect, Tier, Behaviour, plus the autoload-less statics working in the editor). It is a screen of buttons that plays each forge scene with `play_custom_scene`, where `OS.has_feature("editor")` makes it the source run it already supports; the editor scans when the played scene stops (0.5 s timer). The seam for hosted tabs is `ForgeEditor.editor()`.
- [T1] A builder that runs in the editor's own process scans the file system on a res:// write, and Try it (`Builder.play`) calls `ForgeEditor.play_try`: setup to `user://forge/try.tres`, `play_custom_scene(Play.SCENE)`; `Arena._ready` reads it when `chosen` is null and uses it up (`take_try`).
- [T1] `author` on Builder ("person" default, `ForgeEditor.AGENT`); `credit` in `add_now` sets `ai = true` where the thing has it, else appends ` ??` once to the name (items).
- [T1] AI-made copy: `SkillBuilder.adopt` keeps `ai`; `set_item_name` clears `ai` when the name changes (editing the name is the review). Item, SetPiece and Terrain adopt are not changed (files outside the card).
- [T1] `Builder.add_now()` is Add to game without a screen; the tool check (`ForgeEditor.TOOLS`) runs after a write under `ForgeEditor.root`, its count (`_tool_bad`) joins the badge and never disables the button.
- [T1] `ForgeEditor.root` ("res://") is where Add to game writes; tests and `--to` point it elsewhere; `ForgeEditor.runner` replaces running a tool (tests).
- [T1] Skill Add to game writes the .tres, a placeholder icon, then `ForgeEditor.wire` for "Its class can learn it" and the tree + "after" picks; no ResourceSaver on Roles or Trees. `Catalogue` offers `SkillRoot` = `Trees/*.tres`.
- [T1] `skill.py wire <id> [--role R,..] [--tree T (--after S | --root N) ...] [--dry-run]` reuses `put_on_tree` / `put_in_options`; a skill already there is skipped with a line, exit 0.
- [T1] `Util/recipe.gd`: `god build <kind> --recipe <file> ...` for skill, effect, item, terrain; exit 0 added, 1 not added, 2 usage. Unit is not offered (its blank is a scene).
- [T2][taste] The plugin screen is plain buttons (the forges' own names, no `??`).

### Verbs B - w97-verbs-b (`docs/plans/w97-verbs-b.md`)
- [T1] `Cast.refused` rather than a Variant return from `cast_at()`: one generic flag any takeover can set; Rift's true-and-done is untouched.
- [T1] The channel's start lands through `apply_at()` like every tile verb, so a forged skill can channel and drop a zone at once.
- [T1] `channel.tile_target()` is `tile`, not `area`: `area` would put Metea in `AI._blast`'s path and change the sim; `Skill.target()` still says area through `channels()`.
- [T1] A `gripping()` hook (one word added to `ContentCheck.DOES`, outside the card's list) rather than Battle reading `grip.drowns`: the drowning rule sits with its describe, and Hitch's bare grip has a hook so "does nothing" passes.
- [T1] The gist phrases and keys (cc, magic_damage) moved to the behaviours' `gist_parts()`; `Gist.FIELD_KEYS` is empty.
- [T1] `channel.gd` and `grip.gd` say `foresees()` false: true put Drown in `AI._line_up()`, reordered `Battle.units` and moved the soak digest (1155142943 to 2797412216); found by diffing per-seed AI logs.
- [T2][taste] grip's gist phrase: "holding it" for a bare grip, "drowning it" with drowns.

### Journeyforge - w98-journeyforge (`docs/plans/w98-journeyforge.md`)
- [T1] A step is a Scenario, an ArenaSetup or a Dungeon (`Array[Resource]`); "arena preset" and "map" are both ArenaSetups; a hand-made map scene goes in as a Scenario (Scenario tab, Put in journey). No new Scenario field.
- [T1] Venture on is not gated on winning (D3 default: no new rules); after the last step the journey ends and Venture on falls back to `Home.next_scene`.
- [T1] The active journey is a static (`Journey.active`, `Journey.step`), not saved: a restart drops it.
- [T1] `start_level` is a floor on `Game.level` at begin (lifts, never lowers); `party_size` cuts `Game.party` at begin; `carry` is appended to a copy of each arena step's modifiers (map scenes have no modifier seam without Battle edits).
- [T1] Try it plays a deep copy, sets the starter out when there is a hero, and returns to the forge through `Builder._menu_back`.
- [T1] ScenarioTab's draft kind is `way` (the Map tab's `scenario` would collide in Drafts); Crucible kinds `["journey", "way"]`.
- [T1] Objective rule: warn "too wordy" past `GOAL_WORDS` words or ending in "."; warn "no goal" when empty; bad "nothing to play". Name rule: "name taken" against `Scenario.all()` unless copied from it.
- [T1] `Scenario.gd`'s objective comment rewritten (it is the form row's tooltip), one line outside the card's list.
- [T2][taste] Words: tabs "Journey", "Scenario"; "Steps", "+ Step", "Up", "Down", "x", "Party", "Start level", "Carried", "Plays", "Scene", "Put in journey"; Arena objective "Custom battle". No `??` (plain words or the user's).

## Wave 98 to 99 (2026-12-23)

### Unit card - w98-unitcard (`docs/plans/w98-unitcard.md`)
- [T1] The card is a scene (`unit_card.tscn`, moved verbatim from hud.tscn, `%Card` kept on the instance); Soulforge instances the same scene, so the preview is the HUD's card, not a lookalike.
- [T1] `info_for` takes `views` (the HUD's per-refresh cache of reads) as an optional argument; a caller without one gets a fresh Lens. It takes viewer, battle and command as arguments and never reaches into HUD state.
- [T1] Soulforge's preview replaces the head (pic, name, Lv, side, HP/DF/AP/MV) with `info_for(unit)` (no viewer, no battle); the hexagon and skill gists stay below.
- [T1] `UnitBuilder._fielded()` sets hp, energy and ap on the unit in hand before `info_for`: a unit outside a battle never ran `_ready`, so the bars were empty; none are exported.
- [T1] The preview card is found by type, not name (a redraw frees the old one a frame late).
- [T1] Byte equality of card text against main is a before/after dump, not a suite test; the suite keeps a lean parity test.

### UI polish - w98-polish-ui (`docs/plans/w98-polish-ui.md`)
- [T1] `ui_check` worldforge and worldforge_piece states lacked `return true` (fell to the final `return false`); added.
- [T1] Persona vocab: Form opt `vocab` gives `Fields.TagList` a vocabulary (picks only from it; an outside word refused by `put()`, a held one red with "Not a known word"); `open_picker` duplicates the vocab (aliasing bug found by the suite).
- [T2][taste] Help: `builders.md` became the shared-kit page (marks, tabs, drafts and undo, keys), same name, so `index.md` is unchanged.

### Kit polish - w98-polish-kit (`docs/plans/w98-polish-kit.md`)
- [T1] Item, SetPiece and Terrain adopt keep a literal ` ??`; `set_item_name` takes the typed name as is; Item's `_came_from` is the bare name, compared bare.
- [T1] Resume ref = `<kind>.ref.json` beside the autosave ({from, came}); `Builder.draft_ref()` / `resume_ref()` hooks (3 small edits in `Builder.gd`); `Builder.blank()` resets the origin, so the ref is restored after it.
- [T1] Add to game and publish save the Icon tab's art when it holds this skill, else a placeholder when no file.
- [T1] `skill.py` `terms()` runs `--import` once on a Parse Error and retries (a missing class cache made `skill.py check` read nothing).

### Recipes - w99-recipes (`docs/plans/w99-recipes.md`)
- [T1] `god build` adds `unit`, `setpiece`, `journey` (recipe.gd's table); no new code path: the builder's own `add_now`. A unit writes `<root>Scenes/<id>.tscn`, an instance of `unit.tscn`, gid and sidecar recipe; `--agent` marks the nick ` ??` (a Unit has no `ai`, and the node name cannot carry it).
- [T1] The icon publish is lifted to `IconBuilder.publish_for(shell, kind, id, mark)`; Skill and Item both call it (Item used to write no icon in a game).
- [T1] `forge_editor_test` Try-it order dependence was the static `Arena.chosen`; the test clears it.
- [T1] Examples `docs/recipes/<kind>-example.json` are saved from real forge builds (`history.recipe_text`); one table test replays all seven.
- [T1] Effect, Item, Unit, Journey `add_to_project` honour `ForgeEditor.root`; Terrain and SetPiece get `res_root` set by recipe.gd.

## Cloud batch (2026-12-24)

### Help pages - help-today (`docs/plans/help-today.md`)
- [T1] *Four pages, not one per system: the Audio settings and the clock warnings share a page because the tab's toggles are about the clock.*
- [T1] *The half-baked table gives 99%, 90%, 75% and under 50% (computed from the tuning defaults: 78, 57, 28, 0), so the curve reads without the formula.*
- [T1] *Numbers in the pages are the tuning defaults today; a tuning change wants the page touched (no generation for these).*
- [T2][taste] Page titles "Cast time", "The reticle", "The clock and sound", "Adjust UI".

### Deslop menus - claude/deslop-menus (`docs/plans/claude-deslop-menus.md`)
- [T1] Skills screen: "Not equipped: drag it onto the Skills bar" is "Not equipped"; the Unlock / Rank tooltips are gone (they restated the button and cost square); no button at all when `can_spend` is false (was a refusal sentence), and the same for Pick and an inverted page's stat buttons.
- [T1] Choice trees: skill names only; a guest tree's note is a chip "-1 Affinity", the free first rank a chip "First rank free" (`SkillDetail._chip`).
- [T1] Settings tooltips cut; each is a line under a new "Settings" section in `controls.md`; Stick deadzone's tip is "Percent". Library: the Sims button's "Needs an upgrade" cut.
- [T1] `CharacterSheet` and `PartyPanel` listed, not changed (w96-stash's Owns column); the HUD party header tooltip left for the HUD's pass (`hud_test.test_party_help`); `SkillDetail.state()`'s stub text kept (a dev marker).
- [T3] none.

### Humble - duet-humble-tuning (`docs/plans/duet-humble-tuning.md`)
- [T1] Target read as 55-65% (w86, queue); AP 6 lands 67 / 58 / 60 at L1 / L5 / L10, L1 two over it and inside the handed card's 65-70; AP 7 not tried.
- [T0] The duel sim joins `Tests/sims/` (not the suite, not the nightly); `set=` overrides fields in memory only.
- [T2][taste] No names made up.

### Never cast - claude/never-cast-balance (`docs/plans/never-cast-balance.md`)
- [T1] Brain Drain: no change. Its casts lose fights even when made castable, sighted or in fog; it needs an AI worth (what forgetting would take) or a stronger rank I effect (design).
- [T1] `cohen_up` on Haluca not kept: the same casts as the cost change with five rule tests moved; `sweep_test.test_actives`'s spelled-out `lasts()` ignores rank-impact knobs (a harness gap).

### Dictionary audit - dictionary-audit (`docs/plans/dictionary-audit.md`)
- [T1] Docs only: Burnout row and Recovery Endurance row in `g-dictionary.md`; `skills.md` "wear harder"; `plan.md` "Arcalís and Cleric spell".
- [T2][taste] C1 rename the Wizard's root "Arcane" to Arcalís (best guess yes, not done: data); C2 "Magic" as the kind beside Martial and Specialist stays; C3 the AI-named skills await their `??` review; C4 White and Green Magic stay (the user's lore words).

### Rank-I prayers - w85-pray-rank-one (`docs/plans/w85-pray-rank-one.md`)
- [T1] One new file, `Behaviours/blessing.gd` (the brief's "Gods/ and Skills/ only" cannot hold: `ContentCheck.check_behaviours` refuses a foreign behaviour); `Battle.pray()` untouched.
- [T1] *A blessing adds to the god's prayer at every rank, not only when the prayer has nothing to act on* (alt: gate on `Battle.pray_worth() == 0`).
- [T1] Reach is rank range (as `aura.gd`), strength rank impact (alt: impact for both, as `Battle.pray()`).
- [T1] Garbulon included: its prayer did nothing at any rank; Unnerved goes on foes with no save (alt: drop its blessing, one sub-resource). *His lore is still open (sheet-2026-12-23 G1); the user should confirm it fits.*
- [T1] `on_foes` is a setting, not read off `Effect.helps()` (`fret` is not in `Effect.HARMFUL`). Urlo, Luun and Ramut get none (their prayers act at rank I). A worshipper's skill page shows only its god's blessing.
- [T2][taste] Status names Cherished ??, Kindled ??, Grounded ??, Buoyed ?? (AI-named, awaiting review); domains: Eros regen, Sol damage, Vetruvis Defense, Drael move AP.

### Test isolation - w103-forge-load (`docs/plans/w103-forge-load.md`)
- [T1] Per-pid scratch folders in each test and `ForgeEditor.try_path()` from `Drafts.root`, over a global user-dir switch (Godot has no runtime override).

### HUD deslop - w103-deslop-hud (`docs/plans/w103-deslop-hud.md`)
- [T1] Ten tooltip cuts or moves to Help under the ?904 rule: the party header is a numbers readout, how-tos go to `play.md` and `skills.md`, dock tips one word; kept the greyed-Invite why line, key tips, turn chip, `_why_locked`.

### Brain Drain worth - w103-brain-drain (`docs/plans/w103-brain-drain.md`)
- [T1] A generic seam (`Battle.status_worth`, `forget_worth`), not a Brain Drain branch.
- [T1] "What forgetting takes" = allies made out only through the foe's recon, plus its side's sightings when it is the last member forgetting (F132); explored, recalls and noticed tiles left out.
- [T1] Where it reckons it replaces harm-turns (forgetting does not blunt a turn).
- [T1] Honest worth at rank I stays 0 casts; *a stronger rank-I effect stays a design call for the user.*
