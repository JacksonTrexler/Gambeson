# w38-sprite-fx (Card A)
Goal: portable addon `addons/sprite_fx/` (CC0, nothing Gambeson in it) + `death_effect` cosmetic.

## Calls (guesses; each a ?-question)
- Addon name "Sprite FX", classes SpriteFXEffect/Tween/Shader/Group, helper SpriteFX (user named none; no ?? in code ids, noted here).
- Effects are Resources; composition = SpriteFXGroup (sequence or parallel, nests). Supernova = [swirl+collapse+darken in parallel, flash, grow+fade].
- Shader effects replace the sprite material (Gambeson's desaturate shader goes: fine, the unit is dying); they ignore the node's modulate.
- Resolution: item, unit (`Unit.death_effect`), type default (`Tuning/death_fx.tres`: faction first, then tags in the table), else the 0.6 s fade. Wearing item order: weapon, armor, trinket.
- Type defaults: faction astral (Stellar Order) = retrieved; tag astral = supernova (Starman, Starmote, probes). Starmen faction has no entry so Starman gets supernova by tag.
- No slime or gas unit exists: Olent Jelly got `death_effect = burst` on its scene; no new `slime` tag invented.
- Item: `Items/gravedust_locket` "Gravedust Locket ??" (rare trinket, dust, no other effect) via item.py + one hand-added line.
- "Appear to" cases: only an illusion's spell running out exists (Battle._fade): new signal `Battle.left(u, how)`, HUD plays the effect on a sprite ghost. No retreat in the game yet.
- Bars of a unit playing its effect are hidden at once; the unit then goes to alpha 0.
- Not hooked: Overlay speed-up of tweens does not reach effect tweens.

## Done
addon (README, example, LICENSE CC0, 5 presets, 3 shaders), DeathFxTuning, Unit/Item exports, Overlay.fade/leave, Battle.left, test `Tests/death_fx_test.gd` (order mutation-checked: item below unit fails it), screenshots `shots-w38-sprite-fx/`.
