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
| Damage type | Tags: `Glossary.DAMAGE_TAGS` (Glossary.gd:275), `Tags.COLOR` (Tags.gd:19), `Tags.PARENT` (Tags.gd:5), `Glossary.kind()` | mechanic.py tag | `Catalogue.tags()` filtered `Glossary.kind(t) == &"damage"`, chips in `Tags.color()` | chip colour; resist/weak line from `mitigate [tag]` | a skill's `tags`, a tier's tags, `Terrain.damage_tags`, `Effect.tags` | tag known (L10), lower_snake, coloured | L10 (known tags in export) |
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
| L8 | Nothing says which hooks a behaviour fills | Scripts/Behaviour.gd | `Behaviour.hooks()`: its script's methods minus the base's | low | w94-validators |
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
## 3. The shared forge kit (PR #5's `Scripts/Builders/` grown; one kit)

Today: `Fields` (an editor per value kind, from property info), `Form` (any object's exports, grouped, tips from export comments),
`Catalogue` (class -> folders), `Builder` (top: Start from, Name, Save, Add to game; left form, right preview; bottom: Back, status,
Try it), drafts in `user://builders`, Try it via `Builder.trial()` + `play()`. A forge is a `Builder` subclass per tab; a new export
shows with no forge change. Keep that: every gain below lands in the kit, never in one forge.

| Bar | Mechanism | Files | Card |
|---|---|---|---|
| Undo / redo | `History` wraps a Godot `UndoRedo`. `Form` keeps a deep copy of each property's value; on `edited(prop)` it records old copy -> new as one action (MERGE_ENDS for drags and typing), so list and dict edits undo too and `Fields` needs no change. Ctrl+Z, Ctrl+Shift+Z / Ctrl+Y; pad Select+LB / Select+RB. Editor plugin: the same scene-local `UndoRedo`, not EditorUndoRedoManager | new `Scripts/Builders/History.gd`; `Form.gd` | w93-kit-edit |
| Search / filter in every list | `Picker`: a popup with a filter box (type to filter, matches name, id, tags), icon + colour chip per row, recent picks first; replaces `OptionButton` in `Fields.Pick`, `Fields.List` add, tag lists, Start from | new `Scripts/Builders/Picker.gd`; `Fields.gd` | w93-kit-pick (fields), w94-kit-shell (Start from) |
| Keyboard and pad | `Keys`: forge actions registered at run time (`InputMap.add_action` if missing; moving them to project.godot later is one line): save Ctrl+S / Start, try Ctrl+Enter or F5 / X, search Ctrl+F or `/` / Y, undo/redo above, new Ctrl+N, next/prev tab Ctrl+Tab / LB RB, next/prev section PgDn PgUp / LT RT, back Esc / B. Focus: visible focus style (w92-ui-sound's theme), focus neighbours top->form->preview->bottom, `Pad.watch()` as today | new `Scripts/Builders/Keys.gd`; `Builder.gd` | w93-kit-edit |
| Drafts never lost | `Drafts`: every edit (debounced 0.5 s, T0 `autosave_delay`) writes `user://forge/autosave/<kind>.tres` through a temp file + rename (Save.gd's way); opening a forge resumes it; Save names a draft in `user://forge/drafts/<kind>/`; Try it and Back autosave first. Replaces `Builder.kept` (L12). Old `user://builders` drafts are listed too | new `Scripts/Builders/Drafts.gd`; `Builder.gd`, `Catalogue.gd` (DRAFTS) | w93-kit-edit |
| Try it in one press | as today (X / Ctrl+Enter / the gold button). In the editor: `Drafts` writes `user://forge/try.tres` (the `ArenaSetup`) and `EditorInterface.play_custom_scene(play_scene)`; the arena reads it when `Arena.chosen` is null | `Builder.gd`, `Arena.gd` (2 lines) | w97-editor |
| Live preview | as today, plus kit previews: `PatternView` (a grid, levels shaded, rank slider), `DollView` (PrefabDoll animated), `IconView` (1x, 2x, tinted states), map thumb (`ScenarioBuilder.map_image`) | new files in `Scripts/Builders/` | per forge card |
| Validation as signals | `problems()` returns `Problem {prop, level (bad, warn), word}`: a red or amber mark beside that field, a count badge on Save / Add to game / Try it (disabled while bad > 0); the word shows on hover/focus (two or three words, "Name taken", "No cost"); the status line shows the count and the last action ("Saved") only | `Builder.gd`, `Form.gd` (`mark(prop, level, word)`) | w94-kit-shell |
| No instruction sentences | strip PR #5's: the Add to game tooltip "Write it into the game's own folders", `problems()` sentences ("An active skill needs an AP or Energy cost" -> "No cost"), "Couldn't add it to the game". How-to lives in `docs/help/crucible.md` and one page a forge | `Builder.gd`, `SkillBuilder.gd`; `docs/help/` | w94-kit-shell |
| Sound | every Button/slider/tab sounds through w92-ui-sound's theme-wide hook: no kit code for clicks. The kit fires its own moments through `Feedback.fire()`: `forge_save`, `forge_try`, `forge_bad` (a field turns red), `forge_good` (the last problem clears), `forge_place` (a tile or pixel painted, throttled). Cues made in the Sound Lab (`Cues/forge_*.tres`), mapped in `Tuning/feedback.tres` | `Builder.gd`, `Cues/forge_*.tres` | w94-kit-shell |
| Tabs | `ForgeShell`: one screen, a tab strip of Builders (LB/RB), one top bar and one bottom bar shared; Start from and Name follow the tab. A forge = a `ForgeShell` scene listing its Builder scripts | new `Scripts/Builders/ForgeShell.gd`, `Scenes/Forges/<forge>.tscn` | w94-kit-shell |
| Jump to a tool and back | a `Cue` field's picker has a Sound Lab jump; an icon field has an Icon tab jump; the shell autosaves, opens the tool, and the tool's Back returns to the same tab and field | `ForgeShell.gd` | w94-kit-shell |
| Pixel art | `PixelCanvas`: 32x32 (or the owner's size), pencil, fill, line, eyedrop, mirror, 1-8x zoom, palette = ramps (`Assets/parts/ramps.json`) + `Tags.color()` of the owner's tags + Ui palette; History-backed; saves PNG to the owner's fixed path (`Content.icon_path`) | new `Scripts/Builders/PixelCanvas.gd` | w94-pixel |

Kit rules for builders: a forge overrides Builder's virtuals and adds kit previews; it never copies a field editor, picker or bar.
Every forge passes the UI bar (`quality-bars.md`) and `ui-design.md`: one primary action (Try it, gold, bottom right), Add to game
apart from Back, 2/4 px gaps, `Util/ui_check.sh` at eight sizes before and after.

---

## 4. Loading and saving

### 4.1 In-game: player content (L2)

`Scripts/Content.gd`, `class_name Content`, static. One table:

| Kind | res:// (shipped, editor saves) | user:// (player) | Ext | Icon (res / user) |
|---|---|---|---|---|
| skill | `Skills/` | `user://content/skills/` | tres | `Icons/Skills/<id>.png` / `user://content/icons/skills/<id>.png` |
| effect (status) | `Effects/` | `user://content/effects/` | tres | `Icons/Effects/` / `.../icons/effects/` |
| unit | `Scenes/` (unit scenes only) | `user://content/units/` | tscn | `Units/<Name>.png` / `.../units/<id>.png` |
| item | `Items/` | `user://content/items/` | tres | `Icons/Items/` / `.../icons/items/` |
| terrain | `Terrain/` | `user://content/terrain/` | tres | `Tiles/<id>.png` / `.../tiles/<id>.png` |
| setpiece | `SetPieces/` (L5) | `user://content/setpieces/` | tres | none |
| arena / map | `Arenas/` | `user://content/arenas/` (+ legacy `user://arenas`) | tres | thumb drawn |
| scenario | `Scenarios/` (L6) | `user://content/scenarios/` | tres | |
| journey | `Journeys/` | `user://content/journeys/` | tres | |
| doll | `Dolls/` | `user://content/dolls/` | tres | |
| cue | `Cues/` | `user://content/cues/` | tres | |

API: `dirs(kind)`, `all(kind) -> Array[String]` (res first, then user, sorted), `find(kind, id) -> Resource`, `id_of(res) -> String`,
`is_player(res)`, `icon_path(kind, id, player)`, `refresh()`. `Catalogue.DIRS` reads `Content` (one source).

- **Ids.** A file's id is its basename. A save names shipped content as today (`"kick"`, `"res://Items/x.tres"`) and player content as
  `"user:<id>"` / its `user://content/...` path. Additive: old saves load unchanged; no save version bump *(T1, see Calls)*.
- **Ids never clash.** A player id equal to a shipped id, or a shown name equal to any skill's (`skill.py check_names`), is refused at
  save with a mark on the Name field; in-game the kit offers the next free id (`ember_lash_2`) for the file.
- **Resolve sites** (edit each to go through `Content`): Skill.gd:500-505, 521-526; Item.gd:405-410; Save.gd:58, 130-131, 167-178;
  Unit.gd:4465, 4547-4552; Army.gd:38-48; ArenaSetup.gd:14.
- **Missing content** (a player deleted a file): the loaders already drop a missing skill or item with a log line; units and arenas
  the same. Nothing breaks a save.
- **Safety.** A `.tres` can embed a `GDScript` sub-resource. The loader refuses any player file whose scripts are not under
  `res://Scripts/`, `res://Behaviours/` or `res://addons/` (scan the text's `[ext_resource type="Script"` and `[sub_resource type="GDScript"`
  before `load()`). Players compose; they don't ship code.
- **Where player content is used** in v1: the forge's Try it, the Arena screen (custom sides and saved arenas, as today), Journeys made
  in Journeyforge. Whether player skills, units and items join the main game's trees, armies and loot is a T3 ask (D2); seam:
  `CrucibleTuning.joins_game := false`.

### 4.2 Editor: an EditorPlugin hosting the same scenes

`addons/forges/` (`plugin.cfg`, `plugin.gd`): `_has_main_screen() -> true`, `_get_plugin_name() -> "Crucible"`, `_make_visible()` shows an
instance of `Scenes/Forges/crucible.tscn` in the main screen. The scenes are `@tool`-safe where they run in the editor (no autoload
reads at parse; `Engine.is_editor_hint()` guards `get_tree().change_scene_to_file`, which becomes a shell tab change).

| Step | In-game | Editor (or a source run with `OS.has_feature("editor")`) |
|---|---|---|
| Save | draft: `user://forge/drafts/<kind>/` | same |
| Add to game | publish: `user://content/<kind>/` after `ContentCheck` passes | write `res://<Dir>/<id>.<ext>` via `ResourceSaver`, then `EditorInterface.get_resource_filesystem().scan()` |
| Name | as typed, `ai = false`, no ` ??` | as typed (a person at the keyboard). An agent driving a forge passes `author = &"agent"`: `ai = true`, ` ??` on the shown name |
| Adopting an AI-made thing | its copy keeps `ai` until the Name field is edited (editing the name is the review) | same; PR #5's adopt strips it: change that |
| Icon | `Content.icon_path` user; a missing one is drawn (PixelCanvas default: its mark) | `Icons/<Kind>/<id>.png` (fixed path); a missing one is a placeholder from the mark, as icon.py draws it |
| Wiring (tree, role, loot) | none (D2) | Skills: "Learned by" calls `python3 Util/skill.py wire <id> --role R` or `--tree T --after S` (a new text-anchored subcommand), so Roles/Trees keep the tool's formatting; items: `python3 Util/item.py` `--loot`. `ResourceSaver` never rewrites a shared Roles/Trees/Loot file (PR #5 does today: change that) |
| Checks | `ContentCheck` in-process | `ContentCheck`, then the touched tool's `check` (`OS.execute("python3", ["Util/<tool>.py", "check"])`), shown as a count badge |
| Try it | change scene | `play_custom_scene` with the setup handed over in `user://forge/try.tres` |

### 4.3 Validation parity

One rule set, in GDScript, that the game runs; the Python tools keep the file-level checks (refs, uids, git, pixel tones).

- `Scripts/Forge/ContentCheck.gd`: `problems(kind, res, path) -> Array[Problem]`, each rule a small function named after its Python
  twin. Per kind:
  - skill: name not empty; shown name unique across shipped and player skills, `??` aside (`check_names`); rank numeral or over five
    words (`check_name_shape`); every tag known (`check_tags`, via L10's file); behaviours are res://Behaviours scripts
    (`check_behaviours`); trap/taps tags (`check_check_tags`); difficulty words (`check_difficulty_words`); an active has a cost
    (SkillBuilder's rule); knobs, density, gist (`SkillTerms.knob_problems`, `density_why`, `Gist.of`: already GDScript, today run by
    `Util/terms.gd`); icon present (warn for player); reachable on a tree/role/item (res:// only).
  - unit: faction, look, bio; bio behaviour in `Bio.BEHAVIOURS`, `also` too, spec in `Bio.SPECS`, appearance set, clout keys are
    factions, slot room (unit.py check).
  - item: slot and rarity in the enums, tags known and coloured, enchanted xor honed, book fields need consumable + book, temper,
    favours a god, study a tree and a consumable, emblem with scope (item.py `problems()`).
  - terrain: look present (tile.py check). effect / property: does something, stat in the enum (mechanic.py check). tag ids
    lower_snake everywhere.
- `Util/forge_check.gd` (`godot --headless -s`): runs `ContentCheck` on every shipped file, printing Python's line format.
- **Parity, proven.** (1) Suite: `Tests/content_check_test.gd`: all shipped content gives 0 problems (as the Python checks do on main),
  and one in-memory mutation per rule is caught. (2) `Util/parity.sh` (run by the validators card, then by any card that touches a
  rule): in a scratch copy, applies each row of a mutation table (a `sed` on a real file: a duplicate name, an unknown tag, a missing
  icon, a bad slot...), runs the Python check and `forge_check.gd`, and fails when one flags a file the other doesn't. A rule added to
  one side without the other fails it.
- *Later (T1): once parity has held a wave, the Python checks call `forge_check.gd` for the semantic rules (as `check_knobs` already
  does) and drop their regex copies: one source.*

---

## 5. Crucible and its hub

- **Home** (L1): a third feature, "Crucible" (the user's name), an anvil-and-glow mark on the wagon's wall (cell a T0 knob,
  `Home.CRUCIBLE`), walking to it opens `Scenes/Forges/crucible.tscn`. Its way out returns to the Crucible cell (as the Library's does).
  The user's line "Crucible, creates content" names the option; no caption sentence is drawn (UI bar).
- **Hub** (`Scripts/Forges/Crucible.gd`): a grid of tiles, one per forge (drawn icon + the forge's name), plus the Sound Lab tile when
  its scene exists (`ResourceLoader.exists`). Pad: D-pad between tiles, A opens, B back to Home. A locked forge: dimmed tile and a lock
  glyph (no sentence). Recent drafts row under the grid (last five, any forge): A resumes.
- **Launch:** `./gforge` and `Util/god build crucible` (+ god.ps1) open the hub; `./gskill`, `./gunit`, `./gscenario` open their forge's
  tab; `./gui` stays the UI builder (a dev tool: reached from the hub only when `OS.is_debug_build()`).
- **Unlock seam:** `Scripts/CrucibleTuning.gd` + `Tuning/crucible.tres`: `locked := false` (the Crucible door), `gates:
  Dictionary[StringName, StringName]` forge -> rule word (`&"open"` default; later words like `&"level_5"`, `&"libranium"` read by
  one `CrucibleTuning.open(forge) -> bool`). `OS.is_debug_build()`: always open. Precedent: `LibraryTuning.locked` (off: "library will
  be locked later but leave it open for now"). A rule that saves an unlock (a `Game` field) waits on D1.

---

## 6. Each forge's v1

Each is a `ForgeShell` scene (`Scenes/Forges/<id>.tscn`) with Builder tabs. All save drafts, publish to user:// in-game and res:// in
the editor, Try it in one press. Names are the user's: no ` ??`.

| Forge | Tabs (v1) | Atoms it composes | Try it | Out of v1 |
|---|---|---|---|---|
| **Skillforge** | Skill (PR #5's SkillBuilder grown: a Pattern field with `PatternView`, damage-type chips, intensity as a magnitude word with the live price, behaviour hook chips), Status (`EffectBuilder` over `Effects/`), Icon (PixelCanvas on the skill's icon) | tags, Pattern, intensity/size, Effect stats, statuses, behaviours, check, requirement, cost profile | a unit of the class picked holding it vs foes (today's) | new behaviours or stats (code) |
| **Worldforge** | Tile (Terrain form + PixelCanvas look + swatch), Set piece (Locale rows painted from a terrain palette, tags, count, share; L5), Map (ScenarioBuilder grown: paint a ground over generated or blank, heights, anchors, flood; L11) | terrain, tags, set pieces, arena setup | stand on the tile / the piece laid in a trial arena / play the map | new objectives (D3) |
| **Soulforge** | Unit (PR #5's UnitBuilder: stats, slots, gear, AI), Persona (Bio form: temper, also, adjectives, properties, grudges, fancies, favours, text; the persona line as a foe reads it), Look (doll composer: body type, a part per slot from `Parts/`, ramps per material via part_ops; or a sprite PNG), Starter (Entry's creation: side, class, name, look, persona; level by Entry's rule; stats locked) | Bio pieces, properties, parts, ramps, roles, factions | the unit on your side vs foes | new body types, new part art in-game (editor: parts.py) |
| **Journeyforge** | Journey (an ordered list of steps: scenario, arena, map or dungeon; party size, start level, carried modifiers tags; rules from existing objectives only), Scenario (L6: name, scene or arena, icon, objective line) | scenarios, arenas, maps, dungeons, factions, armies, loot | plays step 1, Venture on runs the next | new win or loss conditions (D3) |
| **Allforge** | Item (Item form by slot: armor, weapon, trinket, consumable; effects, lent skills, emblem), Appearance (the parts it shows: `Item.parts`, an `ArmorSet`, ramps; previewed on a doll wearing it), Icon (PixelCanvas) | items, effects, skills, parts, ramps, armor sets | a unit wearing it vs foes | loot tables in-game (D2) |

**Entry rolls into Soulforge** *(host reading, T1)*: Entry's New game opens Soulforge's Starter tab; Begin (its primary) runs
`Entry.recruit()` and `_enter()` as today. Entry keeps Continue, Party, Home, Settings. The role list Entry showed becomes the
Starter tab's class picker (same `Role` list, from L6's data so role.py's check follows).

**Sound Lab** (w92-sound-lab, `./gsound`): stays its own scene and command; joins as a hub tile and as the target of a `Cue` field's
jump (section 3). Its accept/reject review list is reached from the hub. Its exported `Cue` `.tres` files are atoms every forge picks
(`Catalogue.DIRS` gets `&"Cue"`). *Host reading: a tool inside the Crucible, not a sixth forge (the user named five).*

**UI sound and controller hook** (w92-ui-sound): forges add no per-button sound code; the theme-wide listener covers them. The kit
adds only its own moments (section 3, Sound). Focus style and `ui_*` actions come from that card; the kit's `Keys` adds forge actions
at run time.

---

## 7. Build order

Rules: siblings in a wave never share a file; at most one card a wave edits Battle.gd, HUD.gd, Unit.gd or AI.gd; each card keeps
`docs/plans/<branch>.md`, runs the tools' `check`s it touched + `skill.py check`, the full suite at 0 new failures, `ui_check.sh` before
and after any visible change. Models per `.claude/skills/coordinate/SKILL.md`. Every card reads this plan's sections it names.

### Wave 1 (w93): startable the moment PR #5 lands

| Branch | Model | Owns | Builds | Acceptance | Needs |
|---|---|---|---|---|---|
| w93-kit-edit | sonnet / high | `Scripts/Builders/Builder.gd`, `Form.gd`; new `History.gd`, `Drafts.gd`, `Keys.gd`; new `Tests/forge_kit_test.gd` | section 3: undo/redo (Form side), drafts + autosave (L12), keys and pad | test: an edit, undo, redo restores each value; an autosave survives a scene reload; a Try-it round trip resumes. UI shots at 8 sizes of `./gskill` | PR #5 |
| w93-kit-pick | sonnet / high | `Scripts/Builders/Fields.gd`, `Catalogue.gd`; new `Picker.gd`; `Tests/builders_test.gd` | section 3: Picker with filter in Pick, List add, tags | test: filtering by name, id and tag; a pick through the Picker writes the field. Shots of an open Picker | PR #5 |
| w93-content | opus / medium | new `Scripts/Content.gd`; `Save.gd`, `Skill.gd` (by_id, icon), `Item.gd` (icon), `Army.gd`, `ArenaSetup.gd` (DIRS), **`Unit.gd`** (4465, 4547-4552); new `Tests/content_test.gd` | section 4.1 (L2), the script-safety scan | test: a player skill saved under `user://content/skills` on a roster bar round-trips through `Save.pack()/unpack()`; a player unit is in `Army.scenes()`; its icon is found; a player file with an embedded GDScript is refused; an old save loads unchanged | PR #5 |
| w93-pattern | opus / medium | new `Scripts/Pattern.gd`, `Scripts/Builders/PatternView.gd`; `Behaviours/layer.gd`, `zone.gd`, `cone.gd`, `fireball.gd`, `flamewall.gd`; `Scripts/Blast.gd`; `Skills/` using layer (2 files: shape -> pattern); new `Tests/pattern_test.gd` + its fixture | section 2.1 (L3); no Battle edit (zone/cone stop calling `zone_levels`/`in_cone`; Battle keeps them for other callers) | footprint fixture equal before/after, ranks I-V; `soak` digest unchanged; `skill.py check` ok | PR #5 |

(The crucible card waits for wave 2 so Home and the hub land on the grown kit; four is the wave's cap.)

### Wave 2 (w94)

| Branch | Model | Owns | Builds | Acceptance | Needs |
|---|---|---|---|---|---|
| w94-crucible | sonnet / high | `Scripts/Home.gd` (L1), `Scenes/home.tscn` if needed; new `Scripts/Forges/Crucible.gd`, `Scenes/Forges/crucible.tscn`, `Scripts/CrucibleTuning.gd`, `Tuning/crucible.tres`, `gforge`; `Util/god`, `Util/god.ps1` (build crucible); `docs/help/crucible.md`; new `Tests/crucible_test.gd` | section 5 | test: walking to the Crucible cell opens the hub; a locked gate dims its tile in a release run and not in debug; B returns to Home at the Crucible cell. Shots: Home and hub at 8 sizes | w93 landed |
| w94-kit-shell | sonnet / high | `Builder.gd`, `Form.gd` (marks), `SkillBuilder.gd` (sentences out only); new `ForgeShell.gd`, `Cues/forge_*.tres`, `Tuning/feedback.tres` rows | section 3: ForgeShell tabs, Start from -> Picker, Problem marks and badges, sounds, tool jump, strip sentences | test: a bad field marks itself and disables Try it; tabs switch with LB/RB actions. Grep: no new string in Builders with a verb sentence. Shots | w93-kit-edit, w93-kit-pick |
| w94-validators | opus / medium | new `Scripts/Forge/ContentCheck.gd`, `Util/forge_check.gd`, `Util/parity.sh`, `Assets/content/known_tags.json`; `Util/skill.py` (known-tags + stale check); `Scripts/Behaviour.gd` (`hooks()`, L8: the "does something" rule reads it); new `Tests/content_check_test.gd` | section 4.3, L10, L8 | all shipped content: 0 problems; each rule's mutation caught in both (parity.sh table, every row); `skill.py check` ok | w93-content |
| w94-pixel | sonnet / high | new `Scripts/Builders/PixelCanvas.gd`, `IconView.gd`, `Scripts/Builders/IconBuilder.gd`; new `Tests/pixel_test.gd` | PixelCanvas + an Icon builder tab any forge mounts (owner kind + id -> `Content.icon_path`) | test: paint, fill, undo; saved PNG at the owner's path (user and res). Shots | w93-kit-edit, w93-content |

### Wave 3 (w95)

| Branch | Model | Owns | Builds | Acceptance | Needs |
|---|---|---|---|---|---|
| w95-skillforge | sonnet / high | `SkillBuilder.gd`, new `EffectBuilder.gd`, `Scenes/Forges/skillforge.tscn`, `Catalogue.gd` (DIRS from Content, Cue line), `gskill`; `docs/help/skillforge.md` | Skillforge v1 (section 6) | test: a skill built from tags + a Pattern behaviour + a status publishes to user://, passes ContentCheck, and lands in Try it; `hooks()` lists cone.gd's. Shots | w94-kit-shell, w94-validators, w93-pattern, w94-pixel |
| w95-worldforge-tiles | sonnet / high | `Scripts/SetPieces.gd`, `Tuning/setpieces.tres`, new `SetPieces/*.tres` (L5); new `TerrainBuilder.gd`, `SetPieceBuilder.gd`, `Scenes/Forges/worldforge.tscn`; `docs/help/worldforge.md` | Worldforge Tile and Set piece tabs | test: the arena digest for each `Arenas/` preset is unchanged after L5; a painted piece saves and is laid by its tag. Shots | w94-kit-shell, w94-pixel |
| w95-soulforge | sonnet / high | `UnitBuilder.gd`, new `PersonaBuilder.gd`, `LookBuilder.gd`, `DollView.gd`, `Scenes/Forges/soulforge.tscn`, `gunit`; `docs/help/soulforge.md` | Soulforge Unit, Persona, Look tabs (Starter waits for w96-entry) | test: a unit with a composed doll and a persona publishes, passes ContentCheck, joins `Army.scenes()`. Shots | w94-kit-shell, w94-validators |
| w95-verbs-a | opus / medium | **`Battle.gd`** (4187-4215), `AI.gd`, `HUD.gd`, `Overlay.gd`, `Gist.gd`, `SkillTerms.gd` reads of `lays`/`rifts`; `Skill.gd` (fields out, `on_tile`); `Scripts/Behaviour.gd` (`cast_at()` hook); new `Behaviours/trap.gd`, `rift.gd`; the skills that set them; `Util/skill.py` FLAG_CEILING | L4 part 1: Trap and Rift groups -> behaviours via a `cast_at()` hook | soak digest unchanged; `ai_sim` unchanged; sweep green; ceiling -2 | w93 landed |

### Wave 4 (w96)

| Branch | Model | Owns | Builds | Acceptance | Needs |
|---|---|---|---|---|---|
| w96-worldforge-maps | sonnet / high | `Scripts/Arena.gd`, `ArenaSetup.gd`, `Locale.gd` (`heights`), `ScenarioBuilder.gd` -> `MapBuilder` tab | L11 + the Map tab | arena digest unchanged with no ground; a painted map plays with its ground. Shots | w95-worldforge-tiles |
| w96-allforge | sonnet / high | new `ItemBuilder.gd`, `AppearanceBuilder.gd`, `Scenes/Forges/allforge.tscn`; `docs/help/allforge.md` | Allforge v1 | test: an armor item with parts and ramps publishes, a unit wears it in Try it. Shots | w95-soulforge (DollView), w94-pixel |
| w96-scenarios | sonnet / medium | new `Scripts/Scenario.gd`, `Scenarios/*.tres`; `Scripts/Entry.gd` (list), `Scenes/entry.tscn`; `Util/role.py` (check reads the role list's new home); the seven `*_play.tscn` -> one `play.tscn` taking a map where they're identical | L6 | entry lists the same scenarios in the same order; role.py check ok; each scenario still opens (smoke test) | w93 landed |
| w96-verbs-b | opus / medium | **`Battle.gd`**, `AI.gd`, `HUD.gd`, `Unit.gd`, `Exhaustion.gd`, `Situation.gd` reads of `channel`/`strike_*`/`blast`/`grapples`/`drowns`; `Skill.gd`; new `Behaviours/channel.gd`, `grip.gd` | L4 part 2 | as w95-verbs-a; ceiling -6 | w95-verbs-a |

### Wave 5 (w97)

| Branch | Model | Owns | Builds | Acceptance | Needs |
|---|---|---|---|---|---|
| w97-journeyforge | opus / medium | new `Scripts/Journey.gd`, `JourneyBuilder.gd`, `ScenarioTab.gd` (the Scenario tab; PR #5's `ScenarioBuilder.gd` is the Map tab by then), `Scenes/Forges/journeyforge.tscn`; `Scripts/Home.gd` (Venture on runs the active journey's next step); `docs/help/journeyforge.md` | Journeyforge v1 | test: a two-step journey plays step 1, Venture on goes to step 2. Shots | w96-scenarios, w96-worldforge-maps |
| w97-editor | sonnet / high | new `addons/forges/` (plugin.cfg, plugin.gd), `project.godot` (enable line), `Builder.gd` (editor save path, `play_custom_scene` Try it), `Arena.gd` (read `user://forge/try.tres`, 2 lines), `SkillBuilder.gd` (Learned by), `Util/skill.py` (`wire` subcommand) | section 4.2 | the plugin opens in `godot --editor` headless smoke; a skill added in the editor passes `skill.py check` with Roles untouched except by `skill.py wire` | w95-skillforge, w94-validators |
| w97-entry-soulforge | sonnet / high | `Scripts/Entry.gd`, `Scenes/entry.tscn`, new `StarterBuilder.gd` | Starter tab; New game opens it | a new game from the Starter tab gives the same `Game` state as Entry's Play did (table test over class and side). Shots of the start flow | w95-soulforge, w96-scenarios |
| w97-unitcard | sonnet / high | **`HUD.gd`** (5149 `_info`), `Scripts/UnitCard.gd` | L7 | card text identical in battle for every unit of a busy fight; Soulforge shows it | w95-soulforge |

Optional, any wave after 2 with a free slot: w9x-ui-colours (L9, sonnet / medium, `Ui.gd` + the alias sites).
After wave 5: the Python checks delegate semantic rules to `forge_check.gd` (section 4.3, later).

---

## 8. Calls

- [T1] *Forges are `ForgeShell` scenes of Builder tabs on PR #5's kit, not five apps (host notes; the user: "one kit" via host)*.
- [T1] *Players compose rules, never author them: tags, Effect stats, behaviours, hooks and knobs stay code-owned; an unknown tag is
  refused (precedent: `skill.py check_tags`)*.
- [T1] "targeting patterns" = a `Pattern` resource read by area behaviours, not a `Skill.gd` field (precedent: `layer.gd`'s shape and
  payload split; building-blocks "shape x payload"). No ` ??`: the user's word.
- [T1] Pattern kind ids: `burst`, `square`, `ring`, `line`, `wall`, `cone`, `cross`, `chain`. Today's layer `disk` -> `burst`, `line` ->
  `wall` (2 skills migrated). `chain` (hops between units) is not `Behaviours/chain.gd` (Strike's hits); the id is only a pattern kind.
- [T2][taste] pattern kind labels shown as "Burst ??", "Square ??", "Ring ??", "Line ??", "Wall ??", "Cone ??", "Cross ??", "Chain ??".
- [T1] *Player content refers by `user:<id>` / `user://content/...` paths, beside shipped ids; old saves load unchanged; no version
  bump. Additive, so not a save-rule change; if the user reads it as one, it joins D2*.
- [T1] Player files with scripts outside res://Scripts, Behaviours or addons are refused (embedded GDScript).
- [T1] Editing an AI-made thing keeps `ai` until its name is edited (CLAUDE.md: ` ??` until a person reviews); changes PR #5's adopt.
- [T1] Editor saves never re-serialize shared Roles/Trees/Loot files with `ResourceSaver`; wiring goes through the Python tools (a new
  `skill.py wire`), keeping their formatting; changes PR #5's "Its class can learn it".
- [T1] Validation: one GDScript rule set the game runs; parity with Python proven by a mutation table (`Util/parity.sh`); later the
  Python checks call it.
- [T1] Known tags ship as `Assets/content/known_tags.json` written by `skill.py`, because an exported build has no script text to grep.
- [T1] Forge actions are registered at run time by `Keys.gd`, not in project.godot (w92-ui-sound owns that file this wave).
- [T1] *Entry's starter creation becomes Soulforge's Starter tab; New game opens it (the user: "existing unit creator is rolled into
  soulforge")*.
- [T1] *Sound Lab is a tool on the Crucible hub and a jump target, not a sixth forge (host reading in forges-context)*.
- [T1] `./gui` (theme builder) is a dev tool on the hub in debug builds only *(reading: the user's five forges don't list a UI forge)*.
- [T1] Help pages (`docs/help/crucible.md`, one a forge) are owned by the card that builds the screen *(brief-common limits docs to the
  plan; CLAUDE.md puts how-to in Help; host to confirm in the card)*.
- [T0] `Home.CRUCIBLE` cell, `Drafts.autosave_delay` 0.5 s, recent drafts shown 5, PixelCanvas zoom 1-8, `forge_place` throttle 0.08 s.
- [T2][taste] Crucible mark: an anvil with a warm glow, `Ui.GOLD` label like the Library's.
- [T3] **D1. What unlocks the Crucible and each forge** (sheet-ready).
  - What it is: the user said the forges are "unlockable (not blocked in dev mode)". An unlock that the player earns has to be saved,
    which changes save files and progression.
  - Decide: open (always open) / earned (say by what: a level, Libranium, a dungeon cleared, one per forge) / mixed.
  - Default: open, as the Library is ("leave it open for now"); the gate seam (`CrucibleTuning.gates`) is built with every forge on
    `open`, and debug builds are always open. Unblocks nothing; the answer is a data change plus one save field.
- [T3] **D2. Does player-made content join the main game** (sheet-ready).
  - What it is: forge-made skills, units and items can be tried, used in the Arena and in player-made journeys. Letting them also appear
    on class trees, in enemy armies and in loot changes progression and balance for that save.
  - Decide: separate (only Arena, Try it, journeys) / opt-in (a per-save switch) / joins.
  - Default: separate, with a `CrucibleTuning.joins_game` seam off. Unblocks shipping the forges without balance review of player
    content.
- [T3] **D3. Can players make new ways to win or lose** (sheet-ready).
  - What it is: Journeyforge v1 chains existing battles and rules. New win or loss conditions (hold a tile N turns, escort, survive N
    rounds) would be new game rules, and players could make them in Journeyforge and Worldforge.
  - Decide: not yet / a small set the team builds first / yes.
  - Default: not yet; journeys use the scenarios' own objectives, and the objective seam (`Battle.objectives`) is left as is.
    Unblocks Journeyforge v1 with no rule work.
