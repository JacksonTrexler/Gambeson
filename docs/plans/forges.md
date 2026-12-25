# Plan: the Crucible and its forges (w92-forges-plan, 2026-12-23)

The plan the next builder waves follow. Request (verbatim): `docs/agents/answers-2026-12-23-forges.md` (host archives it; the
scratchpad copy is `answers-2026-12-23-forges.md`). Host notes: `forges-context.md`. Base: origin/main + PR #5 (`claude/builders`).

The user's ask, in his words: "in home new option \"Crucible, creates content\" takes player to unlockable (not blocked in dev mode)
forges"; "these double as dev tools to create content, they should function in editor as well as in-game"; "existing unit creator is
rolled into soulforge"; "emphasis on composable atomic and confugurable (damage type, targeting patterns, tile, size / intensity) parts
used to create skills, maps, units"; "use best ui/ux practices power players should be able to use this tool to create custom skills";
"making content should be fun and easy, ui buttons should make satisfying sound, be controller friendly".

Hard requirements, one line each: `docs/plans/forges-requirements.md` (R1..). Read it first.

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
| Species | `Races/*.tres` (`Race`: name, size, options; golem, halfling, human today) | by hand (no tool) | `Catalogue.of(&"Race")` | the doll on its default body | a unit's `race`; facial-hair rule (6.1) | `Race.body` a known body | none; dwarf, elf added (6.1) |
| Body type | `Assets/parts/bodies.json` (small, medium, stout, lanky, large), `body_params.json`, `PrefabDoll.body`, `Util/body.py` | body.py, parts.py rig | the bodies table | the doll refit by seams | a unit's doll; `Race.body` default | known body | none |
| Animation style | figure kinds: pose sheet (`Units/<Name>.tres` from anim.py), `Paperdoll`, `PrefabDoll`, `UvDoll`; `DollLook` resolves states; `Assets/parts/anims.json` | anim.py, paperdoll.py | the four kinds that the unit's art allows | the idle and walk loop | a unit's `doll` or sprite frames | kind has frames for every `unit_states` | none |
| Sprite component + ramp | `Parts/<slot>/*.tres` (`SpritePart`), `Parts/sets/*.tres` (`ArmorSet`), `Dolls/*.tres`, ramps `Assets/parts/ramps.json`, runtime recolor `addons/paperdoll/part_ops.gd:200-250`, body params `body_params.gd` | parts.py, recolor.py, body.py, paperdoll.py | parts by slot, sets, ramps by material | the doll animated (PrefabDoll) on the chosen body | `Item.parts`, `ArmorSet`, a unit's doll | part check is Python + PIL (pixel tones): in-game, picks only from checked parts; new pixel art is editor-only | none |
| Key | not yet: an `Item` with slot `key` (6.2) | item.py | stash Key Items tab | icon | opens a forge's expanded options; Stashkey lifts the stash limit | slot key, a forge tag | 6.2 |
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
| L4 | One-verb Skill.gd flag groups | Trap: Skill.gd:84-85 `lays` (15 reads: AI, Battle, Gist, HUD, Overlay, SkillTerms); Rift: Skill.gd:41 `rifts` (8 reads); Channel: Skill.gd:62-67 (`channel`, `strike_ap`, `strike_cost`, `blast`); grip: Skill.gd:42-43 `grapples`/`drowns` (Battle.gd:6549); cast branch Battle.gd:4187-4215; `Skill.on_tile` Skill.gd:295-296 | behaviours `trap.gd`, `rift.gd`, `channel.gd`, `grip.gd` with the same settings; `_cast_at` asks behaviours (`tile_target()`, a new `cast_at()` hook returning handled); FLAG_CEILING drops by each field | high (cast path, AI): soak digest + ai_sim before/after | w95-verbs-a, w97-verbs-b |
| L5 | Set pieces only inline in one tuning file | `Tuning/setpieces.tres`; `SetPieces.current()` SetPieces.gd:14-18, `known_tags()` 21-28 | `SetPieces/*.tres` (one `SetPiece` each, plus user dir); `pieces` = inline + folder in a fixed order (file name), so the arena digest holds | low-medium | w95-worldforge-tiles |
| L6 | Scenario list is a dict; seven `*_play.tscn` wrappers; role list on entry.tscn | Entry.gd:15; `Scenes/*_play.tscn`; role.py:404 reads `Scenes/entry.tscn` | `Scenario` resource (`Scenarios/*.tres`: name, scene, icon, objective line); Entry lists the folder; role.py check reads the roles list from where Entry gets it | low | w97-scenarios |
| L7 | The unit card is built inside the HUD | HUD.gd:5149 `_info()` | `UnitCard.info_for(unit, viewer, battle)`; HUD calls it; Soulforge shows the real card | medium (HUD) | w98-unitcard |
| L8 | Nothing says which hooks a behaviour fills | Scripts/Behaviour.gd | `Behaviour.hooks()`: its script's methods minus the base's | low | w94-validators |
| L9 | Ui.gd colours repeat theme.tres and differ | Ui.gd:10-16 consts vs theme Muted | read from the theme at load (static vars); 26 `const X := Ui.Y` aliases change | low-medium | w97-ui-colours (optional) |
| L10 | "Known tag" is a grep of the scripts | skill.py:116-126 `known_tags()`; item.py `known()` | `skill.py known-tags` writes `Assets/content/known_tags.json`; `check` fails when stale; the game's validator reads the file (an export has no script text to grep) | low | w94-validators |
| L11 | A map can't be hand-painted data | `Arena.plan()` Arena.gd:66-82 (noise only) | `ArenaSetup.ground: Locale` (rows + key, plus `heights` rows on Locale): `plan()` takes heights from it, `generate()` lays it as SetPieces lays rows | medium (arena digest: unset ground = today) | w96-worldforge-maps |
| L13 | The stash is a flat array scanned linearly | `Game.stash: Array[Item]` (Game.gd:17), 35 reads incl. HUD.gd:1441-1490, 3618-3640, Journal.gd:220-234, Save.gd:37-94, Entry.gd:171, Builds.gd:19-50, GamutsTower.gd:140-213, CharacterSheet, PartyPanel, Ideas | `ItemStore` (6.3): dict by gid + tag index; `Game.stash` becomes one; call sites use its API (`has`, `add`, `take`, `by_tag`, `all`) | medium (HUD, Journal replay) | w96-stash |
| L14 | No beard part and no rule for who may wear one | `PrefabDoll` slots (prefab_doll.gd:16-52), `Paperdoll.SLOTS` (paperdoll.gd:9) | a `beard` part slot on the prefab doll (drawn after head, before helmet) and `Assets/parts/facial_hair.json` (6.1) | low | w97-soul-species |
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
| Undo / redo / rewind / replay (event log) | `ForgeLog` (section 3.1) is the History: `Form` keeps a deep copy of each property; on `edited(prop)` it appends an event (title, values, before, after; typing and drags merge into one). Undo/redo move a cursor; rewind jumps to any event; replay rebuilds from `blank()`. No Godot `UndoRedo` stack beside it. Ctrl+Z, Ctrl+Shift+Z / Ctrl+Y; pad Select+LB / Select+RB; a log list (filterable) jumps | new `Scripts/Builders/ForgeLog.gd`; `Form.gd` | w93-kit-edit |
| Search / filter in every list | `Picker`: a popup with a filter box (type to filter, matches name, id, tags), icon + colour chip per row, recent picks first; replaces `OptionButton` in `Fields.Pick`, `Fields.List` add, tag lists, Start from | new `Scripts/Builders/Picker.gd`; `Fields.gd` | w93-kit-pick (fields), w94-kit-shell (Start from) |
| Keyboard and pad | `Keys`: forge actions registered at run time (`InputMap.add_action` if missing; moving them to project.godot later is one line): save Ctrl+S / Start, try Ctrl+Enter or F5 / X, search Ctrl+F or `/` / Y, undo/redo above, new Ctrl+N, next/prev tab Ctrl+Tab / `ui_tab_prev` `ui_tab_next` (UiFeel's actions, LB RB), next/prev section PgDn PgUp / LT RT, back Esc / B. Focus: visible focus style (UiFeel's focus ring), focus neighbours top->form->preview->bottom, `Pad.watch()` as today | new `Scripts/Builders/Keys.gd`; `Builder.gd` | w93-kit-edit |
| Drafts never lost | `Drafts`: every edit (debounced 0.5 s, T0 `autosave_delay`) writes `user://forge/autosave/<kind>.tres` through a temp file + rename (Save.gd's way); opening a forge resumes it; Save names a draft in `user://forge/drafts/<kind>/`; Try it and Back autosave first. Replaces `Builder.kept` (L12). Old `user://builders` drafts are listed too | new `Scripts/Builders/Drafts.gd`; `Builder.gd`, `Catalogue.gd` (DRAFTS) | w93-kit-edit |
| Try it in one press | as today (X / Ctrl+Enter / the gold button). In the editor: `Drafts` writes `user://forge/try.tres` (the `ArenaSetup`) and `EditorInterface.play_custom_scene(play_scene)`; the arena reads it when `Arena.chosen` is null | `Builder.gd`, `Arena.gd` (2 lines) | w97-editor |
| Live preview | as today, plus kit previews: `PatternView` (a grid, levels shaded, rank slider), `DollView` (PrefabDoll animated), `IconView` (1x, 2x, tinted states), map thumb (`ScenarioBuilder.map_image`) | new files in `Scripts/Builders/` | per forge card |
| Validation as signals | `problems()` returns `Problem {prop, level (bad, warn), word}`: a red or amber mark beside that field, a count badge on Save / Add to game / Try it (disabled while bad > 0); the word shows on hover/focus (two or three words, "Name taken", "No cost"); the status line shows the count and the last action ("Saved") only | `Builder.gd`, `Form.gd` (`mark(prop, level, word)`) | w94-kit-shell |
| No instruction sentences | strip PR #5's: the Add to game tooltip "Write it into the game's own folders", `problems()` sentences ("An active skill needs an AP or Energy cost" -> "No cost"), "Couldn't add it to the game". How-to lives in `docs/help/crucible.md` and one page a forge | `Builder.gd`, `SkillBuilder.gd`; `docs/help/` | w94-kit-shell |
| Expanded options | a builder lists its expanded props (`expanded() -> Array[StringName]`); the form marks them (a key glyph) and greys them unless `Expanded.open(forge)` (6.2); a save whose expanded props differ from their defaults gets `Content.mark_keyed()` | new `Scripts/Forge/Expanded.gd`; `Builder.gd`, `Form.gd` | w94-kit-shell (seam), w96-keys (ownership) |
| Sound | every Button/slider/tab sounds through UiFeel (`Scripts/UiFeel.gd`, wave A: a `node_added` hook; `ui_silent` / `ui_cue` metas): no kit code for clicks. The kit fires its own moments through `Feedback.fire()`: `forge_save`, `forge_try`, `forge_bad` (a field turns red), `forge_good` (the last problem clears), `forge_place` (a tile or pixel painted, throttled). Cues made in the Sound Lab (`Cues/forge_*.tres`), mapped in `Tuning/feedback.tres` | `Builder.gd`, `Cues/forge_*.tres` | w94-kit-shell |
| Tabs | `ForgeShell`: one screen, a tab strip of Builders (LB/RB), one top bar and one bottom bar shared; Start from and Name follow the tab. A forge = a `ForgeShell` scene listing its Builder scripts | new `Scripts/Builders/ForgeShell.gd`, `Scenes/Forges/<forge>.tscn` | w94-kit-shell |
| Jump to a tool and back | a `Cue` field's picker has a Sound Lab jump; an icon field has an Icon tab jump; the shell autosaves, opens the tool, and the tool's Back returns to the same tab and field | `ForgeShell.gd` | w94-kit-shell |
| Pixel art | `PixelCanvas`: 32x32 (or the owner's size), pencil, fill, line, eyedrop, mirror, 1-8x zoom, palette = ramps (`Assets/parts/ramps.json`) + `Tags.color()` of the owner's tags + Ui palette; ForgeLog-backed; saves PNG to the owner's fixed path (`Content.icon_path`) | new `Scripts/Builders/PixelCanvas.gd` | w94-pixel |

### 3.1 ForgeLog: one system for history and recipes (R20-R25)

*Reading (host, adopted): the event log is the History, so undo, redo, rewind, replay and the recipe are one thing.*

| Part | Rule |
|---|---|
| Event | `{t: title, v: [values], p: prop path, b: before, a: after, at: msec}`; values encoded as Journal.encode does (resources by path or gid) |
| Title | from the vocabulary: a pick's atom name ("Curly Hair", "Temple"), else the field's label (`Form.title_of`, "Range", "Body"); a list item by its own name; unique within one resource's log (a second same-kind change reuses the title: it replaces in the recipe) |
| Values | the shown values, short ("Scarlet"; "Stone", "Large"); the raw `a` keeps the exact value |
| Undo / redo | cursor back / forward, writing `b` / `a` through the field's setter; a new edit after undo drops the tail |
| Rewind | set the cursor to any event (the log list) |
| Replay | `blank()`, then each event's `a` in order: equals the saved resource (test) |
| Recipe | the compacted log (last event per title, in first-seen order): `<file>.recipe.json` beside the published file (res:// committed, user:// beside it); the full log stays in `user://forge/logs/<gid>.json` |
| Agents | `Util/god build <kind> --recipe <file>` replays a recipe headless and saves (*reading: lets agents and people work from titles*) |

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
- **Hidden unique id (R26).** `Content.gid(res)`: on first save the kit sets `metadata/gid` (32 hex, `Crypto.generate_random_bytes`, not
  the rules rng) on a resource, or as node metadata on a unit scene's root. Never shown. The Stash, logs and recipes key on it.
  `item.py` check's unknown-field rule allows `metadata/*`.
- **Keyed (R27).** `Content.mark_keyed(res)` sets `metadata/keyed = true`; read by a later sharing rule only.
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
| **Soulforge** | Unit (PR #5's UnitBuilder: stats, slots, gear, AI), Persona (Bio form: temper, also, adjectives, properties, grudges, fancies, favours, text; the persona line as a foe reads it), Look (species, body type, animation style, a part per slot from `Parts/`, facial hair by 6.1's rule, ramps per material via part_ops; or a sprite PNG), Starter (Entry's creation: side, class, name, look, persona; level by Entry's rule; stats locked) | Bio pieces, properties, parts, ramps, roles, factions | the unit on your side vs foes | new body types, new part art in-game (editor: parts.py) |
| **Journeyforge** | Journey (an ordered list of steps: scenario, arena, map or dungeon; party size, start level, carried modifiers tags; rules from existing objectives only), Scenario (L6: name, scene or arena, icon, objective line) | scenarios, arenas, maps, dungeons, factions, armies, loot | plays step 1, Venture on runs the next | new win or loss conditions (D3) |
| **Allforge** | Item (Item form by slot: armor, weapon, trinket, consumable; effects, lent skills, emblem), Appearance (the parts it shows: `Item.parts`, an `ArmorSet`, ramps; previewed on a doll wearing it), Icon (PixelCanvas) | items, effects, skills, parts, ramps, armor sets | a unit wearing it vs foes | loot tables in-game (D2) |

### 6.1 Soulforge atoms: species, body, animation style, facial hair (R44-R53)

*Coordinator, 2026-12-23: PR 8 (`modular-units`) owns figure rendering, rigs, body-type transforms, animation and the Tavern dresser. Forge cards own the Race data, beard rules, Tonic and key gates, and a Look tab that hosts the Tavern's dresser (R62-R66).*

| Atom | Source | Pick | Rule |
|---|---|---|---|
| Species | `Races/*.tres`; new `Races/dwarf.tres`, `Races/elf.tres` (the user's words: no ` ??`); `Race` gains `body` (default body type) and `beards` (facial hair default, see table) | Picker with the doll on its default body | dwarf: size 3 (medium), body `stout`, regular head (R48) |
| Body type | `bodies.json` | small, medium, stout, lanky, large | stout is shared by humans and dwarves (R47); species gives the default, any body is pickable |
| Animation style | the figure kinds | pose sheet, prefab doll, UV doll (only kinds with frames for this art) | a kind without a frame for every `unit_states` is greyed |
| Facial hair | `beard` slot (L14); `Assets/parts/facial_hair.json` | parts tagged beard | the table below; else needs the unit's `beard` tag (the Fibrous Tonic) or an expanded option (Soulkey, debug) |

`facial_hair.json` (species x presentation; presentation = sprite tag `masculine` / `femme` / `neutral`):

| Species | masculine | femme | neutral |
|---|---|---|---|
| dwarf | free | free (R49) | free |
| human | free | unlock | unlock |
| halfling | unlock (R50) | unlock | unlock |
| elf | unlock (R50) | unlock | unlock |
| golem, other | unlock | unlock | unlock |

*Human femme/neutral rows are readings (the user named dwarves, halflings, elves); a data edit changes them.* "Unlock" means the
unit `has_tag(&"beard")` (from `Properties/bearded.tres`, tags `[beard]`, put on by the Tonic) or `Expanded.open(&"soulforge")`.

### 6.2 Keys and expanded options (R32-R38, R54)

| Item (all through `Util/item.py`) | Name | Slot | Rarity | Tags | Does |
|---|---|---|---|---|---|
| `soulkey` | Soulkey (user) | key | legendary | key, soulforge | opens Soulforge's expanded options |
| `skillkey` | Skillkey ?? | key | legendary | key, skillforge | Skillforge's |
| `worldkey` | Worldkey ?? | key | legendary | key, worldforge | Worldforge's |
| `journeykey` | Journeykey ?? | key | legendary | key, journeyforge | Journeyforge's |
| `allkey` | Allkey ?? | key | legendary | key, allforge | Allforge's |
| `stashkey` | Stashkey (user) | key | legendary | key, stash | lifts `StashTuning.limit` for gameplay items |
| `fibrous_tonic` | Fibrous Tonic (user) | consumable | uncommon | (none new) | `instils = Properties/bearded.tres` on the unit it's used on; used up |

- `Item.slot` gains `key` (Item.gd:8 enum; item.py reads the enum). A key is never consumed, never worn, and only lives in Key Items.
- Book group gains `instils: Property` (Item.gd, Book group: *T1, an Item field, not Skill.gd*); item.py's book rule becomes "book
  fields need a consumable, and `book` unless it only instils". Used from the Stash or the Party screen on a roster entry (its `bio`),
  so no Battle edit.
- Tags `key`, `soulforge`, `skillforge`, `worldforge`, `journeyforge`, `allforge`, `stash`, `beard` through `mechanic.py tag` (user's
  words: `--human`).
- `Expanded.open(forge) -> bool`: `OS.is_debug_build()` or `Game.stash.by_tag(&"key")` holds an item tagged `forge`. Expanded options
  by forge (v1, each a builder's `expanded()`): Soulforge: free stats and level, facial hair past the table, any body for a species;
  Skillforge: hand price, knobs, `ai`; Worldforge: map size past `ArenaTuning` caps; Journeyforge: start level past 1; Allforge:
  rarity legendary+, rank past 3. *Readings; T0/T1 to change.*
- Loot: the Tonic joins the existing humanoid loot tables at an uncommon weight (`Loot/` tables of humanoid units, weight a T0 knob):
  the user's "uncommon drop". Where keys drop is beyond his words: D4.

### 6.3 Stash (R39-R43)

*Coordinator, 2026-12-23: the Stash is built by a cloud session that lands through the coordinator, not a forge wave (R67). This section is its spec.*

- Home's fourth feature (a FEATURES row, L1), opening `Scenes/Stash.tscn` (`Scripts/StashPanel.gd`): tabs Gear (weapon, armor,
  trinket), Consumables, Quest Items (tag `quest`), Key Items (slot key only); search box and tag chips filter; sort by rarity, slot,
  rank, newest. Pad: LB/RB tabs (`ui_tab_*`), A use or equip on a roster unit, Y filter.
- `ItemStore` (`Scripts/ItemStore.gd`, L13): `_by_gid: Dictionary` (gid -> Item), `_by_tag: Dictionary` (tag -> {gid: true}),
  `_by_slot`; `add`, `take`, `has`, `get_gid`, `by_tag`, `by_slot`, `all`, `count_gameplay`. An item copy without a gid gets one on
  `add`. O(1) add/take/has; a tag filter is the tag's set.
- Limit: `StashTuning.limit` (T0, start 200 gameplay items); keys, quest items and consumables don't count; a Stashkey lifts it.
  Over the limit a drop waits on the victory screen (no new rule: today's overflow path).
- Save: `Save.pack()` writes the store as today's list plus each `gid`; an old save's items get gids on load (additive).

**Entry rolls into Soulforge** *(host reading, T1)*: Entry's New game opens Soulforge's Starter tab; Begin (its primary) runs
`Entry.recruit()` and `_enter()` as today. Entry keeps Continue, Party, Home, Settings. The role list Entry showed becomes the
Starter tab's class picker (same `Role` list, from L6's data so role.py's check follows).

**Sound Lab** (w92-sound-lab, `./gsound`): stays its own scene and command; joins as a hub tile and as the target of a `Cue` field's
jump (section 3). Its accept/reject review list is reached from the hub. Its exported `Cue` `.tres` files are atoms every forge picks
(`Catalogue.DIRS` gets `&"Cue"`). *Host reading: a tool inside the Crucible, not a sixth forge (the user named five).*

**UI sound and controller hook** (UiFeel, `Scripts/UiFeel.gd`, wave A): forges add no per-button sound code; the theme-wide listener covers them. The kit
adds only its own moments (section 3, Sound). Focus style and `ui_*` actions come from that card; the kit's `Keys` adds forge actions
at run time.

---

## 7. Build order

Rules: siblings in a wave never share a file; at most one card a wave edits Battle.gd, HUD.gd, Unit.gd or AI.gd (marked **bold**);
each card reads `forges-requirements.md` first, keeps `docs/plans/<branch>.md` (dense requirement lines as it learns them: R60),
runs the tool `check`s it touched + `skill.py check`, the full suite at 0 new failures, `ui_check.sh` before and after any visible
change. Models per `.claude/skills/coordinate/SKILL.md`. Wave A (landing now: PR #5 + fixes, UiFeel, Sound Lab) comes first.

### Wave 1 (w93): starts when wave A lands

| Branch | Model | Owns | Builds | Acceptance | Needs | vs first cut |
|---|---|---|---|---|---|---|
| w93-kit-edit | sonnet / high | `Scripts/Builders/Builder.gd`, `Form.gd`; new `ForgeLog.gd`, `Drafts.gd`, `Keys.gd`; new `Tests/forge_kit_test.gd` | 3.1 ForgeLog (history = event log, titles, rewind, replay, recipe sidecar), drafts + autosave (L12), keys and pad (`ui_tab_*`) | test: edit, undo, redo, rewind restore values; replaying a log from blank equals the saved resource; titles unique per resource; autosave survives a scene reload; Try-it round trip resumes. Shots of `./gskill` at 8 sizes | wave A | **changed** (ForgeLog replaces History) |
| w93-kit-pick | sonnet / high | `Fields.gd`, `Catalogue.gd`; new `Picker.gd`; `Tests/builders_test.gd` | Picker with filter in Pick, List add, tags | test: filtering by name, id and tag; a pick writes the field. Shots of an open Picker | wave A | unchanged |
| w93-content | opus / medium | new `Scripts/Content.gd`; `Save.gd`, `Skill.gd` (by_id, icon), `Item.gd` (icon), `Army.gd`, `ArenaSetup.gd` (DIRS), **`Unit.gd`** (4465, 4547-4552); `Util/item.py` (allow `metadata/*`); new `Tests/content_test.gd` | 4.1 (L2), script-safety scan, `gid()` and `mark_keyed()` (R26-R28) | test: a player skill on a roster bar round-trips through `Save`; a player unit is in `Army.scenes()`; its icon is found; an embedded-GDScript file is refused; an old save loads unchanged; a gid is set once and survives save/load; `item.py check` ok | wave A | **changed** (+ gid, Keyed) |
| w93-pattern | opus / medium | new `Scripts/Pattern.gd`, `Scripts/Builders/PatternView.gd`; `Behaviours/layer.gd`, `zone.gd`, `cone.gd`, `fireball.gd`, `flamewall.gd`; `Scripts/Blast.gd`; the 2 skills using layer; new `Tests/pattern_test.gd` + fixture | 2.1 (L3); no Battle edit | footprint fixture equal before/after, ranks I-V; `soak` digest unchanged | wave A | unchanged |

### Wave 2 (w94)

| Branch | Model | Owns | Builds | Acceptance | Needs |
|---|---|---|---|---|---|
| w94-crucible | sonnet / high | `Scripts/Home.gd` (L1 FEATURES), `Scenes/home.tscn` if needed; new `Scripts/Forges/Crucible.gd`, `Scenes/Forges/crucible.tscn`, `Scripts/CrucibleTuning.gd`, `Tuning/crucible.tres`, `gforge`; `Util/god`, `Util/god.ps1`; the Sound Lab's audition buttons (Play, As UI, As hit, As cue) get `ui_silent` (its scene/script under `Scenes/SoundLab/`, `Scripts/SoundLab/`); `docs/help/crucible.md`; new `Tests/crucible_test.gd` | section 5 | test: the Crucible cell opens the hub; a locked gate dims its tile in release, not debug; B returns to the Crucible cell; audition presses fire no UI cue. Shots: Home and hub at 8 sizes | w93 |
| w94-kit-shell | sonnet / high | `Builder.gd`, `Form.gd` (marks, expanded marks), `SkillBuilder.gd` (sentences out); new `ForgeShell.gd`, `Scripts/Forge/Expanded.gd` (seam: debug only, key check stubbed), `Cues/forge_*.tres`, `Tuning/feedback.tres` rows | section 3: tabs, Start from -> Picker, Problem marks, expanded-option gate and Keyed on save, sounds, tool jump | test: a bad field marks itself and disables Try it; an expanded prop is greyed in release and open in debug; a save with an expanded prop off its default is Keyed. Sentence grep clean. Shots | w93-kit-edit, w93-kit-pick, w93-content |
| w94-validators | opus / medium | new `Scripts/Forge/ContentCheck.gd`, `Util/forge_check.gd`, `Util/parity.sh`, `Assets/content/known_tags.json`; `Util/skill.py` (known-tags + stale check); `Scripts/Behaviour.gd` (`hooks()`, L8); new `Tests/content_check_test.gd` | 4.3, L10, L8 | shipped content: 0 problems; each parity row caught by both; `skill.py check` ok | w93-content |
| w94-pixel | sonnet / high | new `Scripts/Builders/PixelCanvas.gd`, `IconView.gd`, `IconBuilder.gd`; new `Tests/pixel_test.gd` | PixelCanvas + an Icon tab any forge mounts, edits logged through ForgeLog ("Pixel" events merged per stroke) | test: paint, fill, undo; PNG at the owner's path (user and res). Shots | w93-kit-edit, w93-content |

### Wave 3 (w95)

| Branch | Model | Owns | Builds | Acceptance | Needs |
|---|---|---|---|---|---|
| w95-skillforge | sonnet / high | `SkillBuilder.gd`, new `EffectBuilder.gd`, `Scenes/Forges/skillforge.tscn`, `Catalogue.gd` (DIRS from Content, Cue line), `gskill`; `docs/help/skillforge.md` | Skillforge v1 | test: a skill from tags + a Pattern behaviour + a status publishes to user://, passes ContentCheck, lands in Try it, and its recipe replays to the same skill. Shots | w94-kit-shell, w94-validators, w93-pattern, w94-pixel |
| w95-worldforge-tiles | sonnet / high | `Scripts/SetPieces.gd`, `Tuning/setpieces.tres`, new `SetPieces/*.tres` (L5); new `TerrainBuilder.gd`, `SetPieceBuilder.gd`, `Scenes/Forges/worldforge.tscn`; `docs/help/worldforge.md` | Tile and Set piece tabs | arena digest per `Arenas/` preset unchanged after L5; a painted piece saves and is laid by its tag ("Temple": "Stone", "Large" style events). Shots | w94-kit-shell, w94-pixel |
| w95-soulforge | sonnet / high | `UnitBuilder.gd`, new `PersonaBuilder.gd`, `LookBuilder.gd`, `Scenes/Forges/soulforge.tscn`, `gunit`; `docs/help/soulforge.md` | Unit and Persona tabs first (stats, skills, bio, persona, event log, key gates); the Look tab hosts PR 8's Tavern dresser once PR 8 is on main, else a thin tab over an interface (body type by name, facial hair allowed?) with no second appearance editor (R62-R65) | test: a unit with a persona publishes, passes ContentCheck, joins `Army.scenes()` (written as an `instance=` of unit.tscn, R68); its recipe replays to the same unit. Shots | w94-kit-shell, w94-validators |
| w95-verbs-a | opus / medium | **`Battle.gd`** (4187-4215), `AI.gd`, `HUD.gd`, `Overlay.gd`, `Gist.gd`, `SkillTerms.gd` reads of `lays`/`rifts`; `Skill.gd`; `Scripts/Behaviour.gd` (`cast_at()` hook); new `Behaviours/trap.gd`, `rift.gd`; the skills that set them; `Util/skill.py` FLAG_CEILING | L4 part 1 | soak digest and `ai_sim` unchanged; sweep green; ceiling -2 | w94-validators |

### Wave 4 (w96)

| Branch | Model | Owns | Builds | Acceptance | Needs |
|---|---|---|---|---|---|
| w96-worldforge-maps | sonnet / high | `Scripts/Arena.gd`, `ArenaSetup.gd`, `Locale.gd` (`heights`), `ScenarioBuilder.gd` (the Map tab) | L11 + Map tab | arena digest unchanged with no ground; a painted map plays with its ground. Shots | w95-worldforge-tiles |
| w96-allforge | sonnet / high | new `ItemBuilder.gd`, `AppearanceBuilder.gd`, `Scenes/Forges/allforge.tscn`; `docs/help/allforge.md` | Allforge v1 | an armor item with parts and ramps publishes; a unit wears it in Try it. Shots | w95-soulforge, w94-pixel |
| w96-keys | sonnet / high | `Scripts/Item.gd` (slot `key`, Book `instils`), `Util/item.py` (book rule), new `Items/soulkey, skillkey, worldkey, journeykey, allkey, stashkey, fibrous_tonic.tres` + icons (item.py), `Properties/bearded.tres` and tags `key`, forge ids, `stash`, `beard` (mechanic.py: `Scripts/Glossary.gd`, `Tags.gd`), humanoid `Loot/*.tres` (Tonic only), `Scripts/Forge/Expanded.gd` (key ownership); new `Tests/keys_test.gd` | 6.2 | test: owning a forge's key opens its expanded options in release; a key is never consumed; the Tonic gives one unit `beard` and is used up; `item.py`, `mechanic.py`, `skill.py check` ok | w94-kit-shell |
| ~~w96-stash~~ | cloud | *Moved to a cloud session that lands through the coordinator (R67): `ItemStore`, `StashPanel`, `Scenes/Stash.tscn`, `StashTuning`, the Stash row of `Home.features()`, and the Game, Save, Journal and HUD stash reads. Forge cards stay out of those files.* | 6.3 (L13) | (theirs) | w93-content, w94-crucible on main |

### Wave 5 (w97)

| Branch | Model | Owns | Builds | Acceptance | Needs |
|---|---|---|---|---|---|
| w97-scenarios | sonnet / medium | new `Scripts/Scenario.gd`, `Scenarios/*.tres`; `Scripts/Entry.gd` (list), `Scenes/entry.tscn`; `Util/role.py` (check reads the role list's new home); the identical `*_play.tscn` -> one `play.tscn` taking a map | L6 | same scenarios in the same order; role.py check ok; each scenario opens (smoke) | w96-stash (Entry.gd) |
| w97-soul-species | sonnet / high | `Scripts/Race.gd` (body type by name, `beards` rule), new `Races/dwarf.tres`, `Races/elf.tres`, `Races/*.tres` (defaults); new `Assets/parts/facial_hair.json`; `LookBuilder.gd` (species, body, animation style, facial hair pickers over PR 8's figure system); `addons/paperdoll/prefab_doll.gd` only if PR 8 hasn't landed, and minimal (R63-R65). Never PR 8's files (R64) | 6.1 | test: a femme dwarf takes a beard with no unlock; a halfling can't until it has `beard` or the Soulkey; a dwarf defaults to stout, medium; a style without frames is greyed. Shots | w95-soulforge, w96-keys, PR 8 if landed |
| w97-editor | sonnet / high | new `addons/forges/`, `project.godot` (enable line), `Builder.gd` (editor save, `play_custom_scene`), `Arena.gd` (`user://forge/try.tres`), `SkillBuilder.gd` (Learned by), `Util/skill.py` (`wire`), `Util/god` (`build --recipe`) | 4.2, 3.1 agent replay | plugin opens in an editor smoke run; a skill added in the editor passes `skill.py check` with Roles touched only by `skill.py wire`; `god build skill --recipe` rebuilds a skill | w95-skillforge, w94-validators |
| w97-verbs-b | opus / medium | **`Battle.gd`**, `AI.gd`, `HUD.gd`, `Unit.gd`, `Exhaustion.gd`, `Situation.gd` reads of `channel`/`strike_*`/`blast`/`grapples`/`drowns`; `Skill.gd`; new `Behaviours/channel.gd`, `grip.gd` | L4 part 2 | as verbs-a; ceiling -6 | w95-verbs-a |

### Wave 6 (w98)

| Branch | Model | Owns | Builds | Acceptance | Needs |
|---|---|---|---|---|---|
| w98-journeyforge | opus / medium | new `Scripts/Journey.gd`, `JourneyBuilder.gd`, `ScenarioTab.gd`, `Scenes/Forges/journeyforge.tscn`; `Scripts/Home.gd` (Venture on runs the active journey's next step); `docs/help/journeyforge.md` | Journeyforge v1 | a two-step journey plays step 1, then Venture on goes to step 2. Shots | w97-scenarios, w96-worldforge-maps |
| w98-entry-soulforge | sonnet / high | `Scripts/Entry.gd`, `Scenes/entry.tscn`, new `StarterBuilder.gd` | Starter tab; New game opens it | a new game from Starter gives the same `Game` state as Entry's Play (table over class and side). Shots | w97-soul-species, w97-scenarios |
| w98-unitcard | sonnet / high | **`HUD.gd`** (5149 `_info`), `Scripts/UnitCard.gd` | L7 | card text identical in battle for every unit of a busy fight; Soulforge shows it | w95-soulforge |

Optional, any wave with a free slot and no file clash: ui-colours (L9, sonnet / medium, `Ui.gd` + the alias sites).
After wave 6: the Python checks delegate semantic rules to `forge_check.gd` (4.3, later).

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
- [T1] Forge actions are registered at run time by `Keys.gd`, not in project.godot; tab switching uses UiFeel's `ui_tab_prev`/`ui_tab_next`.
- [T1] *The event log is the History (host reading, adopted): `ForgeLog` replaces the planned `History.gd` over Godot's UndoRedo; undo,
  redo, rewind, replay and recipes are one system.*
- [T1] Event titles come from atom names and field labels, unique per resource; the compacted log is a `<file>.recipe.json` sidecar
  (committed for res:// content), the full log in `user://forge/logs/<gid>.json`.
- [T1] Hidden unique id and Keyed live in resource metadata (`metadata/gid`, `metadata/keyed`), no Skill.gd or Item.gd field (the user
  asked for the id; the field route would be the T3 one, so it isn't taken).
- [T1] Keys are items with a new `key` slot (Item.gd enum), tagged `key` + the forge's id; one gate `Expanded.open(forge)`.
- [T1] The Fibrous Tonic instils a property (`Properties/bearded.tres`, tag `beard`) through a new Book-group field `instils`; used up;
  used out of battle (Stash/Party). *"halflingnot male" read as "halflings, and units that aren't male".*
- [T1] Facial hair is `Assets/parts/facial_hair.json` (species x presentation); presentation = the sprite tags masculine/femme/neutral.
- [T1] Species = `Race`; `Race` gains `body` and `beards`; dwarf and elf added as Races (the user's words, no ` ??`).
- [T1] *Animation style = the figure kind (pose sheet, prefab doll, UV doll).*
- [T1] `Game.stash` becomes an `ItemStore` (dict by gid + tag index); save stays a list plus gids (additive).
- [T1] The Tonic drops from existing humanoid loot tables at an uncommon weight (the user's "uncommon drop").
- [T2][taste] Key names Skillkey ??, Worldkey ??, Journeykey ??, Allkey ??; all keys legendary; Stash tab names Gear ??, Consumables ??
  beside the user's Key Items and Quest Items.
- [T0] `StashTuning.limit` 200; Tonic loot weight = the tables' uncommon weight; event merge window 0.6 s.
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
- [T3] **D4. Where do the keys come from** (sheet-ready).
  - What it is: the Soulkey is a legendary item, and every forge and the Stash get a key. Putting them in loot tables or rewards changes
    what players can find, and when they get forge powers.
  - Decide: drops (rare legendary drops in dungeon prize tables) / rewards (one per finished dungeon or milestone) / shop / not yet.
  - Default: not yet. The keys exist (debug builds and tests can grant them); no loot table lists them until answered. Unblocks the gate
    and Stash work with no change to loot.
- [T3] **D3. Can players make new ways to win or lose** (sheet-ready).
  - What it is: Journeyforge v1 chains existing battles and rules. New win or loss conditions (hold a tile N turns, escort, survive N
    rounds) would be new game rules, and players could make them in Journeyforge and Worldforge.
  - Decide: not yet / a small set the team builds first / yes.
  - Default: not yet; journeys use the scenarios' own objectives, and the objective seam (`Battle.objectives`) is left as is.
    Unblocks Journeyforge v1 with no rule work.
