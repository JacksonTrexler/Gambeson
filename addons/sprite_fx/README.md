# Sprite FX

Composable visual effects for sprites in Godot 4. An effect is a small `Resource`: tune it in the Inspector, save it as a `.tres`, play it on any `CanvasItem` (a `Sprite2D`, `AnimatedSprite2D`, `Control`...). No dependencies, and nothing in it knows of any game.

## Use

1. Copy `addons/sprite_fx/` into your project's `addons/` (enabling the plugin is optional: the classes are global).
2. Load or make an effect and play it:

```gdscript
var fx: SpriteFXEffect = load("res://addons/sprite_fx/effects/dust.tres")
var tween := fx.play($Sprite2D)      # returns the Tween: await tween.finished
fx.play($Sprite2D, true)             # revert: the sprite is put back as it was when it ends (for a flash)
SpriteFX.play_on_ghost(fx, $Sprite2D, self)  # on a copy of what it shows now, freed after, so the original can go at once
```

Try `example/example.tscn`.

## The kinds

| Class | Does |
|---|---|
| `SpriteFXTween` | tweens one property (`"scale"`, `"modulate:a"`...) to a `value`, absolute, added or multiplied |
| `SpriteFXShader` | runs a shader, tweening its `progress` uniform 0 to 1; `params` sets its other uniforms |
| `SpriteFXGroup` | other effects of any kind, one after another or `parallel` |

Every effect has `duration` and `delay`. A new effect is a new `.tres` of these (a supernova is a swirl, a collapse and a darkening in parallel, then a flash, all data) or a script extending `SpriteFXEffect` that overrides `_run(target) -> Tween` and `total()`; nothing central lists them.

## Presets (`effects/`)

| | |
|---|---|
| `dust` | the sprite breaks into grains that blow downwind and fade |
| `sink` | it sinks into the ground at its bottom edge |
| `burst` | it swells, then expands and pops, fading |
| `supernova` | it swirls and collapses dark, flashes, and is gone |
| `retrieved` | it is digitized (light blue, blocky) and warped upward |
| `halo` | a soft aura and a ring that breathe, on a plain white sprite behind a unit: `tint`, `strength`, `breath`, `rate` are set on its material after `play()` |

## Shaders

`shaders/*.gdshader` take `progress`, and optionally `rect_pos` and `rect_size` (the sprite's local rect, filled in by `SpriteFXShader`). They sample the whole texture, so a sprite cut from an atlas may bleed a neighbour's pixels at its edges. A shader effect replaces the target's material.

## Licence

CC0 1.0 (`LICENSE`).
