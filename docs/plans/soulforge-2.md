# Soulforge 2: the one unit editor, one verb layer for people and agents (spec; branch spec-soulforge-2)

The user, 2026-12-27: "soulforge is high priority". The user, 2026-12-27: "agents should be able to use similarly to humans: use hooks that both
ui editor humans and agents can call similarly under same though process (want this tile to be green wet and glowy, apply poison effect on
turn end etc.)". Base: origin/main 31d6aa57 (PR 8, 15, 16 on main). Builds toward PR 17 (`folk-tome`) and PR 18 (`folk-runtime`: live tree by
default, any item in either hand by tags, part tags), both open. A plan, not code.

## Hard requirements (one line each; R ids from forges-requirements.md)
- R6 Soulforge edits unit, persona, bio, appearance; "existing unit creator is rolled into soulforge" (Entry's starter creation, PR 5's UnitBuilder, *the Tavern's dresser*).
- R9 in-game saves to `user://content/units`, editor/source run to `res://Scenes` under unit.py rules; R68 a unit scene is an `instance=` of unit.tscn.
- R20-R25 every edit is one titled event in the one `ForgeLog`; a recipe replays from blank to the same unit.
- R32/R36 expanded options open only in debug or with the Soulkey (`Expanded.open(&"soulforge")`); R27 a save that used one is Keyed.
- R44 pick animation style; R45 body type; R46 species; R47 stout shared by humans and dwarves; R48 dwarf = medium, regular head.
- R49 femme dwarves take facial hair free; R50 halflings, elves need an unlock; R51 facial hair is a table read through the `beard` tag.
- R62/R63 never a second appearance editor; Soulforge hosts the Tavern's dresser. R77 `LookSeam.mounts` is the mount point.
- R79 one card rolls the Tavern and Entry's starter creation into Soulforge together (PR 8 is on main, so this is now due).
- R18/R19 no instruction sentences; problems as marks plus a count. R16 pad friendly.
- *New, from the 12-27 message: one intent-level verb layer (`SoulOps`) that the UI calls and agents call through a recipe/CLI; same words, same gates, same events; the UI is a thin skin.*
- *Parallel shape with the sibling spec's `TileOps`/`WorldOps` (spec-tileparts): one shared base `Ops`, one line grammar, one event shape.*
- *Hands off in waves 1-2 (the cloud Duet edits them): folk renderers `addons/paperdoll/folk_*.gd`, `uv_*.gd`, `Scripts/Tavern.gd`, `Scripts/Bioforge*.gd`, `Scripts/FolkBuildUi.gd`, `Assets/rigs/folk.d/`, `Assets/uv/`. Read and call them; never edit. Stay out of tiles/maps (sibling spec).*

## 1. Where things stand (main 31d6aa57)

**Soulforge** (`Scenes/Forges/soulforge.tscn` = `ForgeShell`, forge `soulforge`, tabs Unit, Persona, Look; w95, w97):
- Unit tab (`UnitBuilder.gd`, 406 lines): who, stats, skills, gear, AI; `lead()` holds the unit (a `blank_unit.tscn` instance, never in the tree), the autosave, Start from, Save, Add to game, Try it; `EXPANDED` stats/level behind the lock; `_keyed()` vs `_base`; `write_scene()` keeps `instance=`.
- Persona tab (`PersonaBuilder.gd`): the Bio form under path `bio/` (temper, also, adjectives, properties, grudges, fancies, favours, text, prefers, spec, divinity, clout) and the persona line as a foe reads it.
- Look tab (`LookBuilder.gd` + `LookSeam.gd`): sprite file, doll, vibe, aura; a Figure card of chips: Species (Race), Body (only on a doll the unit owns; bodies.json, expanded), Animation (pose sheet / prefab doll / UV doll: the *figure kind*, not folk's motion style), Facial hair (the `beard` tag, gated by `facial_hair.json` + `beard` tag + Soulkey). Preview = one still frame (`sprite_of`). `LookSeam.mounts` is empty. Help says "Dressing the figure is the Tavern's work".
- Recipes: `ForgeLog` events `{t, v, p, b, a, at}`, written by `Form.note()`/`Form.atom()`; `ForgeLog.apply_recipe` writes paths; `Util/god build unit --recipe f` (`Util/recipe.gd`) replays and adds headless (R80). A recipe is path + encoded value: exact, but not words an agent would think in.

**Tavern** (`Scripts/Tavern.gd`, 987 lines, Home row `Home.TAVERN` (-5,-3)): dresses a *roster entry's* `figure` (a `UvDoll` dict that `Unit.from_dict` puts on the unit every battle). Slot list, a grid per slot (`UvCatalog.options`), hair/beard made for the face (`hair_spec`, `beard_spec`), garb hat/robe with their choices (`FolkGarb`), colours (ramps, wheel, hex into `dye`/`colors`), Kin row (`FolkBuildUi.species_picker` + build boxes), Moves (folk style), presets (`Tavern.presets()`), animation buttons, live preview (`doll.images_of`; on PR 18 `FolkTree.play`), Save look (roster + `Save.save()`), dev Save doll file. All in one `_build()`; its doll mutators are private statics (`Tavern._put`, `_put_spec`, `_put_garb`). No event log, no undo, no gates.

**Bioforge** (`Scripts/Bioforge.gd` + `BioforgeBody`, `BioforgeFace`; Crucible row, debug only): poses and animates folk styles frame by frame, saves into `folk.d/50-bioforge.json`, paints armour texels, exports sheets. A dev tool over *styles and pieces*, not over one unit. Shares `FolkBuildUi` with the Tavern (the one shared-control precedent).

**Entry** (`Scripts/Entry.gd`): side, class (`roles`), scenario, name, level; `_play()` writes `Game.starter/hero/outfit/level` and a roster of `recruit()` dicts (one per class), then `_enter()`. No look, species or persona.

**Folk system now** (`docs/folk/*.md`): a `UvDoll` on the folk rig carries `figure`, `body` (small, stout, medium, tall, large), `style` (empty = its class's via `UvFolk.style_for(role_id)`, read in `DollLook.dressed`), `species` (folk.json: human, dwarf, elf, halfling, orc), `build` (arm_w … posture), `pieces`, `dye`/`colors`, `garb`, `hair_spec`, `beard_spec`, `modifiers`, `material_tags`. PR 18 adds: live tree by default (`FolkRuntime.live()`), `weapon`/`offhand` take any catalogue item by tags (`FolkItems.options/in_hand/fits/tags`), `part_tags` with inheritance, `fast_motion`/`after_image`, saves `path#hand=…`.

**Gaps vs requirements**
| Req | Gap |
|---|---|
| R6, R62, R79 | Look tab can't dress a folk figure; Tavern and Entry are separate editors; no roster-entry editing in Soulforge |
| R44 | "Animation" picks figure kind; folk *style* (steady, nimble, heavy, class styles) isn't offered; class default not shown |
| R45, R47 | body only on a doll the unit owns; bodies.json says `lanky`, folk says `tall` (R83 mapping undone) |
| R46 | Race and folk `species` are two words for one pick; picking Dwarf doesn't set the doll's species |
| R49-R51 | beard tag set, but nothing draws it on a folk figure (folk has `beard_spec`/beard slot) |
| R50 | no species gate at all (halfling, elf pickable freely) |
| R32 | gate exists for stats/body/beard only |
| preview | one still frame, not the unit's real animations |
| agents | recipes are paths and encoded values; no word-level verbs, no gate when an agent replays |

## 2. The design

### 2.1 Verbs first: `Ops` and `SoulOps` (the core)

One layer of intent verbs is the only way anything changes a unit in Soulforge. The UI calls verbs; a recipe line calls verbs; an agent's CLI calls verbs. Same words, same gates, same events, same undo.

**Shared base `Ops`** (`Scripts/Forge/Ops.gd`, `class_name Ops`, RefCounted; shared with the sibling's `TileOps`/`WorldOps`, *whichever card lands first writes it to this contract, the other extends it*):
```
class_name Ops
# A verb: a word, its argument words, what it does to a target, recorded as one ForgeLog event.
static func verbs() -> Dictionary                      # override: {&"species": {args = ["species"], title = "Species", gate = &"", doc = "<6 words>"}}
static func run(target: Object, log: ForgeLog, verb: StringName, words: Array) -> Dictionary
    # -> {ok: bool, why: StringName (&"" | &"unknown" | &"locked" | &"bad_word" | &"no_room"), events: Array[Dictionary]}
static func say(target: Object, log: ForgeLog, line: String) -> Dictionary    # "species dwarf", "tint hair scarlet", "hold off orb"
static func say_all(target: Object, log: ForgeLog, lines: PackedStringArray) -> Array[Dictionary]
static func words_for(verb: StringName, arg: int, target: Object) -> PackedStringArray  # what a word may be here (the UI's chips, an agent's help)
static func can(target: Object, verb: StringName, words: Array) -> StringName  # the gate alone (&"" open): greys a chip with a Form.Lock
```
- **Event shape:** `ForgeLog.record()` as today, plus two keys on the event: `verb` (StringName) and `w` (the words as said). Path `p`, before `b`, after `a` stay, so undo/redo/rewind/replay are unchanged and exact. One verb may write several paths; it records them as one event group via one new kit seam `ForgeLog.group(title, verb, words, writes: Array[[path, before, after]])` (one undo step, one recipe line).
- **Recipe:** `recipe_text()` writes `say` per event when `verb` is set (`{"t": "Species", "say": "species dwarf", "p": ..., "a": ...}`); `apply_recipe` runs `say` through the verb when present (gates checked), else writes the path (old recipes and plain Form fields still replay). A hand-written words recipe is just `{"kind": "unit", "say": ["class cleric", "species dwarf", "tint robe crimson"]}`.
- **Words resolve through existing tables, never new lists:** species through `Races/*.tres` file ids and names (then folk.json species); body through bodies.json with `lanky`↔`tall` mapped at the seam (R83); style through folk.json `styles` titles and `class`; pieces through `UvCatalog.options(rig, slot)` by file stem, shown name or tag; items in hand through `FolkItems.options` and its tags (PR 18: "focus", "staff", "orb"); colours through `PartData.ramp_names(material)` or `#rrggbb`; skills through `Content.find(&"skill", word)`; tempers through `Bio.BEHAVIOURS`; adjectives, properties through `Properties/` and the Glossary. One word that matches nothing returns `why = &"unknown"` with `words_for()` as the menu; never a sentence (R18).
- **Gates are the verbs', not the UI's:** `can()` reads `LookSeam` (facial hair table, species unlocks, settable body), `Expanded.open(&"soulforge")` for expanded verbs (stat, level, any body, past-table beard), and Keyed marks via `UnitBuilder._keyed()`. An agent replaying a recipe in a release build hits the same locks a player does; `--agent` in a source run is a debug build, so it's open, exactly as for a person in the editor.

**`SoulOps`** (`Scripts/Forge/SoulOps.gd`, `class_name SoulOps extends Ops`), verbs over existing fields only (no new Unit/Skill fields):

| Verb (line) | Writes | Gate | Wave |
|---|---|---|---|
| `name <words>`, `epithet <words>` | `nick`, `title` | | 1 |
| `side <faction>`, `class <role>` | `faction`, `role` | | 1 |
| `species <race>` | `race` and, on a folk doll, `doll/species` + `doll/body` (the species' default) | species unlock (2.4) | 1 |
| `body <small/stout/medium/tall/large>` | `doll/body` | expanded unless it's the species' default (w97 rule) | 1 |
| `figure folk [preset]` | gives the unit its own folk `UvDoll` (base or a preset from `Tavern.presets()`) | | 1 |
| `style <class/steady/nimble/heavy/cleric/...>` | `doll/style` (`class` clears it: `DollLook` then uses `UvFolk.style_for`) | | 1 |
| `build <arms/legs/torso/posture...> <n>` | `doll/build` (`FolkBuildUi.KEYS` ranges, read-only use) | | 1 |
| `tint <material> <ramp/#hex/own>` | `doll/dye` (and `doll/colors` for a hex) | | 1 |
| `beard <none/stubble/short/long/flowing>` | `tags` (`beard`) and `doll/beard_spec` | facial hair table (R49-R51) | 1 |
| `wear <slot> <piece/none>` | `doll/pieces` | | 2 |
| `hair <straight/long/curly/coily/wild> [ramp]` | `doll/hair_spec` | | 2 |
| `garb <hat/robe> <sample/none> [key value]` | `doll/garb` | | 2 |
| `hold <main/off> <item/none>` | `doll/pieces` via `FolkItems.in_hand` (PR 18) | `FolkItems.fits` (two-hander rule) | 2 |
| `learn <skill> [rank]`, `forget <skill>` | `learned` | rank past cap: expanded | 2 |
| `stat <str/dex/...> <n>`, `level <n>`, `hp <n>` | stats | expanded (R32) | 2 |
| `temper <behaviour>`, `also <behaviour>` | `bio/behaviour`, `bio/also` (gives a bio first, one event as today) | | 2 |
| `adjective <word>`, `property <id>`, `clout <faction> <n>`, `grudge/fancy <tag>` | `bio/...` | | 2 |
| `look <png>`, `vibe <word>`, `aura <-2..2>` | `look`, `vibe`, `aura` | | 2 |

Doll mutators: wave 1-2 call the Duet's public setters when they exist (ask A2); until then one private shim `SoulOps._folk_put(doll, slot, p)` calls `Tavern._put` / `_put_spec` / `_put_garb` (static; calling is not editing), marked `# legacy: UvDoll.put (Duet A2)` with a refactor-list line. No dresser logic is copied.

**CLI for agents** (no new tool, grow R80's): `Util/god build unit --say "class cleric" --say "species dwarf" [--from <scene>] [--agent] [--to dir]` and `--recipe <words.json>`; `Util/recipe.gd` hands `say` lines to `SoulOps.say_all` on the builder's blank and prints each refusal as `line: why`; exit 1 when any line was refused. `Util/god soul words <verb>` prints `words_for()` (the menu an agent reads instead of guessing). `Util/unit.py new <id> --say ...` forwards to `god build unit` (one path into the game, unit.py's check after).

*Parallel with TileOps:* same `Ops` base, same line grammar (`verb word word`), same event keys (`verb`, `w`), same `god build <kind> --say` flag, same `god <kind> words`. A tile's "green wet glowy" and a unit's "tint robe crimson" are one system.

### 2.2 The tabs as thin skins
- **Unit** and **Persona** keep their Forms; a Form field edit for a property a verb owns goes through the verb (one kit seam: `Form` option `ops = {prop: verb}`, so `Form.note` calls `Ops.run` instead of writing), so the title, gate and event are the verb's. Fields no verb owns stay plain Form events (still replayable by path).
- **Look** (rebuilt on verbs), top to bottom: Figure card (Species chips, Body chips, Style chips "From class (Cleric)" + styles, Facial hair chips, all from `words_for`, greyed by `can`); Build row (spin per `FolkBuildUi.KEYS` key, calling `build`); Colours (a row per `UvCatalog.materials(doll.spec())`, ramp swatches calling `tint`; wheel/hex wave 2); Presets chips (`figure folk <preset>`); then the mounts (`LookSeam.mounts`): the dresser (2.3) lands as one append.
- **Preview** (all tabs' preview column, wave 1): `UnitStage ??` (`Scripts/Builders/UnitStage.gd`): a `SubViewportContainer` holding a fresh instance of the unit as it would be saved (`lead().packed().instantiate()`, debounced on `history.changed`), so it plays exactly what a battle plays (`Unit.animate(state)`: baked frames today, the live tree once PR 18 lands, no code change). State chips: idle, walk, attack, cast, hurt, ready, flourish; a wince chip (`Unit.wince`). Zoom by `ScreenFit` whole steps. The instance is never the edited unit (the edited one stays out of the tree).

### 2.3 Mounting, not duplicating
- **Dresser:** the Duet extracts the Tavern's slot list + grid + garb + hair + colours into `FolkDresser` (ask A1) that **never mutates a doll itself**: it calls an `apply(verb, words)` Callable. The Tavern passes one that calls `UvDoll` setters; Soulforge passes `SoulOps.run` bound to the unit and history. Soulforge mounts it: `LookSeam.mounts.append(func(box, u, b): box.add_child(FolkDresser.make(func(): return u.doll, b.apply_verb)))`. *If A1 hasn't landed when ws2-dress starts, ws2-dress builds `SoulDresser ??` over the verbs (grids from `UvCatalog`/`FolkItems`, no Tavern code copied) to A1's exact signature, and asks the Duet to adopt it in the Tavern; either way there is one dresser.*
- **Bioforge:** not mounted (it edits styles and pieces for everyone, not one unit). Soulforge links to it: a chip "Pose ??" beside Style, shown only in a source run, opens Bioforge on that style (Bioforge already reads `style`). Its shared controls (`FolkBuildUi`) are read for ranges, not instanced (they write the doll directly, bypassing verbs).
- **Tavern row and Entry (R79), wave 3, no Tavern.gd edit:** Soulforge gains a *roster mode*: `UnitBuilder.edit_roster(i)` builds the unit from `Game.roster[i]` (`Battle.from_role` + `Unit.from_dict`), Save writes `Unit.to_dict()` back (the same `figure` key the Tavern writes, so saves stay compatible) and `Save.save()`. Home's Tavern row opens Soulforge in roster mode (`Home.gd` one row, T3 ask D1). Entry's New game opens a Starter tab (`StarterBuilder`: side, class, name, species, figure, persona; stats locked; level by Entry's rule) whose Begin runs `Entry.recruit()` + `_enter()` logic moved into a static `Starter.begin(unit, level)` that Entry's Play also calls. `Tavern.gd` and `tavern.tscn` stay as the Duet's dev scene until the Duet retires them.

### 2.4 Unlocks read through tags and tables
- One gate function `LookSeam.unlock(u, kind: StringName, id: StringName) -> StringName` (&"free" / &"open" / &"locked"), used by every gated verb's `can()`:
  - free when the table says free, or the unit carries the tag `id` *as an unlock tag* (the Tonic's `beard` precedent: a property puts a tag on), or it's the unit's class-native race (`Role.race`: the paladin's halfling stays free);
  - open when `Expanded.open(&"soulforge")` (debug or Soulkey);
  - else locked (a greyed chip with `Form.Lock`, a recipe line refused `locked`).
- Tables: `Assets/parts/facial_hair.json` (as is) and new `Assets/parts/species.json` (`{"species": {"human": "free", "dwarf": "free", "halfling": "unlock", "elf": "unlock", "*": "unlock"}}`, same shape and `_note`). Golem: `*` (unlock). *Orc is a folk species with no Race: offered as a look-only species (doll/species, Race untouched) and only when open; T1.*
- Facial hair drawn: `beard` on a folk doll also sets `doll/beard_spec` (the length word), so the gate and the drawing are one verb; the `beard` tag stays the rule's word (R51, R53).

### 2.5 Save
- Content units: Add to game as today (`write_scene`, `instance=`, `metadata/gid`, Keyed, sidecar recipe now in words). A folk doll is a sub-resource of the scene (`UvDoll.own_look` true), so `Unit.to_dict` keeps it when the unit joins a roster.
- Roster units (wave 3): `to_dict()` back into `Game.roster[i]`; no save format change.
- Editor/source run: `res://Scenes/<id>.tscn` then `unit.py check` (`ForgeEditor.verify`), as R80.

## 3. Builder cards

Every card: read `docs/plans/forges-requirements.md` and this file first; worktree per card; `ui_check` before/after at all eight sizes (`sizes=all`) for any visible change, screenshots looked at and paths in the card's plan; `unit.py check`, `skill.py check`, launch log; suite ends 0 failed. No edits to the hands-off list (top). Names an AI invents get ` ??` on shown names.

### Wave 1 (lands alone; visible: a folk figure built, animated and saved on a unit, by UI or by words)

**ws1-soulops** (opus / medium)
- Goal: `Ops` base + `SoulOps` wave-1 verbs (name, epithet, side, class, species, body, figure, style, build, tint, beard); `ForgeLog.group` + `verb`/`w`/`say` in recipes; `apply_recipe` runs `say`; `Util/recipe.gd` `--say` lines, `Util/god soul words`; `species.json`; `LookSeam.unlock`, `lanky`→`tall` at the seam; LookBuilder's existing chips rewired to verbs, plus Style, Build, Colours, Presets rows.
- Files: new `Scripts/Forge/Ops.gd`, `Scripts/Forge/SoulOps.gd`, `Assets/parts/species.json`, `Tests/soulops_test.gd`; grown `Scripts/Builders/ForgeLog.gd` (group, recipe keys), `LookSeam.gd`, `LookBuilder.gd`, `Form.gd` (`ops` option only), `Util/recipe.gd`, `Util/god` (the `soul` line only), `docs/help/soulforge.md` (Look section, Words section), `Assets/content/known_tags.json` via `skill.py known-tags`.
- Reads: this spec 2.1-2.4; `docs/folk/body.md`, `garb.md`, `hair.md`; `UvDoll`, `UvFolk.style_for`, `DollLook.dressed`, `Tavern.presets/_put*` (call only); sibling spec's TileOps section if landed (share `Ops`).
- Acceptance: test 1 (the seam): a words recipe (`class cleric, species dwarf, figure folk, style class, build arms 1, tint robe crimson, beard short`) through `god build`'s code path and the same picks made by pressing the Look tab's chips give equal `ForgeLog.state()` and equal packed scene text (gid aside); test 2: gates: `species halfling` refused `locked` in release, open with a Soulkey; `beard short` on a femme human locked, free on a femme dwarf; test 3: undo of `species dwarf` restores race, doll species and body in one step; old path recipes still replay (existing soulforge/species tests pass unchanged). Mutations: verb bypasses gate; group records two steps; `say` ignored on replay. ui_check `soulforge_look` all 8 sizes.
- Parallel: owns ForgeLog/Form/LookBuilder/LookSeam this wave.

**ws1-stage** (sonnet / high)
- Goal: `UnitStage ??` live preview playing the saved unit's real animations in every Soulforge tab.
- Files: new `Scripts/Builders/UnitStage.gd`; one call each in `UnitBuilder.draw_preview` (top of the column) and `LookBuilder.draw_preview` (replaces the still); `Util/ui_check.gd` (state `soulforge_stage`: walk playing on a folk dwarf).
- Reads: `Unit._ready/_dress/_live_tree/animate/wince` (ranges), `DollLook.frames`, PR 18's `docs/folk/runtime.md` (it must work on both baked and live tree).
- Acceptance: test (in `soulforge_test.gd`, one test): after a body change the stage's unit is a new instance with the new `doll.body`, the edited unit is never in the tree, and `animate(&"walk")` gives the walk animation; frames advance in a 0.5 s headless tick. Shot of walk/attack at wide and portrait. Budget: rebuild ≤ 30 ms M3 (ForgeTuning knob `stage_debounce_ms` = 150).
- Parallel: safe with ws1-soulops (two one-line touches in draw_preview; merge after soulops).

### Wave 2 (dress, hold, persona and unit verbs)

**ws2-dress** (opus / medium)
- Goal: verbs `wear`, `hair`, `garb`, `hold`; the dresser mounted in the Look tab via `LookSeam.mounts` (Duet's `FolkDresser` if A1 landed, else `SoulDresser ??` to A1's signature); colour wheel/hex for `tint`. Swap `_folk_put` to A2 setters if landed.
- Files: `SoulOps.gd`, new `Scripts/Builders/SoulDresser.gd` (only if A1 absent), `LookBuilder.gd` (the mount line), `Tests/soulops_test.gd` (one table test), help.
- Reads: PR 18 (`FolkItems`, `UvDoll.slot_of`, `part_path#hand=`) — *start after PR 18 merges; if it hasn't, ship wear/hair/garb and leave `hold` behind a `FolkItems` existence check*.
- Acceptance: table test: each verb's words recipe == the same picks through the dresser's `apply`; `hold main staff` on a halfling and `hold off holy_symbol` on an orc are accepted, `hold off <two-hander>` refused `no_room`; the saved unit's `to_dict().figure` round-trips. Shots: a dressed cleric walking, all 8 sizes.
- Parallel: owns SoulOps/LookBuilder this wave.

**ws2-unitverbs** (sonnet / high)
- Goal: verbs `learn/forget/stat/level/hp/temper/also/adjective/property/clout/grudge/fancy/look/vibe/aura`; Unit and Persona Forms routed through them (`Form` `ops` option).
- Files: new `Scripts/Forge/SoulOps_unit.gd` (*a partial: `SoulOps.verbs()` merges its table, so the two wave-2 cards don't share a file*), `UnitBuilder.gd`, `PersonaBuilder.gd` (form options only), `Tests/soulops_test.gd` (one test).
- Acceptance: a words recipe for a full unit (class, 3 skills, temper, 2 adjectives, a property, clout) == the same edits made in the Unit and Persona forms (state + packed text); `stat str 9` locked in release, Keyed when open. ContentCheck passes on the result.
- Parallel: safe with ws2-dress (different files; both append rows to `soulops_test.gd` in separate test funcs).

### Wave 3 (roll in the Tavern row and Entry: R79)

**ws3-roster** (opus / medium)
- Goal: Soulforge roster mode (`edit_roster(i)`, Save back to `Game.roster[i]` via `to_dict`); Home's Tavern door opens it (D1 default); Party screen's unit row gains "Soulforge ??" (opens roster mode on that unit). `Tavern.gd` untouched.
- Files: `UnitBuilder.gd`, `ForgeShell.gd` (back scene = where it came from), `Scripts/Home.gd` (Tavern row's `open` only), `Scripts/PartyPanel.gd` (one button), `Tests/soulforge_test.gd`.
- Acceptance: a roster member dressed in Soulforge fights in the next battle wearing it (from_dict); the Tavern's saved `figure` and Soulforge's are the same dict for the same picks (parity test, Tavern instanced with `travels = false`); Home row test. Shots home, soulforge roster mode, 8 sizes.
- Parallel: after ws2; with ws3-starter only if Home/Entry split holds.

**ws3-starter** (sonnet / high)
- Goal: Starter tab (`StarterBuilder`: side, class, name, species, figure, style, persona chips; level by Entry's rule; stats locked); `Starter.begin(unit, level)` lifted out of `Entry._play`; Entry's New game opens Soulforge on the Starter tab; Entry keeps Continue, Party, Home, Settings.
- Files: new `Scripts/Builders/StarterBuilder.gd`, `Scripts/Starter.gd`; `Scripts/Entry.gd`, `Scenes/entry.tscn`, `Scenes/Forges/soulforge.tscn` (fourth builder), `Util/ui_check.gd` (`soulforge_starter`), `Tests/soulforge_test.gd`.
- Acceptance: table over 3 classes x 2 sides: Begin from Starter gives the same `Game.starter/hero/outfit/level/roster` as Entry's old Play for the same picks (plus the starter's figure); a words recipe `starter` kind replays to the same `Game` state. Shots entry, starter, 8 sizes.
- Parallel: safe with ws3-roster (Entry vs Home/Party files; `soulforge.tscn` only here).

## 4. Asks for the Duet (folk side; exact signatures; none blocks wave 1)
- **A1 `FolkDresser`** (`Scripts/FolkDresser.gd`, extracted from `Tavern._build`'s slot list, grid, hair, beard, garb and colour rows; the Tavern then uses it as it uses `FolkBuildUi`):
  `class_name FolkDresser extends VBoxContainer` · `static func make(doll_of: Callable, apply: Callable) -> FolkDresser` where `apply.call(verb: StringName, words: Array) -> bool` makes every change (verbs `wear`, `hair`, `beard`, `garb`, `tint`, `hold` with `SoulOps`' words) · `func sync(doll: UvDoll) -> void` · `func show_slot(slot: String) -> void`. No mutation of the doll inside it.
- **A2 public setters on `UvDoll`** (replacing `Tavern._put/_put_spec/_put_garb`): `func put(slot: String, p: SpritePart) -> void` · `func put_spec(slot: String, spec: Dictionary) -> void` · `func put_garb(kind: String, cfg: Dictionary) -> void` · `func set_garb_key(kind: String, key: String, value: Variant) -> void` · `func tint(material: String, value: String) -> void` (ramp name, `#rrggbb`, or `""` for its own) · `func hold(hand: String, p: SpritePart) -> bool` (PR 18's `FolkItems.in_hand` + `fits`; false when it doesn't fit).
- **A3 word lookups:** `static func UvCatalog.find(rig: String, slot: String, word: String) -> SpritePart` (file stem, shown name or tag) · `static func FolkItems.find(word: String) -> SpritePart` · `static func FolkItems.with_tags(tags: Array) -> Array[SpritePart]` · `static func FolkGarb.find(kind: String, word: String) -> Dictionary`.
- **A4 freeze note:** before ws3-roster starts, a word that `Scripts/Home.gd`'s Tavern row may change and that the Tavern scene stays as a dev tool (or the Duet retires it after D1).
- (Small) `FolkBuildUi` tooltips are sentences (R18); `folk.json` species titles carry ` ??` on the user's own words dwarf, elf, halfling (R3/R30 style: drop them).

## 5. Calls
- [T1] *The verb layer is the only writer: UI controls, recipes and the CLI call `SoulOps`; Form fields a verb owns route through it (`Form` `ops` option).* -- alt: verbs beside Forms; rejected, two paths drift.
- [T1] Verb events keep path/before/after (exact undo, old recipes replay) and add `verb`/`w`; recipes write `say` lines. -- precedent ForgeLog R20-R25.
- [T1] One verb, several paths = one event group (`ForgeLog.group`), one undo step. -- `species dwarf` sets race, doll species, doll body.
- [T1] Shared base `Ops` in `Scripts/Forge/Ops.gd` with the sibling `TileOps`; first to land writes it to 2.1's contract.
- [T1] Race is the species authority; the doll's folk species follows the Race file id (dwarf→dwarf); a folk species with no Race (orc) is look-only and expanded.
- [T1] Folk style = `UvDoll.style`; "From class" clears it (`DollLook` precedent); the old figure-kind chips (pose/prefab/UV) move under "Figure" as `figure <kind>`.
- [T1] bodies.json `lanky` maps to folk `tall` at `LookSeam` (R83); Race names unchanged.
- [T1] Class-native race is free (paladin halfling); other halfling/elf/golem need an unlock tag or Soulkey (R50, `species.json`, reading for golem/`*`).
- [T1] Preview is a real instance of the saved unit (plays what battle plays, baked or live tree). -- alt `FolkTree.play` on the doll; rejected, misses Unit's rules.
- [T1] Bioforge linked, not mounted (it edits shared styles, not a unit).
- [T1] Doll mutators call `Tavern._put*` statics behind one legacy shim until A2.
- [T1] Roster mode writes `Unit.to_dict()` back (the Tavern's `figure` key): no save format change.
- [T2][taste] Names `UnitStage ??`, `SoulDresser ??`, chip "Pose ??", Party button "Soulforge ??" (Soulforge is the user's word; the button use is mine); Look order Figure, Build, Colours, Presets, dresser.
- [T0] `ForgeTuning.stage_debounce_ms` = 150; stage zoom whole steps 2-4 (Tavern's `ZOOMS` precedent); refusal codes are words not numbers.

## 6. Tier 3 asks (for the next decision sheet; defaults in force until answered)
- **D1 The Tavern door.** Home's Tavern door opens Soulforge on the roster (same dressing, plus undo, words and unlocks); the Tavern screen stays only as a dev tool, later retired. *Default: yes; the door keeps the name "Tavern".* Unblocks ws3-roster.
- **D2 What unlocks halflings and elves for a player** beyond the Soulkey (R50). Options: Soulkey only / a drop item per species like the Fibrous Tonic / a milestone. *Default: Soulkey only, plus classes born to the species (paladin halfling); no new save field.* Unblocks nothing now; `species.json` takes the answer as data.
- **D3 Do agents' recipes obey player locks?** In a release build an agent replaying words hits the Soulkey gate like a player; in a source run everything is open. *Default: yes, same gates (the user's "similarly to humans").* Unblocks nothing; it is the shipped behaviour.

## As planned (for builders)
Next: ws1-soulops + ws1-stage. Then ws2-dress + ws2-unitverbs. Then ws3-roster + ws3-starter.
