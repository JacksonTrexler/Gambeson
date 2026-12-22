# Wave 74: Godot 4.8 (F262, the user 2026-12-21: "take care of housekeeping / attempt version upgrades yourself using brew, just make sure to leave the old version intact")

## Done
- The old app was kept first: `ditto /Applications/Godot.app /Applications/Godot-4.7.2.app`, which runs 4.7.2.stable.
- `brew upgrade --cask godot`: 4.7.2 → 4.8.stable.official.6b1d9928d. `/opt/homebrew/bin/godot` now runs 4.8.
- Import under 4.8: no errors. Every `.import` file gains 4.8's default keys (`compress/high_quality_mode`, `mipmaps/preserve_alpha_test_coverage`, `mipmaps/alpha_test_threshold`). These are committed, so the editor doesn't rewrite them in the main tree.
- Full suite under 4.8: 15479 checks, 0 failed (1424 tests), about 2 min 10 s.
- Real windowed launch (`--quit-after 900`, Metal 4.0 on the M3 Pro): exit 0, with only the usual leak notes at exit.
- `project.godot`: `config/features` now says 4.8; `textures/vram_compression/import_etc2_astc=true`, which macOS universal exports need (F262).
- Export templates: 4.8 templates from the official GitHub release, checked against its SHA512-SUMS.txt and installed in `~/Library/Application Support/Godot/export_templates/4.8.stable/`.

## Rollback
If 4.8 misbehaves, run `/Applications/Godot-4.7.2.app/Contents/MacOS/Godot`, or point the `godot` link back at it. The `.import` keys are harmless to 4.7.2: it ignores keys it doesn't know. The user deletes the 4.7.2 app when satisfied; the host doesn't.

## Export check (what F254 and F262 asked for)
- **The help pages weren't shipping.** `docs/.gdignore` (added 2026-11-19 to keep docs out of Godot's import) hid all of `docs/`, so the `docs/help/*` export filter matched nothing. In-game Help (`Guide.DIR = res://docs/help/`) would have been empty in any exported build.
  - Fix: `.gdignore` now sits in each non-help docs folder (`agents`, `done`, `plans`, `sprite-ref`, `todo`) and not on `docs/` itself.
  - The docs root holds only `.md` files, which Godot doesn't import.
  - A **new docs subfolder** with images needs its own `.gdignore`.
  - All 16 help pages now ship.
- **A script error on macOS export:** `PrefabDoll` (`@tool`) called `SpritePart.info()` while its property list was checked, but `SpritePart` wasn't a tool script, so the call failed 16 times. Fix: `@tool` on `addons/paperdoll/sprite_part.gd`, a plain Resource with no side effects.
- **Results:**
  - `--export-debug "macOS"` and `"Windows"` both exit 0 with no script errors.
  - The exported macOS app runs 600 frames and exits 0.
  - No Windows machine was available to run that build; it waits for the user's testing setup (F254).
