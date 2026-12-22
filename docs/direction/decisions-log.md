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
