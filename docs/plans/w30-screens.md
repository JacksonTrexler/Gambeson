# w30-screens: screenshot pass over wave 28-30 visuals

Shots: scratchpad/shots-w30/ (driver: scratchpad/driver-screens.gd, entry scene, leader Shrike, effects applied live).
Looked at: symbol emotes (all 7 words), dark/fog zones (default and gloom/haze 2.5), fog_rank haze, Brainfog tile, forecast odds (Alt), Numbed own HP (5/10 for 7), Bellows.

Findings
- Emotes: legible at size 12 (turned faces read); no change.
- Dark/fog/haze: legible at default; at gloom/haze 2.5 tiles go pure black/white (tuning extreme, left as the user's knob).
- Brainfog tile: placeholder "Br" on pink, legible.
- Odds, Numbed, Bellows: fine.
- Fix: left HUD panel (leader card + hotbar) needed 287 design px in a 264 px column, so portrait top and the Hold/Invite buttons clipped with any 4-item leader. Column and Card separation 3 -> 1 in Scenes/UI/hud.tscn: now 265 (fits; Numbed chip fits on the existing chip row).

Calls: separation 1 (guess); no new names.
Undone: leader with 5+ worn items or 3 chip rows would overflow again; needs a layout call (scroll or fewer rows).
