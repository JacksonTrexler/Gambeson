# w80-walk-hall

Goal: one base `WalkHall` (Scripts/WalkHall.gd) for GamutsTower and Library; behaviour unchanged.

## As built
- Moved to base: scene/tile-map/walker/camera setup, wall ring, AStar grid, place/step/walk_to/_next/_step_to, move (pad repeat), _process, _unhandled_input (keys, click, cancel), close_menu, WM_CLOSE save, _build_ui root, _label, consts TILE/STONE/DARK/ENTRY/DIRS, `travels`.
- Hooks a place gives: reach(), walkable() (default box), feature(), wall_at(), _arrive(), _start(), _closed(), _draw_marks(), `super()` in _build_ui.
- Tower keeps floors, portals, stairs, menu; Library keeps lectern/gate/desk/dust.
- Lines (before -> after): GamutsTower 447 -> 274, Library 355 -> 184, WalkHall 246 (new); total 802 -> 704.
- A third place: extend WalkHall, give reach/feature/_arrive/_start/_draw_marks.

## Calls
- [T1] Library.close_menu saved; now `_closed()` hook does it (tower's does nothing). Same behaviour.
- [T1] No new test: tower_test/library_test already drive step/walk_to/move through the base.
- [T1] Mutation spot-check: diagonal-collapse in move() removed -> tower_test.test_pad_steps fails (reverted). Suite: 15626 checks, 0 failed.
