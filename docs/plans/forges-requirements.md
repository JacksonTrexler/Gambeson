# Forges: hard requirements (read first; the host appends)

Sources: the user's words (quoted, from `docs/agents/answers-2026-12-23-forges.md`, both messages) or *a host/plan reading* (italic).
The plan: `docs/plans/forges.md`. One line each; an id is never reused.

## Crucible and forges
- R1 Home gets an option for the Crucible. User: "in home new option \"Crucible, creates content\"".
- R2 The Crucible leads to forges that can be locked, but never in debug builds. User: "takes player to unlockable (not blocked in dev mode) forges". *What unlocks them is D1; default open.*
- R3 Five forges, named as given, no ` ??`: Skillforge, Worldforge, Soulforge, Journeyforge, Allforge. User.
- R4 Skillforge holds a skill editor and an icon editor. User: "skillforge (skill editor, icon editor)".
- R5 Worldforge holds map, set piece and tile editors. User: "worldforge (map editor, setpiece editor, tile editor)".
- R6 Soulforge edits units, persona, bio and appearance; the existing unit creator is rolled into it. User: "soulforge (unit editor incl persona, bio, appearance)", "existing unit creator is rolled into soulforge". *That means Entry's starter creation plus PR #5's unit builder; Soulforge = the user's "unitforge".*
- R7 Journeyforge makes campaigns and ways to play. User: "journeyforge (new campaigns / ways to play)". *New win or loss rules are D3; default: not yet.*
- R8 Allforge makes equipment and items, including armor appearance. User: "allforge (equipment and items, armor appearance)".
- R9 Every forge works both in the editor and in-game. User: "function in editor as well as in-game". *In-game saves go to user://, editor saves to res:// under the Util tool rules.*
- R10 The forges double as the dev tools. User: "these double as dev tools to create content".
- R11 Content is built from composable, atomic, configurable parts. User: "composable atomic and confugurable (damage type, targeting patterns, tile, size / intensity) parts used to create skills, maps, units".
- R12 Power players can make custom skills. User: "power players should be able to use this tool to create custom skills".
- R13 *Each forge is tabs on one shared kit, not its own app; Try it is the one primary action.*

## Kit (UI/UX)
- R14 The forges follow best UI/UX practice. User: "use best ui/ux practices".
- R15 Making content is fun and easy. User: "making content should be fun and easy".
- R16 Everything works with a controller. User: "be controller friendly".
- R17 *Undo/redo, search and filter in every list, keyboard shortcuts, drafts never lost, Try it in one press, live preview.*
- R18 No menu text that only explains or instructs; how-to goes in docs/help. User (2026-12-21): "if there is a menu that's just a sentence of text describing what something is or how to do something, that's slop".
- R19 *Problems show as a mark on the field plus a count; a word or two on hover, never a sentence.*

## Event log (recipes)
- R20 Every edit is recorded as an event, so content can be rebuilt or rewound. User: "have editors be able to recreate units with recorded events (think liquibase / replay rewind system)".
- R21 An event title is short, natural and unique. User: "snappy, short, natural language unique titles so humans and agents can work with them easily".
- R22 An event is a title plus its values. User: "\"Curly Hair\": \"Scarlet\"", "\"Temple\": \"Stone\", \"Large\"".
- R23 *The event log is the kit's History: undo, redo, rewind and replay are one system (no second UndoRedo stack).*
- R24 *Titles are a vocabulary: one title per kind of change, taken from field labels and atom names. The last value per title, compacted, is the resource's recipe.*
- R25 *Replay starts from blank and applies events in order. Rewind moves a cursor to any event.*

## Content and ids
- R26 Every created resource carries a unique id that players never see. User: "under the hood created resources should have a unique id that can be used for security / utility purposes, not player visible".
- R27 A resource made with expanded options is marked Keyed. User: "resources created with expanded options are marked: 'Keyed' for restricted sharing if such a thing is implemented later".
- R28 *The id and the Keyed mark live in resource metadata (`metadata/gid`, `metadata/keyed`), not new Skill.gd or Item.gd fields.*
- R29 *Player content lives in `user://content/<kind>/`; saves refer to it additively (`user:<id>`); a player file with a script outside res://Scripts, Behaviours or addons is refused.*
- R30 Names: a person's typed name goes in as typed; a name an AI invents gets ` ??`. CLAUDE.md.
- R31 *Forge output passes the Util tool checks; the GDScript validators match the Python ones (parity table).*

## Keys and expanded options
- R32 A player can't unlock Soulforge's options in the UI without the legendary Soulkey. User: "players in unitforge cant unlock in UI without legendary item: Soulkey".
- R33 Every other forge has a key too. User: "keys for other forge types as well". *Names: Skillkey ??, Worldkey ??, Journeykey ??, Allkey ??.*
- R34 Keys turn on safe dev settings for regular players. User: "basically key items enable (safe) dev settings for regular players".
- R35 Keys are never used up; they sit in Key Items. User: "keys are *not* consumable, they sit in Key items pop".
- R36 *One gate: an expanded option is open in a debug build, or when the player owns that forge's key. Builders mark which options are expanded.*
- R37 *Every item goes through `Util/item.py`.*
- R38 Stashkey lifts the stash limit for gameplay items. User: "stashkey: no storage limit for gameplay items like armors, trinkets etc."

## Stash
- R39 Home gets a Stash. User: "New home location: stash".
- R40 The Stash has tabs, including Key Items and Quest Items. User: "stash has tabs, including \"Key Items\" and \"Quest Items\"".
- R41 Key Items holds keys only. User: "Key items is a pun, it's only Keys".
- R42 The store is a hashmap: O(1) lookup and tag sorting, sized for a lot of items. User: "use hashmaps / o(1) retrieval for items and enable tag sorting, players will store a *lot*".
- R43 *It is keyed by unique id, with a tag index. The gameplay-item limit is a T0 knob (`StashTuning.limit`).*

## Soulforge appearance
- R44 Pick the animation style. User: "pick animation style". *The figure kind: pose sheet (anim.py), prefab doll or UV doll.*
- R45 Pick the body type. User: "pick body type".
- R46 Pick the species. User: "pick species". *Species is a Race.*
- R47 Stout is a body type shared by short, stocky humans and dwarves. User: "a short fat/strongman human has similar proportions to a dwarf: that is stout".
- R48 Dwarves keep regular-sized heads and count as medium. User: "dwarves use regular sized heads and for most intents and purposes are medium".
- R49 Female dwarves get facial hair with no unlock. User: "female dwarves can take facialhair without unlocking creation options".
- R50 Halflings and elves need an unlock. User: "halflings, elves need to unlock".
- R51 *Facial hair is a data table (species x presentation -> free or needs unlock), read through one generic tag (`beard`) on the unit.*

## Items
- R52 The Fibrous Tonic is an uncommon drop that unlocks beards for one unit. User: "uncommon drop: fibrous tonic: unlocks beards for unit (halflingnot male)". *Read as: for units that lack them by default (halflings, units that aren't male).*
- R53 *The tonic is used up on one unit and gives it the `beard` tag through a property, not a flag.*
- R54 Soulkey is legendary. User. *The other keys are legendary too (taste).*
- R55 *"Uncommon drop" means uncommon rarity, in existing humanoid loot tables. Where keys drop goes beyond the user's words: D4.*

## Sound and UI
- R56 UI buttons make a satisfying sound. User: "ui buttons should make satisfying sound".
- R57 The Sound Lab has its own command; sliders for volume and pitch; trims, dead zones and fades; it exports sound files and Godot resources. User: first message.
- R58 *One theme-wide hook gives every control its sound (UiFeel). Sound Lab audition buttons carry `ui_silent`.*
- R59 CC0 sounds may be pulled through the sound asset skill. User: "feel free to pull cc0 sounds". *Waits on FREESOUND_API_KEY; agent picks are marked unreviewed.*

## Process
- R60 Builders keep dense requirement .md files as they learn things. User: "have them use .md files with dense / hard requirement information as they get it".
- R61 Delegate proactively and self-police slop. User: "delegate proactively and self-police on slop".

## Overlaps with other work (coordinator, 2026-12-23; *readings, not the user's words*)
- R62 *PR 8 (`modular-units`) is likely the "existing unit creator" the user means: its Tavern unit creator, off Home (`Scripts/Tavern.gd`). Soulforge hosts or absorbs the Tavern and never builds a second appearance editor.*
- R63 *PR 8 owns figure rendering, rigs, body-type transforms (stout, tall, large, small as seam ops), the component animation system, colour slots and the Tavern's dressing UI. Forge cards own Race data (which species gets which body type, beard rules), the Fibrous Tonic, the key gates, and Soulforge's Look tab, which hosts or reuses the Tavern's dresser.*
- R64 *Never edit PR 8's files: `addons/paperdoll/uv_*.gd`, `Util/uv.py`, `Util/rig.py`, `Util/figure.py`, `Assets/uv/`, `Scripts/Tavern.gd`.*
- R65 *If PR 8 isn't on main when w95-soulforge or w97-soul-species starts, build against an interface (a body type by name; is facial hair allowed?) and keep `prefab_doll.gd` edits minimal. Build Soulforge's non-appearance parts first (persona, bio, stats, skills, event log, keys) and the appearance panel against PR 8 once it lands.*
- R66 *Home.gd edits stay small and late. PR 7 (`claude/home-arena`, the Arena on Home) and PR 8 (the Tavern) both edit it, so merge whichever is on main first. A Home feature is one row of `Home.features()`.*
- R67 *The Stash (forges.md 6.3, L13) is a cloud session's card that lands through the coordinator, not a forge wave. Its scope: `ItemStore`, `StashPanel`, `Scenes/Stash.tscn`, `StashTuning`, the Stash row of `Home.features()`, and the Game, Save, Journal and HUD stash reads. It starts once w93-content and w94-crucible are on main. Forge cards stay out of those files and start no other stash rewiring. w96-keys still makes the Stashkey item, and the stash reads keys by slot `key`.*

## Shapes as built (what later cards and the Stash session build on)
- R68 Content (w93-content): `Content.dirs/all/find/id_of/is_player/icon_path/refresh/gid/mark_keyed`.
  - Player skills save as `user:<id>`, items as paths.
  - `all()` lists fresh on every call.
  - Player icons are read with `Image.load_from_file`.
  - The script scan refuses embedded scripts, scripts outside the allowed folders, and uids that don't match the path.
  - `ArenaSetup.save_preset` still writes `user://arenas`, and a `duplicate()` keeps its gid.
  - A unit scene must be written as an `instance=` of `unit.tscn`: `PackedScene.pack()` flattens it and `Army.scenes()` then misses it.
  - Tests point `Content.ROOT` at a per-run folder.
- R69 Crucible (w94-crucible): `Home.features()` is a table of cell, label, mark and open, with rows for Library, Venture on and Crucible at `Home.CRUCIBLE` (3,-3).
  - `Home.come_back_from(cell)` and `Home.arrive` replace `back_from_library`.
  - The hub's `Crucible.FORGES` table holds id, name, scene, tint and icon, and a tile shows only when its scene exists. The Journeyforge and Allforge scene paths in it are guesses, for their cards to correct.
  - `CrucibleTuning.open(forge, debug)` gates each forge.
  - Every forge scene sets `back_scene` to the hub, and `crucible_test` checks that it does.
- R70 Kit (w93-kit-edit): `ForgeLog` is the one history, titles come from `Form.note()`, and drafts live in `user://forge/autosave/` and `user://forge/drafts/<kind>s/`.
  - The key map's class is `ForgeKeys`, because `Keys` clashes with `InputScheme.Keys`. Knobs are in `ForgeTuning` and `Tuning/forge.tres`.
  - The gid seams are `ForgeLog.ref()/resolve()` and `Drafts.key_of()`.
  - A unit's autosave is a `.tscn`.
- R71 Validators (w94-validators): `ContentCheck.problems(kind, res, path, others)`.
  - `ContentCheck.DOES` is the one hook list, and skill.py's HOOKS reads it.
  - `Assets/content/known_tags.json` is rewritten by `skill.py known-tags`, `skill.py new`/`tag` and `mechanic.py tag`/`carry`. `skill.py check` fails while it is stale.
  - `Util/parity.sh <scratch>` runs the 40-row mutation table.
- R72 Keys and Tonic (w96-keys): `Item.slot` has `key`; `Item.instils: Property` (Book group); `Item.instil(unit_or_bio)` puts the property on (a Unit gets its own bio copy and the tags at once) and erases the Tonic from `Game.stash`. Nothing calls it yet: the Stash (R67) or the Party screen gets a "use on a unit" action that calls it.
- R73 *`Battle._act_use_item` still lets a Tonic be used (wasted) in battle: a guard belongs with the Stash/Party use action.*
- R74 `Expanded.held()` is the one read of the player's items for key ownership (`Expanded.owns(forge)`: a slot-`key` item tagged with the forge). The Stash card re-points `held()` at its `ItemStore`; keys are never erased.
- R75 Kit as built by the forges (w95): a tab names itself with `const TAB_NAME` (one const; `TAB` was folded into it at merge). `ForgeShell.pages` is `Array[Control]` (the IconBuilder is not a Builder); `Builder.can_add()`, `Builder.form_target()`, `Form.atom()` (an atom pick as one titled event), Form options `at`/`enums`/`shown`, ForgeLog nested paths ("bio/behaviour").
- R76 Skillforge (w95-skillforge): `SkillCompose` above the Skill form (damage chips, intensity words with the live price, a Pattern block per area behaviour, hook chips); `EffectBuilder` (Status tab); `Catalogue` reads `Content` (`KINDS`, a Cue line). Keyed is measured against the skill a draft was copied from.
- R77 Soulforge (w95-soulforge): Unit, Persona and Look tabs share one unit and one ForgeLog (`lead()`). `LookSeam` (bodies, body_of, default_body, beard, `mounts`) is the PR 8 seam: the Tavern's dresser lands as `LookSeam.mounts.append(...)`, a mount, not a rewrite (R62-R65).
- R78 Worldforge (w95-worldforge-tiles): `SetPieces.all()` = inline list, then `SetPieces/*.tres` by file name, then `user://content/setpieces` (arena digests unchanged); `SetPieces.trying` lays one piece in the next arena for Try it; player tile art is drawn inline in the file (a player .tres can't name a PNG).
- R79 *Entry's start flow stays as it is until PR 8's Tavern is on main. Then one card rolls the Tavern and Entry's starter creation into Soulforge together (R6, R62); w98-entry-soulforge waits for that.*
- R80 Editor (w97-editor): `addons/forges/` is a "Crucible" main screen that plays each forge scene with `play_custom_scene`, since the forge scripts aren't `@tool`; hosting forges in place is later work. `ForgeEditor` holds the scan, `credit` (`author`: an agent's work gets `ai = true` / ` ??`), `wire` (`skill.py wire`) and `verify` (the touched tool's check). Try it from the editor goes through `user://forge/try.tres`. `Util/god build <kind> --recipe <file> [--agent] [--role R] [--tree T --after S]` replays a recipe headless for skill, effect, item and terrain.
- R81 Journeyforge (w98-journeyforge): a `Journey` holds steps (Scenario, ArenaSetup or Dungeon), party_size, start_level and carry tags. `Home.venture()` runs `Journey.next_or(next_scene)`. Venture on doesn't wait for a win (D3). The active journey isn't saved yet. Scenario objectives are goal words, and over 5 words or a full stop gets a "too wordy" warning.
- R82 Verbs (w95-verbs-a, w97-verbs-b): Trap, Rift, Channel and grip are behaviours (`trap.gd`, `rift.gd`, `channel.gd`, `grip.gd`) with the hooks `cast_at()`, `apply_at()`, `unchanneled()` and `gripping()`, the last in ContentCheck's `DOES` list. `Skill.channels()` and `Skill.holds()` read them. FLAG_CEILING is 84.
- R83 *PR 8 (`modular-units`) is not landing until the user says so (coordinator, 2026-12-23). Its hooks are the coming interface, which Soulforge's Look tab and the species data mount behind `LookSeam`:*
  - Figures and dolls: folk figures posed from a skeleton (`Assets/rigs/folk.json`, `Util/folk.py`, `addons/paperdoll/uv_folk.gd`, docs/sprite-components.md §14).
  - Atoms on the doll: `UvDoll.style` (steady, nimble, heavy) is the animation-style atom; `UvDoll.body` (small, stout, medium, tall, large) the body-type atom; `UvDoll.colors` the ten material slots (`UvCatalog.materials(fig)`).
  - Pieces and presets: `UvCatalog.options("folk", slot)` lists the pieces; presets live in `Assets/uv/folk/presets/`.
  - Motion: `Unit.wince(kind)` and `Unit.animate`.
  - Home: the Tavern is a fourth `Home.features()` row at `Home.TAVERN` (-3,-3). If Soulforge replaces the Tavern, that row and `Tavern.gd` are all that go.
  - Vocabulary: `bodies.json` (and `LookSeam`) say lanky where PR 8 says tall. Map lanky to tall at the seam when PR 8 lands; `Race.body` names stay the same.
  - Numbering: PR 8's questions were numbered ?893 and ?894, but the forge docs passes landed ?893 to ?898 first, so PR 8's need new numbers when it lands.
