# Building blocks: what to build a mechanic from

Repo home: `docs/direction/building-blocks.md`. Read this before writing any code for a new skill, status, tile or mechanic. Find the block that already says it, and use the *highest row that works* in each table. Counts are from `main` at `ff407f2` (2026-12-17). Refresh the counts with the commands at the end.

## 1. Where does this piece go? (the order to try)

| # | Piece | Lives in | Tool | Use when |
|---|---|---|---|---|
| 1 | Existing `Skill.gd` fields and tiers | `Skills/<id>.tres` | `skill.py new … --set` | Damage tiers, range, effects, push, hits/dice per rank already say it |
| 2 | Existing **Effect stat** + tags | inline effect or `Effects/*.tres` | `skill.py new --effect "stat=… amount=… tags=… per_rank=true"` | A number some rule already reads (`mitigate [fire]` is fire resistance; below 0 is a weakness) |
| 3 | Existing **tag** a rule reads | the skill or effect's `tags` | `skill.py tag <id> +t` / `mechanic.py carry` | The interaction already exists for that tag (`cc`, `strike`, `curse`, `love`, posture, `friendly_fire`…) |
| 4 | Existing **parameterised behaviour** | `behaviours = [...]` with exported settings | `--behaviour <name>` | See section 3 |
| 5 | **Status** (reusable timed effect) | `Effects/<id>.tres` | `mechanic.py effect` | Another skill could plausibly apply it too |
| 6 | New **tag** / **property** / **Effect stat** | `Tags.gd`, Glossary, `Effect.gd` | `mechanic.py tag/property/stat` | A word or number no rule has yet (Tier 1: just log it) |
| 7 | New **behaviour** (verb) | `Behaviours/<name>.gd`, `apply()` + `describe()` + `terms()` | `skill.py new --behaviour` | It *does* something new. Give it `@export` settings so a second skill can reuse it |
| 8 | New **hook** on `Behaviour` | `Scripts/Behaviour.gd`, called by Battle from a Unit signal | by hand | A new kind of *moment* passives react to. Unit emits, Battle dispatches |
| 9 | New `Skill.gd` field | `Scripts/Skill.gd` | `skill.py ceiling "<field: why>"` | Only to remove duplication or enable a shared system. **Tier 3: ask** |

Never: a `Battle._cast` branch naming a skill, a `stat(&"x")` read for a one-skill stat in Unit/Battle/HUD/AI, or a behaviour looked up by file name from core code. Those are the patterns the 12-17 review is removing.

## 2. Core systems (always go through these)

- **Rolls:** `Check` + `Battle.resolve(check)` (`Scripts/Check.gd`, Battle.gd:1013). Every d20, whether attack, save, contest or skill check, goes through it. Difficulty is a word from `Scripts/Difficulty.gd`: `approachable`, `easy`, `standard`, `difficult`, `unfair`. A "blurred" outcome (partial share near the line) comes from the `blurry` tag.
- **Requirements** (contingent skills): `Scripts/Requirement.gd`. Tests: `hp_below`, `hp_above`, `energy_above`, `energy_below`, `target_hp_below`, `target_hp_above`, `ally_within`, `concealed`, `ambush`. Set them with `--requires "test=… share=…"`. Lambda modifiers tighten or loosen them.
- **Pricing and cost:** `Scripts/SkillTerms.gd` + `Scripts/Pricing.gd`. Give a `--cost` profile in words ("high ap, low cost", "high mana only", "flat rank"), never a hand price without a logged reason.
- **Scaling channels:** rank → impact, rank → range, stat → impact, stat → range (`Modifiers`: `rank_impact`, `rank_range`, `stat_impact`, `stat_range`). A skill that scales through none of these fits no modifier and fails pillar 3. The balance knob is `Skill.scaling` (an impact or range coefficient), set by `skill.py knob`.
- **Modifiers and emblems:** any tag with a `--kind` (damage, check, condition, ground, target) becomes a modifier on eligible skills with no code (`Modifiers.why_not()`).
- **Posture:** `offensive`, `defensive`, `supportive`, derived per use. It drives Affinity and posture-reading skills.
- **Exhaustion:** `Scripts/Exhaustion.gd`. Repeated use wears; the `Wear` payload is editable.
- **Perception:** `Scripts/Perception.gd`. What a unit knows about another: `unit()` reads, `vague()`, `kind_noun()` for dim units, `blur_of()` for blurred odds, `skew_read()`. The HUD shows only what the controlled unit perceives.
- **Tile stacks:** `Scripts/TileStack.gd`, `Terrain.gd`. Layers can mask, react to damage tags (flammable, windswept), mend and lapse. A new ground effect is a layer, not a parallel dictionary.
- **Stat and bar colours:** `Scripts/Hue.gd` (the user, 2026-12-23: "use composable system for adaptive stat / resource bar coloring"). Three steps: a stat's hue (`stat_color()`: Settings > Visual, else `Tuning/hue.tres`), its strength by score (`level()`), then each state on it (`paint()` with `states_of()` / `skill_states()`: boosted, cursed). A state is a `HueLayer` entry in the tuning, so a new one needs no drawing code. `StatHexagon`, `SkillSlot` (the stat fill, `Hue.impact()`) and the card's HP bar draw through it; give any new stat-coloured or adaptive bar the same path, not a colour of its own.
- **Pacing:** `Scripts/Pace.gd`. Coroutine slicing with a `whole()` twin for tests.
- **Determinism:** one `Battle.rng`. Never use `randi()` or `pick_random()` in rules. The soak digest guards it.

## 3. Reusable behaviours (configure, don't copy)

Each has `@export` settings. Use it with `--behaviour <name>` and set its fields per skill.

| Behaviour | Settings | Skills now | Does |
|---|---|---|---|
| `boost` | 2 | 6 | Raise a stat or value on the target for a time |
| `efficiency` | 1 | 7 | Cheapen a tagged family of skills |
| `heal` | 1 | 7 | Restore HP (or a pool) by tier and mods |
| `command` | 13 | 9 | Issue orders: reach, readiness, cost |
| `illusion` | 5 | 8 | Create an illusory unit or tile |
| `star_place` | 6 | 6 | Place astral tiles in a shape, sealing Power |
| `summon_per_rank` | 5 | 3 | Spawn N bodies a rank, with caps and AP on arrival |
| `cone` | 2 | 3 | Cone footprint |
| `zone` | 1 | 3 | Lay a zone on tiles |
| `aura` | 1 | 2 | Effect on units within reach of the holder |
| `displace` | 5 | 2 | Push, pull or send a unit |

Moments to hook (from `Scripts/Behaviour.gd`, 79 hooks; the common ones): `apply`, `apply_at`, `footprint`, `hurt`, `healing`, `striking`, `forecasting`, `evading`, `rolls`, `edge`, `guard`, `bonus`, `react`, `answered`, `slain`, `neutralized`, `disabling`, `docking`, `wearing`, `affinity`, `command_mod`, `summon_ap`, `step_cost`, `terms`, `describe`/`describe_as`, `foresee`. Use an existing hook before adding one.

**Unit signals with editable payloads** (listen, don't reach in): `taking_hit(u, blow)`, `being_healed(u, heal)`, `docking(u, d)`, `disabling(u, d)`, `slaying(u, d)`, `falling(u, hold)`, `paid(u, s, wear)`, `downed`, `recovered`, `lost_skills`.

**Reactions:** `Battle.react(trigger, subject, by, cast)` / `react_with`, and `grant_interrupt(u, …)` for out-of-turn actions. Triggers in use: `hit`, `attacked`, `beside`, `struck`, `fallen`, `crit`. A new "when X happens, do Y out of turn" is a reaction, not a loop in Battle.

## 4. Tuning resources (where numbers live)

Pattern: `Scripts/<Name>Tuning.gd` (`class_name`, commented `@export`s) plus `Tuning/<name>.tres`. There are 44 today: ai, anim, anticipation, anxiety, ap, area, arena, army, astral, bedlam, camera, camera_feel, check, death_fx, drone, forecast, hud, hue, illusion, judgement, knowledge, librarium, locale, look, memory, meta_advice, move, neutral, pack, partner, prediction, rest, scout, setpieces, social, spawn, stack, stats, strategy, suggestion, swarm, temper, void.
- Add a knob to the tuning file of the system it belongs to. Make a new tuning file only for a new system.
- Each `@export` gets a comment covering what it does, its unit, which function reads it, and the user's words if they gave the idea.
- Tests restore tuning between runs (`_untune()`), so a test may set knobs freely.

## 5. Planned components (12-17 review, stage B; pending D1)

These don't exist yet. When your mechanic fits one, build it to that shape, mark it `# stage-B: <component>`, and log it on the refactor list. The fold will then be mechanical.

| Component (working name ??) | Shape | Today's copies |
|---|---|---|
| `save_status ??` | target saves `stat` vs rung; on fail `put(status, turns)` | stun, numbing, hitch, snatch, brain_drain |
| `roll_tweak ??` | edge, guard, bonus or rolls kept when tags match | backstab, spike, gank, bludgeon, sutemi, poach |
| `on_hit ??` | on a landed `tag` hit, afflict or alter | venomous_sting, heavy_strike |
| `reaction_strike ??` | on trigger X, grant an interrupt strike | opportunist, chaser, final_act, pack_hunt; Strike Team's `assault_call` |
| `evade_tweak ??` | edit Evasion fields per rank | blade_dance, evasive_technique, limbo |
| shape × payload (2) | footprint + terrain or zone layer | flamewall, fog_bank, well_up, guard, zone, cone, fireball |
| `spawn ??` | count, cap, overflow, body source | request, theseus, pet, illusion, projection, hazard |
| `transfer ??` | move N from pool A to pool B | energize, energy_transfer, jam, slam_jam |
| skill tweak (resource) | match tags → add tags, rank, tint | Ring of Blue Blazes, future "your X skills become Y" items |
| `give_item ??` (Supply) | put an item on a unit for a lifetime, stow and return | Shackles (`binds`), Pourpointing, Riveting, Fluting |

### Summon tether (the user, 2026-12-22; build from Portitis)
> "any effect that may summon many strong units is tempered by a tumultuous entrancr / thin connection to this world: a druid summoning an enhanced pack of squirrels should be able to go toe to toe with an equivalent level necromancer summoning legions of the dead. composability is key!"

One shared component, not a per-summon rule. Every summon carries a thin tether whose weight grows with how much it brings in (count × strength). The tether is a permanent Dazed-style trait: less AP and lower str and dex, so a summon often has to choose between moving and a meaningful attack. An experienced summoner (rank) or a quality item loosens or removes it. Today's pieces to fold in: Portitis on `planar ??` summons (F268: AP and dex AP weakened by a Con check), `summon_per_rank` (5 settings, 3 skills), and the user's 12-21 undead rule (zombies carry permanent Dazed; dark druid and ranger undead companions don't). Companions (one bonded unit) carry no tether. All weights are tuning settings, set so equal-level swarm and legion summoners come out even in the sims.

## 6. Tools (every one has `check`)

`Util/skill.py` (new, tag, cost, knob, terms, trait, modifiers, drift, check), `mechanic.py` (tag, color, property, effect, stat, carry, check), `item.py`, `unit.py`, `role.py`, `tile.py`, `parts.py`, `anim.py`, `sprites.py`, `icon.py`, `recolor.py`, `help.py`. Processes: `.claude/skills/new-*`. Sims: `Tests/sims/` (`skill_scaling`, `meta_sim`, `busy_fight`, `flow_watch`, `render_fight`, `ai_sim` + `sweep.sh`). Nightly: `Util/nightly.sh`. UI: `Util/ui_check.sh` (screenshots, a layout dump and layout facts at the eight sizes; skill `ui-check`; a look, not a data check, so no `check` subcommand).

**Builders** (for people, and for checking a design by eye): `./gskill`, `./gunit`, `./gscenario`, `./gui` (or `Util/god build <kind>`)
open a screen that builds a skill, unit, arena or the UI's look from these same parts, with a live preview and Try it (an arena
fight). Their kit (`Scripts/Builders/`: `Form`, `Fields`, `Catalogue`) edits any resource's exports; a new export shows up in them
with no builder change. What building them showed about each system: `composability-review.md`.

## Keep this file fresh

```
# behaviours with settings, and how many skills use each
for f in Behaviours/*.gd; do n=$(grep -c "@export" $f); [ $n -gt 0 ] && echo "$(basename $f .gd) $n $(grep -l "$(basename $f .gd)" Skills/*.tres | wc -l)"; done
grep -n "^func [a-z]" Scripts/Behaviour.gd | wc -l     # hook count
ls Tuning/*.tres | wc -l                               # tuning files
grep -n "^signal" Scripts/Unit.gd                      # payload signals
```

The docs keeper refreshes sections 3 to 5 after any merge that adds a behaviour with settings, a hook, a tuning file or a stage B component.
