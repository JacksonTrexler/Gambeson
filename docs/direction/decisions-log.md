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
