# Plan: the Crucible and its forges (w92-forges-plan, 2026-12-23)

The plan the next builder waves follow. Request (verbatim): `docs/agents/answers-2026-12-23-forges.md` (host archives it; the
scratchpad copy is `answers-2026-12-23-forges.md`). Host notes: `forges-context.md`. Base: origin/main + PR #5 (`claude/builders`).

The user's ask, in his words: "in home new option \"Crucible, creates content\" takes player to unlockable (not blocked in dev mode)
forges"; "these double as dev tools to create content, they should function in editor as well as in-game"; "existing unit creator is
rolled into soulforge"; "emphasis on composable atomic and confugurable (damage type, targeting patterns, tile, size / intensity) parts
used to create skills, maps, units"; "use best ui/ux practices power players should be able to use this tool to create custom skills";
"making content should be fun and easy, ui buttons should make satisfying sound, be controller friendly".

Shape: **atoms** (section 1) are what already exists as data, plus the lifts (section 2) that turn hard-coded branches into data.
**One kit** (section 3) edits any atom. **Content** (section 4) is where saves go and how the game finds them. **Crucible** (section 5)
is the door. **Forges** (section 6) are kit screens with tabs. **Waves** (section 7) build it. **Calls** (section 8).

---

## 1. Atom registry

One row per kind of atom. "List" is what a forge picker reads; "Preview" is what the forge draws live; "Combine" is how the atom
joins a bigger thing; "Validate" names the rule set (section 4.3). Lift ids (L#) point to section 2.

| Atom | Lives today | Tool | List | Preview | Combine | Validate | Lift |
|---|---|---|---|---|---|---|---|
| Damage type | Tags: `Glossary.DAMAGE_TAGS` (Glossary.gd:274), `Tags.COLOR` (Tags.gd:19), `Tags.PARENT` (Tags.gd:5), `Glossary.kind()` | mechanic.py tag | `Catalogue.tags()` filtered `Glossary.kind(t) == &"damage"`, chips in `Tags.color()` | chip colour; resist/weak line from `mitigate [tag]` | a skill's `tags`, a tier's tags, `Terrain.damage_tags`, `Effect.tags` | tag known (L10), lower_snake, coloured | L10 (known tags in export) |
| Other tags (condition, ground, check, target, school, posture) | same files, `Glossary.TERMS` kinds | mechanic.py tag/carry | `Catalogue.tags()` grouped by `Glossary.kind()` | chip; Glossary term on hover | `tags`, `bears`, `Locale.tags`, `SetPiece.tags`, `ArenaSetup.modifiers` | as above; enchanted/honed exclusive | L10 |
| Targeting pattern | not an atom yet: `layer.gd` `shape` (disk/square/line), `zone.gd` + `Battle.zone_levels`, `cone.gd` + `Battle.in_cone`, `fireball.gd` + `Blast.tiles`, `flamewall.gd`, `star_place.gd`; unit-target flags `Skill.auto`, `self_only`, `hostile/dual/either`, `radius*` | none | `Pattern` kinds (L3) | grid preview: caster, aim, cells shaded by level, at ranks I-V | `behaviours[i].pattern` on any area payload | size >= -1, kind known, falloff >= 0 | **L3** |
| Size / intensity | `Skill.radius`, `radius_per_rank`, `radius_mod`, `blast`, `Skill.intensity` (magnitude word), `tiers` (dice), `impact`, `scaling`, `Difficulty` words | skill.py `--intensity`, `knob`, `cost` | Difficulty.MAGNITUDE words, rank channels | price and terms live (`SkillTerms`, `Pricing`), gist (`Gist.of`) | Pattern.size / falloff; intensity word -> tier dice (skill.py INTENSITY table) | knobs, density, gist (`Util/terms.gd` already GDScript) | none |
| Effect stat | `Effect.stat` enum (Effect.gd:290), titles `Effect.TITLES` (Effect.gd:332) | mechanic.py stat (code) | enum hint, searchable by title | one line from `Effect` describe | an inline `Effect` in a skill, item, terrain, property | stat in enum (by type), ops valid | none (players never add stats: code) |
| Status | `Effects/*.tres` | mechanic.py effect | `Catalogue.of(&"Effect")` | icon `Icons/Effects/<id>.png`, line | `Skill.effects`, `Terrain.afflicts`, `wounds` | name ` ??` rule, stat known | none |
| Behaviour (verb) | `Behaviours/*.gd` (212 files), base `Scripts/Behaviour.gd` (~80 hooks) | skill.py `--behaviour` | `Catalogue.behaviours()` | its `describe()` at the rank picked; hook chips (L8) | `Skill.behaviours` with exported settings | describe present, script under res://Behaviours | L8 (`hooks()`), L4 (flag groups -> behaviours) |
| Skill | `Skills/*.tres` (375), `Scripts/Skill.gd` (94 exports) | skill.py | `Catalogue.of(&"Skill")` + player dir | `SkillDetail` at rank, gist, price | role options, tree branches, item `skills`, unit slots | section 4.3 skill rules | L2, L4 |
| Tile / terrain | `Terrain/*.tres`, art `Tiles/<id>.png`, `Battle.paint()` (Battle.gd:6950) | tile.py, icon.py tile | `Catalogue.of(&"Terrain")` | its look on a 3x3 swatch with neighbours | `Locale.key`, `SetPiece.terrain`, `Skill.lays`, `layer.terrain`, map cells | look present, tags known | L2 (player look path) |
| Set piece | `SetPiece` entries inline in `Tuning/setpieces.tres`; `Locale` (rows + key) | by hand (Inspector) | today: `SetPieces.current().pieces` | rows painted as tiles | `ArenaSetup.modifiers` by tag; Danger Zone skill | rows chars in key, count range | **L5** (one file each) |
| Map / arena | `Arenas/*.tres` (`ArenaSetup`, generated ground: `Arena.plan()`), hand maps `Scenes/*_play.tscn` (7 wrappers) | by hand; `./gscenario` | `ArenaSetup.presets()` (res + user://arenas) | `ScenarioBuilder.map_image()` from `Arena.plan()` | sides, modifiers, flood, seed; a painted ground (L11) | size, sides, anchors on map | **L11**, L6 |
| Scenario / way to play | `Entry.scenarios` dict (Entry.gd:15), `Dungeons/*.tres`, scene scripts (Meadows, Incursion, Bedlam) with `Battle.objectives` callables (Battle.gd:7633) | none | today: the hard-coded dict | name, map thumb, objective line | Journey steps (section 6) | scene exists | **L6** |
| Unit | `Scenes/<id>.tscn` (instance of `unit.tscn`), `Army.scenes()` (Army.gd:38) | unit.py | `Catalogue.units()` | look, hexagon, HP/DF/AP/MV, gists (UnitBuilder) | armies, formations, arena sides, dungeon enemies | section 4.3 unit rules | L2, L7 |
| Persona / bio | `Bio` (Bio.gd:81-94: behaviour, also, appearance, adjectives, properties, clout, grudges, fancies, prefers, favours, spec, divinity, text); `Properties/*.tres`; Look group on skills (Skill.gd:97-103); `PersonaPanel` | unit.py, mechanic.py property | Bio.BEHAVIOURS, SPECS, Properties, Gods | the persona line `PersonaPanel` shows, read as a foe perceives it | a unit's `bio`; a skill's Look | behaviour in BEHAVIOURS, spec in SPECS, clout keys are factions | none |
| Sprite component + ramp | `Parts/<slot>/*.tres` (`SpritePart`), `Parts/sets/*.tres` (`ArmorSet`), `Dolls/*.tres`, ramps `Assets/parts/ramps.json`, runtime recolor `addons/paperdoll/part_ops.gd:200-250`, body params `body_params.gd` | parts.py, recolor.py, body.py, paperdoll.py | parts by slot, sets, ramps by material | the doll animated (PrefabDoll) on the chosen body | `Item.parts`, `ArmorSet`, a unit's doll | part check is Python + PIL (pixel tones): in-game, picks only from checked parts; new pixel art is editor-only | none |
| Item | `Items/*.tres` (Item.gd: 58 exports), icon `Icons/Items/<id>.png`, `Loot/*.tres` | item.py, icon.py item | `Catalogue.of(&"Item")` | icon, `UnitCard` line, the doll wearing it | stash, outfit, loot tables, dungeon rewards | section 4.3 item rules | L2 |
| Role / tree | `Roles/*.tres`, `Trees/*.tres` (`SkillTab`, `SkillRoot`) | role.py, skill.py `--tree --role` | `Catalogue.of(&"Role")` | tree view (`SkillGrid`) | a skill's place; a unit's class | role on starting screen (role.py:404), tree non-empty | L6 (role list off entry.tscn) |
| Icon | `Icons/Skills/<id>.png` (Skill.gd:518), `Icons/Items/<id>.png` (Item.gd:403), `Icons/Effects/`, `Tiles/<id>.png`, `Units/<Name>.png` | icon.py (Python) | by owner id | 1x, 2x, tinted states (white placeholder vs coloured: `Skill.is_coloured`) | owner's fixed path | present, size | L2 (player icon path) |
| Cue / sound | `Cues/*.tres` (`Cue` of `CueComponent`s), `Assets/Audio`, `Assets/Sounds` + manifest, `Feedback.fire()`, `default_bus_layout.tres` | sfx.py; Sound Lab (`./gsound`, w92) | `Catalogue.of(&"Cue")` (add a DIRS line) | play on focus in the picker | any `Cue` field; UI hook (w92-ui-sound) | sfx.py check (every cue's sound exists) | none |
| Faction, race, reserve, formation, army, strategy, loot, god | `Factions/`, `Races/`, `Reserves/`, `Formations/`, `Armies/`, `Strategies/`, `Loot/`, `Gods/` | role.py, unit.py, item.py | `Catalogue.DIRS` | name, colour, icon | picked by units, arenas, journeys | path exists | none (v1 picks, doesn't author) |

**What players never author** *(host reading, T1)*: tags, Effect stats, behaviours, hooks, tuning knobs. They are rules (code or a
rule's vocabulary). Forges compose them. A tag a player types that no rule reads is refused (the same rule `skill.py check` holds).

---

## 2. Lifts (hard-coded today; lift before the forge that needs it)

Each keeps the suite green and the soak digest unchanged; AI unchanged unless measured (`Tests/sims/ai_sim`).

| # | What | Where now | Lift | Risk | Card |
|---|---|---|---|---|---|
| L1 | Home's features are constants and branches | Home.gd:12-14 (DOOR, BENCH), 37-38 `feature()`, 44-50 `_arrive()`, 117-139 `_draw_marks()` | a `FEATURES` table: cell, label, mark callable, open callable; `feature()`/`_arrive()`/labels loop it; Crucible is one row | low | w93-crucible |
| L2 | Content found only under res:// | `Skill.by_id` Skill.gd:499-505; `Skill.icon` 521-526; `Item.icon` Item.gd:405-410; `Save._equipped_out` Save.gd:58; `Save._is_path` 130-131; `Save.id` 167-178; `Unit.to_dict` bar filter Unit.gd:4465; `Unit._skill_id` 4547-4552; `Army.scenes` Army.gd:38-48; `ArenaSetup.DIRS` ArenaSetup.gd:14; `Catalogue.DIRS` Catalogue.gd:12-27 | one `Content` registry (section 4.1): kind -> res dir + `user://content/<kind>`; ids and icon paths through it | medium (save round trip) | w93-content |
| L3 | Targeting shapes are per-behaviour code | layer.gd:50-73 `levels()`; zone.gd:14 + Battle.gd:4517-4525 `zone_levels`; cone.gd:29-41 + Battle.gd:7969 `in_cone`; fireball.gd:40 + Blast.gd:15-22; flamewall.gd:25-35; star_place.gd:186 | `Pattern` resource (section 2.1); those footprints call it; Battle's two helpers stay until a Battle card delegates them | medium (digest): footprint table test | w93-pattern |
| L4 | One-verb Skill.gd flag groups | Trap: Skill.gd:84-85 `lays` (15 reads: AI, Battle, Gist, HUD, Overlay, SkillTerms); Rift: Skill.gd:41 `rifts` (8 reads); Channel: Skill.gd:62-67 (`channel`, `strike_ap`, `strike_cost`, `blast`); grip: Skill.gd:42-43 `grapples`/`drowns` (Battle.gd:6549); cast branch Battle.gd:4187-4215; `Skill.on_tile` Skill.gd:295-296 | behaviours `trap.gd`, `rift.gd`, `channel.gd`, `grip.gd` with the same settings; `_cast_at` asks behaviours (`tile_target()`, a new `cast_at()` hook returning handled); FLAG_CEILING drops by each field | high (cast path, AI): soak digest + ai_sim before/after | w95-verbs-a, w96-verbs-b |
| L5 | Set pieces only inline in one tuning file | `Tuning/setpieces.tres`; `SetPieces.current()` SetPieces.gd:14-18, `known_tags()` 21-28 | `SetPieces/*.tres` (one `SetPiece` each, plus user dir); `pieces` = inline + folder in a fixed order (file name), so the arena digest holds | low-medium | w95-worldforge-tiles |
| L6 | Scenario list is a dict; seven `*_play.tscn` wrappers; role list on entry.tscn | Entry.gd:15; `Scenes/*_play.tscn`; role.py:404 reads `Scenes/entry.tscn` | `Scenario` resource (`Scenarios/*.tres`: name, scene, icon, objective line); Entry lists the folder; role.py check reads the roles list from where Entry gets it | low | w96-scenarios |
| L7 | The unit card is built inside the HUD | HUD.gd:5149 `_info()` | `UnitCard.info_for(unit, viewer, battle)`; HUD calls it; Soulforge shows the real card | medium (HUD) | w97-unitcard |
| L8 | Nothing says which hooks a behaviour fills | Scripts/Behaviour.gd | `Behaviour.hooks()`: its script's methods minus the base's | low | w94-skillforge |
| L9 | Ui.gd colours repeat theme.tres and differ | Ui.gd:10-16 consts vs theme Muted | read from the theme at load (static vars); 26 `const X := Ui.Y` aliases change | low-medium | w97-ui-colours (optional) |
| L10 | "Known tag" is a grep of the scripts | skill.py:116-126 `known_tags()`; item.py `known()` | `skill.py known-tags` writes `Assets/content/known_tags.json`; `check` fails when stale; the game's validator reads the file (an export has no script text to grep) | low | w94-validators |
| L11 | A map can't be hand-painted data | `Arena.plan()` Arena.gd:66-82 (noise only) | `ArenaSetup.ground: Locale` (rows + key, plus `heights` rows on Locale): `plan()` takes heights from it, `generate()` lays it as SetPieces lays rows | medium (arena digest: unset ground = today) | w96-worldforge-maps |
| L12 | Builder's work survives only in-process | Builder.gd:15 `static var kept` | autosave drafts (section 3); Try it from the editor hands the setup over through a file | low | w93-kit-edit |

Not lifted here (logged, later): Battle.gd:256 a skill by path (`ramuts_ire`); the Stand-in, Energy and Look groups (Skill.gd:87-103)
are passives read by Unit.gd and already generic; they stay fields.

### 2.1 Pattern (L3)

`Scripts/Pattern.gd`, `class_name Pattern extends Resource`. The user's word "targeting patterns": no ` ??`.

| Field | Meaning |
|---|---|
| `kind` | `burst` (disk round the cell; today's layer `disk`, zone, Blast), `square`, `ring` (the burst's edge only), `line` (from the caster toward the cell, `size` long), `wall` (across the caster's line; today's layer `line`, Flamewall), `cone` (`width` degrees), `cross`, `chain` (unit to nearest unit within `size`, `hops` times) |
| `size` | tiles; `-1`: the skill's rank range (+ `radius_mod`, as layer.gd's `reach()`) |
| `width` | cone degrees at rank I; wall half-width when `size` is the length |
| `falloff` | level lost a tile out (intensity at the edge); 0 flat |
| `hops` | chain only |
| `from_caster` | the shape is laid from the caster (line, cone, wall) or centred on the cell |
| `caster_in` | the caster can be inside it |

API: `levels(from: Vector2i, at: Vector2i, rank: int, reach: float, on_map: Callable) -> Dictionary[Vector2i, int]` (pure: no Battle,
so a forge previews it); `cells(c: Behaviour.Cast, cell)` wraps it; `terms(t)`, `describe(rank)`. Migration: `layer.gd`'s `shape`
StringName becomes a `pattern: Pattern` (2 skills, values carried over: `disk` -> `burst`, `line` -> `wall`). Acceptance: a fixture of
every area skill's footprint at ranks I-V from a fixed caster and cell, dumped before the change, equals after; soak digest unchanged.

---
