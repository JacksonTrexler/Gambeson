# w49-sprite-language (card D, F241)

Goal: sprite design language, a composed-humanoid system, AI placeholder parts, the Demonologist composed from them. Language itself: `docs/sprite-design.md`.

## Readings and calls (each a question for the user)
1. "Append ?? to the end of AI-generated sprites": read as the shown name / registry name, not the file. Files can't hold "?" (Windows export) so they carry `-ai`; each part/set `.tres` has `ai = true` and `shown()` appends " ??" (same shape as `Skill.ai`). Baked unit sprite: `Units/Demonologist-ai.png`.
2. Cell 24x32 (existing placeholders are 20x25; arrivals and Siren/Duelist 32x32). Chose 24x32 for room for a hood and a staff. Changeable: `Paperdoll.cell`.
3. Four-tone ramps (outline, shadow, base, light) computed from one base colour with hue shifts; selective outline (deep tone below/right, shadow tone above/left, never black). "Shaded not overshaded" = 3 tones and an outline, no dither.
4. Eyes: humans 1x2 px each, 2 px apart; small folk 1x1. Demonologist eyes are ember orange (a "glow in a hood", Olent Mage precedent, 2 px tall as asked); the Sorcerer art's orange glow is the source.
5. Slots exactly the user's list: legs (leg armor), boots, armor, gloves, head, helmet (hood/hair), accessory; `behind` flag on a cape (a cape is the one thing under the body). No separate "body" slot: the default gloves/legs parts carry the skin.
6. Parts draw only the neutral pose; a rig (`Paperdoll.RIG`) moves slots per pose (lean left/right 1 px, idle breath 1 px, cape trails 2). A part may supply `poses` frames. Numbers are guesses (parametized).
7. Animation: one compositor (GDScript `Paperdoll.compose`); `Paperdoll.frames()` for run time, `Util/paperdoll.py bake` writes Units/<Name>[-left|-right|-1|-2].png so `Util/anim.py` makes the .tres unchanged. `Paperdoll.STATES` repeats anim.py `STATES` (a test pins it to `Unit.ANIMS`).
8. Addon `addons/paperdoll/` (SpritePart, ArmorSet, Paperdoll, PaperdollSprite), global classes, no game knowledge, like smooth_pan_zoom. Not wired into Unit (a unit still loads a baked PNG); wiring a Paperdoll straight into Unit.look is a later call.
9. Parts art is generated from ASCII in `Util/paperdoll.py` with shade rules (new tool, not icon.py; reuses icon.save). Runtime recolour (palette swap shader on ramp tones) not built: colourways are separate parts for now.
10. Small folk get a 6x6 face and hair but no small body yet.
11. Demonologist look changed from Sorcerer.png to Demonologist-ai.png (scene `Scenes/demonologist.tscn`); Sorcerer.png stays for the class.

## As built
- `addons/paperdoll/` (5 scripts, README, plugin.cfg), `Parts/<slot>/<id>-ai.{png,tres}` (20 parts), `Parts/sets/{scholar,soldier,peasant}-ai.tres`, `Dolls/demonologist.tres`.
- `Util/paperdoll.py` (parts, bake, shots, check), `Util/paperdoll_bake.gd`.
- `Units/Demonologist-ai*.png` + `.tres` (anim.py check ok).
- Test `Tests/paperdoll_test.gd` (2 tests, 14 checks): z-order/slot defaults/bare/behind; rig, states == Unit.ANIMS, Demonologist layers all " ??". Mutations tried: swapped armor/gloves in SLOTS fails 3; `behind` ignored fails 3.
- Shots: `$S/shots-sprite-language/` (demonologist, variant-soldier, variant-small; `-poses` strips).
