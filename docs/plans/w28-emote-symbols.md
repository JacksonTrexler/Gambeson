# w28-emote-symbols (Card 6, F124)
Goal: emotes are symbols (>:( :o :) ...) not words; one table, one draw fn, swappable for icons/anims later.
Built: Scripts/Emotes.gd (LOOKS word -> symbol/turn/col; look(), symbol()); Overlay.float_emote(u, word) (label, meta "emote"); HUD's 3 emote floats call it. Words unchanged in Perception/Bonds.
Calls (guesses): symbols mad >:(, frustrated >:/, upset :o, sick :S, cursed x_x, friendly :), loving <3; faces turned 90deg cw; colours per word (replaces FRIEND/FOE tint); font 12 default font. Future icon/anim = add `icon`/`anim` key + prefer in float_emote.
Tests: perceive/grievance now match Emotes.symbol(); new bonds.emote_looks (every source word has a look; mutation: renamed "sick" -> fails).
Undone: no real art/anim; nerd font not bundled.
