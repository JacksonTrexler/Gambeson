# w28-fog-params (F131)
Goal: per-map gloom/haze on fog looks (?419), defaults unchanged.
Calls: Battle exports `gloom` (x FOG_UNSEEN, DARK_SHADE, DARK_MAX; capped 1) and `haze` (x HAZE_SHADE, HAZE_MAX; capped 1), range 0..3, default 1.0. Names are plain words from the user's ("gloomier or hazier"), no ??. Example: astral_nexus gloom 1.3, haze 1.5 (guessed). Memory saturation left alone. Fog image not redrawn on live change (map-static).
Test: sight_test extended (shade scales).
