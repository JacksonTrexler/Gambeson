# w27-fog-looks (card C, F37)
Goal: three looks distinct: darkness darkens, fog = translucent white, remembered ground desaturated (not dimmed), frozen to last seen.
## Calls (best guesses, all Overlay consts)
1. Remembered: `memory` layer gets desaturate.gdshader at `MEMORY_SATURATION` 0.2 (not 0: some colour hint); `FOG_EXPLORED` 0.0 (no dimming). Never-seen stays black `FOG_UNSEEN` 0.75 (that is darkness-like unknown).
2. Darkness: dark zones (not allied) black alpha `DARK_SHADE` 0.3/level, cap `DARK_MAX` 0.75, on ground in sight.
3. Fog: `Battle.fog_at(c)` rank (area rank, fog zones) white alpha `HAZE_SHADE` 0.18/rank, cap `HAZE_MAX` 0.6, in sight. Area-wide with sight off: one wash over used rect. Darkness wins where both lie.
4. No new fog/darkness tile: the rank/zone mechanics already exist; a tile joins by being a zone. No new tag/field.
5. Remembered ground gets no haze/darkness (frozen look); `Overlay.memory` freeze verified by existing test (holds).
## As built
Scripts/Overlay.gd: consts, `_weather()`, `weather_shade()`, memory material. Tests/sight_test.gd: test_fog updated (explored not dimmed; desaturated; weather_shade). Screenshot pass: S/shot_fog (meadows, wisdom 3): grey remembered, dark olive left, whitish right: distinct.
Mutation check: not done.
