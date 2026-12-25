# anim-wiring: a folk unit plays the style that suits its class

## Facts
- A style lists `roles: [Roles/<id>.tres ids]` (folk.d/60-*.json, from the class-style builders).
- `UvFolk.style_for(role_id, rig = {}) -> String`: styles listing the role; most specific wins (deepest `like` chain), tie: earlier key; none or "" role: "". Game rig cached in `UvFolk._roled` (keyed on the rig dict); `rig` arg = a test fixture.
- Used in `DollLook.dressed(u)`: doll `style` set: it wins; else the role's style (a copy of the doll with `style` set; the unit's doll untouched, signature differs so frames cache apart); else the figure's. Folk rig only. No Battle/Unit change.
- Bioforge/Tavern style pickers read `UvFolk.styles()` and titles: new styles list themselves.

## Calls
- [T1] role id = Role resource file basename (as DollLook._holds `role:<id>`); Role has no id field.
- [T1] role style beats a figure's own `style` (as briefed); only `UvDoll.style` set explicitly beats it.
- [T1] no Python mirror: baker/folk_qa bake per style, unit wiring is runtime.

## Tests
- `folk_test.test_class_style` (10 checks): fixture rig table (specificity, tie, self-`like` loop, unknown), dressed: class style, explicit wins, no-style class keeps figure's. Mutations: `d > deep` to `>=` fails "paladin plays general"; dropping the empty-style guard fails "a style it was given wins".
