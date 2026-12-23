# Composability review: skills, units, scenarios, UI (2026-12-23)

Written with the builders (`Scenes/Builders/`, `Scripts/Builders/`). Building a screen that makes each kind of thing from parts is a
direct test of how composable that kind is: wherever a builder needed special code, the system had a seam missing. What was fixed
in the same change, and what is left, by system.

## The builders' own kit (new)
- `Fields`: one editor per kind of value (bool, number, enum, text, prose, colour, pair, tags, words, a resource, a list of
  resources, a dictionary), chosen from the value's property info. It edits through a getter and a setter, so the same editors
  serve exported properties, theme items and dictionary entries.
- `Form`: a form for any object from its exports, grouped by its export groups, each field's tip the comment beside its export.
- `Catalogue`: one map from a class to where its files live (Skills/, Effects/, Roles/... and the builders' drafts). Every
  picker reads it.
- `Builder`: the shared screen. Each builder overrides about ten small functions (what it builds, starts from, previews, saves,
  tries).

## Skills: composable at the data level; one-off flags remain
- Good: skills are data (375 `.tres`); verbs are `Behaviour` components with exported settings; the Stage B families
  (`save_status`, `roll_tweak`, `on_hit`, `evade`) are folding copies into components. The skill builder needed no skill-specific
  code beyond its preview.
- Left (not refactored here, because the Mac session is partway through the cast rework in `Skill.gd`/`Battle.gd`, and parallel
  edits there would collide):
  - `Skill.gd` has 94 exports. Several groups are one verb each and by the project's own rule belong in behaviours: Channel
    (`channel`, `strike_ap`, `strike_cost`, `blast`), Trap (`lays`), `rifts`, `grapples`/`drowns`, Stand-in, Look. Each would become a
    behaviour with the same settings, and the builder would then offer it as a part to add rather than a field on every skill.
  - `Behaviour` is one base with about 100 no-op hooks. It's polymorphic, but nothing says which hooks a behaviour fills, so a
    builder or a reader can't list what a behaviour reacts to. A `hooks()` read (from `get_method_list()` minus the base's) would
    make that visible.

## Units: a unit is a scene; the card is tied to the HUD
- A unit kind is an instance of `unit.tscn` with values (`Scenes/wolf.tscn`), and `Unit.gd` (6,500 lines) holds both its data and
  its node behaviour. The scene format is fine as the unit's data format: the builder writes the same shape, so arenas and armies
  find built units by their tags (`Army.scenes()`).
- Fixed: `Battle.from_role()` can build a class unit on a given unit (`base`), so the builder makes class units that save as
  scenes; it no longer copies `from_role`.
- Left: the unit card's contents are worked out inside `HUD._info()` (it needs the battle and the command), so no screen outside a
  battle can show a unit card. A `UnitCard.info_for(unit, viewer, battle)` read would let the builder, the Library and the Party
  screen show the same card. Not done: `HUD.gd` is under active change.

## Scenarios: two kinds, one of them hard-coded
- Arenas are data (`ArenaSetup`, `ArenaSide`) read by one generator: composable.
- Fixed:
  - `Arena.plan()` returns the ground as data (heights, anchors, water depths: `flooded()`) and draws from the rng exactly as
    `generate()` does, which now paints from it. Previews and tests can see a battle's ground without a Battle.
  - Preset loading and saving moved into `ArenaSetup` (`presets()`, `save_preset()`, `id()`), shared by the Arena screen and the
    scenario builder.
  - A player side with no starter to join it (a builder's Try it) is led by its own first unit (`player_unit`), and the HUD's
    stand-in leader prefers that unit.
- Left: the hand-made maps (Museum, Meadows, Bedlam...) each have a near-identical 11-line `*_play.tscn` wrapper (map + HUD,
  seven copies), and `Entry.gd` lists scenarios in a hard-coded dictionary. One `play.tscn` taking a map, and a scenario list as
  data (which could include saved arenas), would remove both.

## UI: components stand alone; the palette is in two places
- Good: the shared components (`SkillDetail`, `StatHexagon`, `SegmentedBar`, `IconButton`, `CostButton`, `Choice`) each take
  data through a setter and work outside the HUD; the UI builder's gallery uses them as they are.
- Fixed:
  - Screens built in code each had their own `_label`/`_button`/`_spin`/`_section` helpers. These now live in `Form`
    (ArenaScreen uses them).
  - The window-to-design-size rule is one function (`ScreenFit.design_size()`, `scale_for()`), and the eight target sizes live in
    `ScreenFit.TARGETS`. Before this they were only in the UI check (PR 2), which can read them once both land.
- Left: `Ui.gd`'s colour constants repeat values in `theme.tres` ("keep them in step"), and they already differ: `Ui.MUTED` is
  `#9aa0ae`, the theme's Muted is `#99a1b3`. Constants can't be edited at runtime, so the UI builder edits the theme only. The fix
  is to read the colours from the theme at load (static vars), which means changing the 26 `const X := Ui.Y` aliases.
