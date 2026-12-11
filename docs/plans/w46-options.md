# w46-options (card A, F246)

Goal: the Entry screen reaches the same Settings as the battle cog; Pan/Zoom sliders live + persisted.

## As built
- `Scenes/UI/settings.tscn` + `Scripts/SettingsPanel.gd` (class_name SettingsPanel): the panel lifted out of hud.tscn. Owns all controls, Prefs reads/writes, resets, statics (BattleCamera pan/zoom/edge/mouse, Unit.auto_equip/hard).
- Screen-specific settings (high_contrast, ally_glow, suspicious_marks, skills_bottom, keep_slot, hand_over, suggest_glow): panel emits `changed(key, value)`; `HUD._on_setting` applies; HUD reads Prefs (SETTING_DEFAULTS) at ready.
- Entry: `Options` button (Form) toggles `%Settings` (same scene); Esc closes, Enter ignored while open.
- Stale scene text fixed: Pan slider scene value 50, tooltip "50, the default, is about 22 times".
- Test: `ui_small.test_entry_options` (same scene, live, persists, next Entry shows it, reset). Existing tests re-pointed (`h.settings.get_node("%X")`, `h.settings.reset_settings`): ui_small, hud, skills_bar, equip, autospec.

## Calls (questions)
1. Button named "Options" (user's word, F246 and card), no `??`.
2. Entry shows every tab, incl. gameplay/display toggles that only matter in battle (one shared panel, no per-screen hiding).
3. Panel is a sibling over the Entry form, centred, not a separate scene change; Esc closes.
4. Pan default unchanged (50, x22.6); Zoom default 60.
5. SettingsPanel reads HUD.ALLY_GLOWS for the picker (small coupling, avoids a copy).
