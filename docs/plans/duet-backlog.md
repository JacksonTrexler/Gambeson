# Duet backlog

One line per item: file, gain, size (S/M/L). Both duet tracks append; waves draw from it.

## w50-flow
- [x] (w51) [w50-flow] Scripts/HUD.gd: auto-end the player's turn when no party unit can order (Settings knob, cancellable delay) - gain: removes the commonest dead click - size: M
- [x] (w51) [w50-flow] Scripts/HUD.gd: move TRANSITION, SIGN_HOLD(S) and the end-of-turn wait into Tuning/hud.tres (HudTuning) as knobs; shorter band when a side showed nothing - gain: tunable, faster enemy phase - size: S
- [x] (w51) [w50-flow] Scripts/HUD.gd: `_act_alone` skips the paced wait for a unit whose AI.act log is empty (idle unit) - gain: no dead waits when together is off - size: S
- [x] (w51) [w50-flow] Scripts/HUD.gd, Overlay.gd: one grouped "beat" line/camera framing for a cause's follow-up blows (Pack Hunt, Opportunist, Chaser) - gain: readable enemy phase - size: M
- [w50-flow] Scripts/AI.gd: the planner prefers opening with a Pack Hunt holder when packmates are in reach (Behaviour.forecasting hook, f.bonus per follower) - gain: wolves coordinate on purpose, not by chance - size: M
- [w50-flow] Behaviours/pack_hunt.gd: followers step into reach (a free walk before the aimed cast) instead of sitting out - gain: packs close in as one - size: M
- [w50-flow] Units: a wolf pup/alpha pair (alpha Pack Hunt II, pups pack tag) and a Ranger wolf pet scene - gain: Pack Hunt on the Ranger path is playable - size: S
- [w50-flow] Units/Wolf.png: placeholder drawn with Util/paperdoll.shade; needs Util/anim.py poses and a real quadruped part set - gain: art - size: M
- [w50-flow] Roles/monster.tres: a Beasts ?? path tab (tree) with Pack Hunt, so monster players can take it - gain: Pack Hunt on the monster tree as asked - size: S

## w50-ui-audit
- [x] (w51) [w50-ui-audit] Scripts/UnitCard.gd:184,190 + theme Chip: 4 and 5 px text is illegible at 720p (x2) - gain: legibility on small screens - size: M
- [x] (w51) [w50-ui-audit] Scripts/HUD.gd, Overlay.gd, UnitCard.gd: leftover literal font sizes (clock 10, die 8, world labels 8/12, card face 12) - gain: one size scale in the theme - size: M
- [w50-ui-audit] Scripts/HUD.gd, Scripts/SkillTree.gd, Scenes/UI/hud.tscn: no controller actions or focus order, the board is mouse/hotkey only - gain: controller play, Steam Deck - size: L
- [w50-ui-audit] Scripts/HUD.gd tooltips (28 sites): facts that live only in hover tips - gain: streamline rule, touch screens - size: M
- [x] (w51) [w50-ui-audit] Scripts/HUD.gd windows: translucent with no scrim, the HUD bleeds through - gain: legibility, a clear modal - size: S
