# wt9-hideui
User 2026-12-27: "hotkey to turn off UI, it returns by itself 30 seconds later unless it is hard pressed twice. default to 'delete' key".
## Built
- Action `hide_ui` (project.godot, Delete; KeyBinds.NAMES so Settings rebinds it).
- HUD: `hide_ui(seconds=-1)` (-1 knob, 0 sticky), `show_ui()`, `ui_hidden`, `ui_hidden_changed(bool)`, `tick_ui(delta)`, `ui_key(e)`.
- Hides HUD CanvasLayer (panels, tips, cursors), overlay + overlay.top (hover cursor, floats, reticles). Fog stays (gameplay). Works in preparation (same HUD).
- Knobs HudTuning: ui_hide_seconds 30, ui_double_press 0.4.
- Test Tests/hide_ui_test.gd (mutation-checked: timeout and double-press flips fail 7).
## Calls
- [T1] Press while hidden (not sticky) is spent: it brings UI back, does not click through.
- [T1] Sticky: only the hide_ui action restores; other input passes to the game unseen.
- [T1] Not hidden while a POPUP choice panel or Settings is open (a rebind may wait for the key).
- [T2][taste] No fade, no toast.
