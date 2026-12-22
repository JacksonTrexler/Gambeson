# w84-skill-tweak: the skill tweak resource, Unit.skill_tags() routing, Ring of Blue Blazes as data

Card: review-cast-composition Stage B point 5 + finding 8; F282 (12-21 sheet D1: "yes to the one 'skill tweak' field").

## Baseline (ed59232a)
- combat digest 1964445086; busy_fight DIGEST 2925090756 (prompt's 2238026440 is older).
- busy unit turn: 15v15 mean 33.1 p95 90.8; 20v20 mean 37.7 p95 88.0 ms (M3).

## Design
- `Scripts/SkillTweak.gd` (class_name SkillTweak): `adds` (tags), `tint` (Color, alpha 0 = none).
- The one field: `Effect.tweak: SkillTweak`. A tweak rides an Effect: the Effect's `tags` (and `skills`, `min_rank`) are the match,
  its own stat is whatever else it does (stat=rank, per_rank: "+ this item's rank" via the existing Unit.rank() path).
- `Unit.skill_tags(s)`: own tags + emblem tags + every matching tweak's adds (one pass: a tweak matches base+emblem tags, never
  another tweak's adds - no chains, no order dependence). `Unit.skill_tint(s)` / `tint_for(tags)`: first matching tweak tint.
- Cache: per unit, the tweak list keyed on [Slot.version, items, timed, footing, bio, hotbar]; static gate `SkillTweak.seen`
  (no tweak resource loaded: skill_tags is as before).

## Calls
- [T2] **Where the one field went: `Effect.tweak`**, not Item or Skill. Every carrier (items, statuses, passives, ground, properties) already holds
  Effects and `_gather_effects()` already walks them, so one field reaches all five with no second field later; the match reuses `Effect.tags`
  (Tags.PARENT-aware), `skills`, `min_rank`; the rank bonus reuses `stat = rank, per_rank` (Unit.rank() already read it). SkillTweak keeps only
  what nothing else does: `adds`, `tint`. Skill.gd unchanged, so no `skill.py ceiling`.
- [T2] One pass, no chains: a tweak matches base + emblem tags, not another tweak's adds. Order-free; chains can come later if wanted.
- [T1] Tint: no effect-recolor player exists yet (sprite-components §11 dye pass). Built the read (`Unit.skill_tint`, `tint_for(tags)`) and
  one consumer: a blow's damage number takes its dealer's tint (HUD._hurt_colour). The dye pass reads the same call when it lands.
- [T1] No Blue Blazes bespoke code existed (only the spec); "becomes data" = `Items/ring_of_blue_blazes.tres` (item.py, --human, epic,
  tags ring+water) with one Effect{rank +1/rank, tags fire, tweak{adds water, tint #2f6bff}}. Not put in a loot table (none named).
- [T1] Tooling: `tres.Doc.effect` splits `adds=`/`tint=` off an effect spec into the SkillTweak sub-resource (item.py, mechanic.py,
  tile.py get it). skill.py's inline effect_section doesn't yet.
- [T1] Effect line: "Skill rank: +1 (fire); gains Water; drawn blue" (SkillTweak.hue_name: a plain hue word, not a hex).
- [T1] skill_stat asks with skill_tags when the unit carries a tweak (a water rank effect counts a fire skill made water).
- [T0] Cache: `Unit.tweaks()` keyed [Slot.version, hotbar, armor, trinket, wielding, timed.hash, footing, steadied, bio, disabled, form];
  within a stretch at the same cell it returns at once. Static gate `SkillTweak.seen` (set in _init). Snapshot.SKIP lists the cache vars.

## Raw reads: routed 52 / left 28
Routed (rules, through the user): Unit 13 (quality rank, shaped_allows, attack_mod/attack_stat, has_tag, bond, _primes, rest_tapped/blocks,
aficionado); Battle 14 (rest commit, deliberate miss defense, _near blurry, trap bonus/wound/word, escape cost, struggle, tip-off subtle,
grip drown, discipline); AI 5 (friendly_fire, squad magic lean, debuff role, trap bonus); Perception 3 (tips_off, understands, noticed);
Situation 1, Judgement 1, HUD._sensed 1 (subtle, mirrors noticed); Behaviours 14 (beastshape, breathless via p.stags, cone, doom, grievance,
hitch/jam/snatch their_tags, heal x2, snapping_turtle, strike_team x4). New `Behaviour.Cast.stags()` (caster's tags, skill's own with no caster).
Left, and why:
- Unit `_on_passives(tag)` / `on_passives_tagged` (2): they build the effect list tweaks come from (recursion) and are reaction-trigger lookups.
- Unit magic_learned, _kin (2): tree investment at build time, not use.
- Unit fits, bar fill, bar_takes (3): hotbar slot types - equipping a ring mustn't reshuffle the bar.
- Battle 1221 (1): reads `skill.check.tags`, not the skill's.
- Perception.emote (1): no caster in hand; a word for what was put on.
- SkillTerms (4), Modifiers (4): per-skill static terms/knobs and emblem eligibility - inputs to skill_tags, no user, cached per skill.
- Gist (4), SkillSlot (1): display, shows the skill as written. Ideas (2), Role (1), Army (1): build/overworld. DollLook (1): cosmetic flourish.
- Exhaustion (1): no unit (decoupled through callables). `Skill.tagged()` callers (20): skill-level kinds/implied tags, untouched.

## As built
- Scripts/SkillTweak.gd; Effect.gd (tweak field, markup); Unit.gd (skill_tags, skill_tint, tint_for, tweaks cache, skill_stat, routed reads);
  Behaviour.gd (Cast.stags); Battle/AI/Perception/Situation/Judgement/HUD/Snapshot; 14 Behaviours; Util/tres.py; Items/ring_of_blue_blazes.tres.
- Digests unchanged: combat 1964445086, busy 2925090756 (also with SkillTweak.seen forced on).
- busy unit turn (M3) mean/p95: base 33.1/90.8 & 37.7/88.0; after 32.1/89.4 & 36.6/81.2; gate forced on 31.4/87.0 & 35.2/77.6 - noise.
- Tests (modifiers_test): test_skill_tweak (status tweak adds rest; rest rule reads it; gone with the status), test_blue_blazes (water, +rank,
  blue tint by skill and by blow tags, a water rank rule counts it, off with the ring, its line).
- Mutation spot-checks, each failed then reverted: skill_tags ignoring tweaks (4 fail); cache key without trinket ("ring off"); skill_stat
  without tweak tags ("water rule"); rest_blocks on raw tags ("rest rule"); tint_for never matching ("draw blue").
- Final: full 15989/0 (1537 tests), reverse 15989/0, soak 16165/0; skill/item/mechanic/tile checks ok; launch log clean.
