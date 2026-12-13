# Duet backlog

One line per item: file, gain, size (S/M/L). Both duet tracks append; waves draw from it.

## w50-ui-audit
- [w50-ui-audit] Scripts/UnitCard.gd:184,190 + theme Chip: 4 and 5 px text is illegible at 720p (x2) - gain: legibility on small screens - size: M
- [w50-ui-audit] Scripts/HUD.gd, Overlay.gd, UnitCard.gd: leftover literal font sizes (clock 10, die 8, world labels 8/12, card face 12) - gain: one size scale in the theme - size: M
- [w50-ui-audit] Scripts/HUD.gd, Scripts/SkillTree.gd, Scenes/UI/hud.tscn: no controller actions or focus order, the board is mouse/hotkey only - gain: controller play, Steam Deck - size: L
- [w50-ui-audit] Scripts/HUD.gd tooltips (28 sites): facts that live only in hover tips - gain: streamline rule, touch screens - size: M
- [w50-ui-audit] Scripts/HUD.gd windows: translucent with no scrim, the HUD bleeds through - gain: legibility, a clear modal - size: S
