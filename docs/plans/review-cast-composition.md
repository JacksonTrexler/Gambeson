# Review: how skills, effects and casts compose (2026-12-17)

Asked by the user on 2026-12-17 (`docs/agents/answers-2026-12-16.md`, last section): is skill use and spellcasting composition-based, or have skills and effects become too concrete to optimize? Review only, with no code changed. Counts come from the tree at `b620ceae`. Cast timings come from the w68 `render_fight` runs with temporary `#PERF` accumulators (the `rf-p*.log` runs behind `docs/plans/w68-sixty.md`). Component names marked ` ??` are working names, to be reviewed.

## Verdict

**The design is half composed.** Behaviours, tags, `Check`, `Modifiers` and the signals with mutable payloads are a good spine. Most *new* content already goes through them. Two problems sit on top of that spine.

1. **The cast itself is concrete.** `Battle._cast()` (Battle.gd:1364-1716, 352 lines) is one hand-ordered procedure. It reads 49 different `Skill` fields and checks 6 one-skill Effect stats by name. It has 16 exit paths and 13 `used.emit` sites, and its comments name 16 different skills. Several mechanics live in Skill fields or Effect stats instead of in behaviours: Irradiate, Jugular, Smite, Level Down, Death, Judgement, Meditate, Pray, Coordinate, Drown, Brainfog, Breathless and Rake.
2. **The Effect stat list has become the new flag bag.** `Effect.stat` has 167 values. 121 of them are used by at most one resource. 72 of those 121 are read by name in Battle, Unit, AI, HUD or Perception. This is the "hoagie token" pattern from `docs/plan-composability.md` in another form.

**For performance, the blocker is structural rather than slow code.** A cast resolves and presents in the same synchronous call stack on live scene-tree nodes. Reads, rolls, signal listeners, HUD floaters and animations interleave. The HUD's own bookkeeping assumes the whole cast happens in one frame (`call_deferred` clean-up in `HUD._on_taking_hit`). So a cast can't be sliced or moved off the main thread today, however fast each piece is. Splitting resolution into **plan** (pure, on data) and **apply** (cheap, ordered) fixes this and the composability problem together.

## Findings, ranked by how much they block

### 1. `Battle._cast()` is a 352-line sequence of skill-specific branches (blocks composability and slicing)

- **Size and shape:** 49 distinct `skill.*` reads, 16 `return true` exits and 13 `used.emit` sites, all in one function. Each exit is a full outcome path: a whole behaviour, Smite mending, a drag contest, engulf, a skill check, Level Down, Death, the Strike chain, an attack roll, and a reaction swap after a hit.
- **One-off branches in the shared path:**
  - `skill.levels_down` → `_level_down` and `skill.kills` → `_death`: each is its own landing path.
  - `skill.binds` → `_bind` (Judgement), `skill.respecs` plus `stat(&"self_known")` (Meditate), `skill.prays` → `pray` (Pray) and `skill.links` → `_link` (Coordinate).
  - `skill.engulfs` (Coalescing), `skill.disables` → `fogged` (Brainfog) and `skill.mist_only` (Vaporize).
  - `skill.recast_on_crit` and `sure_crit` (Jugular), and `skill.god_tag`, `carry` and `smiting.mends` (Smite, Eros).
  - Inline Effect-stat rules: `stat(&"irradiate")` (Battle.gd:1689), `stat(&"breathless")` with the `curse` tag (`_choke`), and `stat(&"betrayal")` (Rake).
- **Strike family:** `_chain()` (Battle.gd:7423-7522) reads 9 Effect stats by name: `brutal`, `decisive`, `elemental`, `featured`, `recording`, `restrike`, `single`, `steady` and `damage`. Each of the Strike upgrades is a named stat that only `_chain` reads.
- **Skill.gd:** 118 `@export` fields, of which 59 are set by at most two of the 360 skills. Many are verbs, not data: `rifts`, `engulfs`, `grapples`, `drowns`, `links`, `prays`, `levels_down`, `kills`, `binds`, `respecs`, `investigated`, `disables` and `channel`. Each one has a matching `Battle` function.

### 2. Effect stats used as one-skill flags (blocks composability)

- 167 stats in `Effect.stat`. 121 are used by at most one `.tres` or `.tscn`, and 12 by none. **72** of those 121 are read by name (`stat(&"x")`) in the five shared scripts.
- Examples where core code carries a single skill's rule:
  - `Unit.hit()` (Unit.gd:2837) holds three named rules in the core damage function: Flamecharmed (`charmed > 4`, an ally's fire heals), Shields Up (`guard`) and Conspire (`ally_mitigate`).
  - `Unit.refit()` (Unit.gd:3338) subtracts `asphyxia` and `humble` by name.
  - `fusillade`, `restrike` and `irradiate` are each read on one line of `Battle.gd`.
- A shared-tag design would express most of these as a tagged generic stat (`mitigate [ally]`, `heal_from [fire, ally]`, `max_hp` as `scale`) or as a behaviour hook. The unit would then not need to know the skill exists.

### 3. Resolution and presentation share one synchronous stack (blocks slicing, threading and the turn clock)

- **Signal chain inside a cast:** `cast` → `Unit.hit` → `taking_hit` (Battle `_on_taking_hit` → `_note_attack`; `anxiety.on_hit`; HUD `_on_taking_hit`; Stats) → `damage` → `hp_changed` (the HUD floater `overlay.float_text`, which creates a Label and a Tween; Ranks; `_on_stack_hp`, which **draws from `rng`**, Battle.gd:6167) → `_landed` → `falling` → `died` (loot, XP, revive, summons through `$Units.add_child`). Then `used` reaches the HUD's `_on_touch_use` and `_on_used`, which writes the log line and the floaters. The HUD connects to 56 distinct Battle signals.
- **View calls inside resolution:** `Unit.hit` calls `animate(&"hit")`, and `_done_casting` calls `caster.animate(...)`. The HUD tracks `_taken` and `_healed` per frame and erases them with `call_deferred` (HUD.gd:3243-3290). A cast spread over frames would split its blows across frames and garble the log line and the rounding faces.
- **Shared mutable state mid-cast:** Battle keeps nesting stacks and counters (`_casting`, `_resolving`, `_aims`, `_picked`, `_chosen`, `_recasts`, `_reacting`, `_cause`). Reactions re-enter `cast()`: Opportunist grants an interrupt, Jugular recasts, and Snapping Turtle calls `react_with` from inside `react`. The read cache is a static on `Unit` (`Unit.reading`, `_epoch`), so it is global for the whole process.
- **Planning mutates live state:** `Battle.standing()` moves a unit to read a forecast and then moves it back. `walk(expected)` saves and restores `rng.state`.
- **Randomness:** one seeded `Battle.rng`. Draws happen in call order: d20s in `resolve()` (Battle.gd:1017), dice in `roll()`, behaviours (`star_place`, `summon_per_rank`, `danger_zone`) and a signal listener (`_on_stack_hp`). The order is deterministic, so the soak digest holds. But it is **order-coupled**: any reordering of listeners or slices shifts every later roll. `Unit._pick_alias` uses the unseeded global `pick_random()`.
- **The turn clock:** `HUD._tick_clock` subtracts `delta`, so a 96 ms cast frame costs the player 96 ms of their clock.
- **Nodes:** `Unit` and `Battle` are `Node2D`. Summons and illusions are `add_child`'d mid-cast (Battle.gd:5703). Per w68, the engine refuses `add_child` off the main thread, so a cast on live objects can't leave the main thread.

### 4. Cost profile of one cast (w68 `render_fight`, 60 s, 40+ units)

- `s.cast`: 25 casts, 417 ms, **16.7 ms mean, 95.8 ms max** (an earlier run: 68 casts, 29 ms mean, 71 ms max).
- **Reads inside the cast are 58% of it:** `b.read@cast` took 452 calls and 240.7 ms (0.53 ms each), about 18 reads per cast. They run outside a read stretch because effects change mid-cast, so the per-stretch cache can't hold.
- **The HUD's `used` line is 27%:** `emit.used` took 112.5 ms over 37 calls, 3.0 ms mean and 6.6 max.
- **Named hot spots (rc.cast.*), each 1.3-1.8 ms a call:**
  - `ambushes()` is computed **twice per attack**, in `hit_tags` and again in `roll_attack`, at 1.7 ms each.
  - `_note_attack` (from `_on_taking_hit`) costs 1.8 ms, `_hurt_by` 1.8 ms, and `_view` 0.85 ms × 54.
  - When a cast is caught, `suspect`, `_seen_as` and `spread` each cost 1.3 ms.
- The heaviest frames are an AI act (`hud.act` 70 ms) that contains a cast (37-39 ms), of which reads at the cast are 24-26 ms.

### 5. Forecasts restate the cast's maths (blocks safe optimization)

- `Battle.damage_range()` (Battle.gd:3539) re-derives the damage formula from `_cast` (Battle.gd:~1660). It already differs: it omits `zeal` (Impassioned), `betrayal` (Rake), `discipline_damage` and the behaviours' `bonus()` (Spike).
- `Battle.foresee()` and the 12 `Behaviour.foresee()` implementations are a second, hand-kept predictor of the cast. The AI (`AI.score`) and the HUD forecast read them.
- Every optimization of `_cast` must be mirrored by hand, and drift shows up as a wrong forecast or a misweighed AI, not a failing test. A cast plan (Stage A) gives forecasts and resolution one shared calculation.

### 6. Behaviours: many are fine, but about a third are duplicated families (moderate)

- 90 `Behaviours/*.gd` files (the brief's 180 counts the `.uid` files) serve 115 of the 360 skills. 19 are already parameterised with `@export` and reused, for example `boost` (3 skills), `efficiency` (5), `summon_per_rank` (3), `aura`, `heal`, `cone` and `displace`. 71 serve one skill. 14 preload a fixed status and 9 hard-code a tag constant.
- Families that do the same thing with different numbers (≈30 files that could fold into ≈9 components):

  | Family | Files | Shared shape | Folds to |
  |---|---|---|---|
  | Save or status | stun, numbing, hitch, snatch, brain_drain | target saves `stat` vs `Difficulty`; on failure `put(status, turns)` | 1 `save_status ??` (stat, rung, status, turns: rank or blurred) |
  | Evade tweaks | blade_dance, evasive_technique, limbo | edit `Evasion` fields | 1 `evade_tweak ??` (efficiency, reach, ease, stay, slack per rank) |
  | Roll and hit tweaks | backstab, spike, gank, bludgeon, sutemi, poach (edge, guard, bonus, rolls kept) | numbers added to the attack check when tags match | 1 `roll_tweak ??` (needs tags, edge, guard, bonus, keep) |
  | On-hit riders | venomous_sting, heavy_strike (`striking` on `Volley`) | on a landed `tag` hit, afflict or alter | 1 `on_hit ??` (needs tag, status, turns) |
  | Interrupt strikes | opportunist, chaser, final_act (pack_hunt partly) | on trigger X, `grant_interrupt` a strike | 1 `reaction_strike ??` (trigger, filter) |
  | Lay a layer in a shape | flamewall, fog_bank, well_up, guard, zone (cone, fireball, danger_zone as shapes) | `apply_at` with a footprint plus a terrain or zone payload | shape × payload: 2 components |
  | Spawners | request, theseus, pet, illusion, projection, hazard beside summon_per_rank | `count`, `cap`, `overflow`, `bodies`, `make` repeated | 1 `spawn ??` with a body source |
  | Pool transfers | energize, energy_transfer, jam, slam_jam (brain_drain partly) | move N from one pool to another | 1 `transfer ??` (from, to, amount) |
  | Command and affinity | telepathy and word_to_the_wise; illusionist beside efficiency | `command_mod` and `affinity` | fold into existing `efficiency`, plus 1 |

- The remaining ≈60 are one of a kind (Command, Warcry, Grievance, Paranoia, Theseus's paths, Star Place) and are fine as behaviours, which is what the house rule intends.
- **The hook surface is wide:** the `Behaviour` base declares 79 hooks. 39 are implemented by exactly one behaviour, and 4 by none (`missed`, `refunds`, and the helpers `mods_on` and `holder_rank`). Each moment is a separate hook with its own dispatch loop in core (12 `hooks()` loops in Battle). This is composable, but each new moment still means a core edit.

### 7. Skill-specific code outside Battle (moderate)

- **Skill ids by name in shared code are rare, which is good:** one preload, `res://Skills/ramuts_ire.tres` (Battle.gd:232). Most `&"id"` hits that look like skill ids are tags or stats that happen to share the word (`move`, `brood`, `wary`, `ambush`).
- **Behaviours looked up by file name:**
  - `AI.gd` preloads `Behaviours/observe.gd` and calls `behaviour(&"observe")`, `(&"waltz")` and `(&"well_up")` (AI.gd:37, 2246, 2461, 2481).
  - `Overlay.gd:205-208` asks for `observe` and `cone`.
  - `Battle.gd` asks for `zone` (3704) and `guard` (6545), and `Unit.gd:893` for `beastshape`.
- **AI decision branches shaped around one skill:** `_sing` and `_out_of_song` (Sing), `_undine` (Well Up), `_scry` (Clairvoyance), `_channel` (Metea), `_search` (Observe), `_transmit`, `_radiate` and `_jump`/`_leap`. Some already key on a capability (`Behaviour.marks()` for `_rally`, `fits_at` for `_jump`); the rest name the skill.

**The worst ten (concrete code in shared systems):**
1. `Battle._cast` landing paths for `levels_down` and `kills`.
2. The `_cast` branches for `binds`, `respecs`, `prays` and `links`.
3. The `_chain` Strike-family stats (9).
4. The `Unit.hit` Flamecharmed, Shields Up and Conspire rules.
5. `irradiate`, `breathless` and `betrayal` inline in `_cast`.
6. The Jugular and Smite branches (`recast_on_crit`, `sure_crit`, `god_tag`, `carry`, `mends`).
7. `asphyxia` and `humble` in `refit()`.
8. The AI behaviour-by-name lookups and the `OBSERVE` preload.
9. The `zone`, `guard` and `beastshape` lookups in Battle and Unit.
10. The `ramuts_ire.tres` preload.

### 8. The Ring of Blue Blazes as data today: one part of three

The spec in `docs/plans/perception-ui.md`: fire skills gain `water`, add the ring's rank, and draw blue.
- **+ rank:** this fits today: `Item.effects = [Effect{stat = rank, tags = [fire], amount = 1, per_rank}]` (`Unit.rank()` → `skill_stat(&"rank", s)` filters by the skill's query tags).
- **Gain `water`:** this almost fits. An emblem adds a tag word to the skills in its scope (`Modifiers.add`, Modifiers.gd:186), but its scope is only a slot rule (insignia, crest, badge or sigil), not a tag filter, so there is no "only fire skills". Also, 42 tag reads use the raw `skill.tags`: Unit 22, Battle 12, Perception 4 and SkillTerms 4 and not `Unit.skill_tags()`, so an added tag would be missed there (Pricing and terms, Perception's reads, and Unit's affinity, exclusives and rest checks).
- **Blue draw:** this has no system yet (the dye pass in `docs/sprite-components.md`).
- The fix is one generic "skill tweak" resource (`match tags → add tags, rank, tint`) read by `skill_tags()`, plus routing the raw reads through it. That would be one new field or resource, which needs the user's confirmation.

## What is already good (keep it)

- **`Check` and `Battle.resolve()`:** one d20 resolver for attacks, saves, contests and checks (Battle.gd:1012). This is the right place for a plan step to record its rolls.
- **Signals with mutable payloads:**
  - Unit: `taking_hit`, `being_healed`, `docking`, `disabling`, `slaying`, `falling`.
  - Behaviour: the `Evasion`, `Volley`, `Forecast`, `Reaction` and `Exhaustion.Wear` objects.
  - These keep Unit, Battle and the HUD decoupled, exactly as CLAUDE.md asks. In a plan model they become *plan transforms*.
- **The `Behaviour.Cast` bag** (target, tags, mods, strength, siphoned, hit) lets behaviours chain without knowing each other. It is already halfway to a plan object.
- **`describe_as()` beside `apply()`** in 80 of 90 behaviours: the tooltip can't drift from the code.
- **`Modifiers` channels** (`rank_impact`, `stat_impact`, `rank_range`, `stat_range`), Effect tag filters with `Tags.PARENT`, and the `requirement()` contingency: these scale and match by tag generically.
- **Parameterised behaviours** (`boost`, `efficiency`, `summon_per_rank`, `cone`, `aura`) show the target shape: one script, many skills, numbers in data.
- **Reactions** go through one `react(trigger, …)` and `react_with`, ordered and capped. Posture tags (`offensive`, `defensive`, `supportive`) drive Affinity and Snapping Turtle without any skill names.
- **Determinism:** a single seeded rng, with the soak digest (`3094063823`) and busy_fight's (`3687007581`) as guards.
- **`Pace`:** coroutine slicing with `whole()` twins for tests. Stage C reuses it.

## Staged rework (each stage ships alone; soak and busy_fight digests unchanged)

### Stage A: a cast resolves to a plan, then applies

- **What:** split `_cast` into `plan(caster, skill, target) -> CastPlan ??` and `apply(plan)`.
  - The plan is data: an ordered list of steps such as `roll`, `hit(n, tags)`, `afflict(e, turns, rank)`, `move`, `spawn`, `emit(signal, args)` and `react(trigger)`. Each roll is drawn from `rng` in the same order as today.
  - The listeners with mutable payloads (`taking_hit` and the rest) run at apply time on the step that triggers them, unchanged.
  - Reactions that branch (a swapped target, a free strike) are a step that ends the plan and starts a new one, so the nesting stacks become a queue.
- **How:** first move the code without changing any outcome, path by path. Start with the plain attack and damage path (most casts), then effects, then the Strike chain. The other branches stay as `legacy(fn)` steps that call today's function. `damage_range()` and `foresee()` then read the planner: `plan(..., dry = true)` with expected dice.
- **Also:**
  - Compute `ambushes` once per cast, and do the reads in one read stretch during planning (no effect changes until apply). This targets the 58% spent on reads in casts and the duplicate 3.4 ms ambush cost.
  - Batch `used` and the HUD line on a `cast_applied(plan)` signal emitted once, so the HUD reads the plan and not `_taken` / `call_deferred`.
- **Cost:** Battle.gd (≈600 lines touched), Behaviour.gd (Cast gains a `plan`), HUD.gd (the log line reads the plan), and AI's score path. About 6 files. **Risk: medium-high**: rng order and listener order must match exactly. Gate every step on the soak digest, busy_fight and the paced-vs-whole test.
- **Unlocks:**
  - Forecasts and the AI share the cast's maths, so the `damage_range` drift disappears.
  - Planning is pure reads, so it can be sliced with `Pace` (Stage C).
  - Expected cast cost falls by roughly the reads' share. This is a guess: about 17 → 8 ms mean.

### Stage B: fold bespoke code into components and tags

- **What:**
  1. Lift the one-off `_cast` branches into behaviours that emit plan steps: `levels_down`, `kills`, `binds`, `respecs`, `prays`, `links`, `engulfs`, `disables`, the Jugular recast and the Smite god rider. The matching `Skill.gd` flags go (up to 13 fields).
  2. Turn the Strike-family stats in `_chain` into one Strike rider component on `Volley`.
  3. Replace the named stats in `Unit.hit` and `refit` with tagged generic stats (`mitigate [ally]`, a `heal_from` rule, `max_hp` scale).
  4. Fold the ≈30 duplicated behaviours into ≈9 parameterised components (finding 6).
  5. Add the "skill tweak" resource (match tags → add tags, rank, tint) and route the raw `skill.tags` reads through `Unit.skill_tags()`. The Ring of Blue Blazes becomes data.
- **Cost:** about 40 Behaviours, about 60 `Skills/*.tres` re-pointed through `skill.py` (data only), Skill.gd and Effect.gd shrink, and `skill.py check` and `mechanic.py check` are updated. Each fold is its own commit with its rule's test. **Risk: low-medium per fold**: they are mechanical and test-covered, and the digests catch drift.
- **Unlocks:**
  - "Your X skills become Y" items, and new statuses and riders, as data.
  - The `Effect.stat` enum shrinks toward about 60 generic stats.
  - The `_cast` procedure is short enough to reason about.
  - The 4 hooks nobody implements can go.

### Stage C: the turn clock and rendering never wait on resolution

- **What:**
  1. The plan step runs in a `Pace` coroutine: `cast_paced()`, with `cast()` as its `whole()` twin for tests and the AI's synchronous calls. The apply step stays atomic within one frame, since it is cheap once reads are out.
  2. Presentation reads the applied plan from a queue. Floaters, animations and log lines play from `cast_applied`, so the HUD no longer relies on `_taken` / `call_deferred` lasting one frame.
  3. While a cast is planning, the HUD shows a "resolving" beat, and `_tick_clock` pauses (or clamps `delta` to one frame) so a heavy cast never eats the player's seconds.
  4. Optional, later: run planning off the main thread on a value snapshot (cells, units' stats and effects, rng state). That only becomes possible once planning touches no Nodes, which Stage A ensures for the plain paths. Keep `legacy` steps on the main thread.
- **Cost:** Battle.gd, HUD.gd, Pace.gd, Overlay.gd and the tests' paced-vs-whole check: about 5 files. **Risk: medium**: input during a paced cast, and interrupts opening mid-plan (`_open_interrupt`), need guards. Determinism holds because rolls stay in plan order.
- **Unlocks:** no frame over 33 ms from a cast (today 30-96 ms), the turn clock stays honest, and a path to threads exists for the 1% lows the w68 plan still misses.

### Order and checkpoints

Do A's plain attack path first and measure `render_fight` (1% low, max frame) and both digests. Then do B's folds in parallel batches, which builders can share because they are data-heavy. Then C. Each stage closes with `Tests/run.gd` (all), `soak`, `reverse`, `skill.py check` and `mechanic.py check`.

## Questions for the user

1. **A "skill tweak" resource or field** (match tags → add tags, rank, tint) for the Ring of Blue Blazes and its kind: a new shared field under the CLAUDE.md rule. Approve?
2. **Removing up to about 13 one-skill `Skill.gd` fields and about 60 one-skill Effect stats** in Stage B, as behaviours and tagged generic stats take them over. These are behaviour-neutral, and the soak digest is the guard.
3. **The turn clock during resolution:** pause it while a cast resolves (host default), or keep it charging only for the frame?
