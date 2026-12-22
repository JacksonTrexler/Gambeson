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
