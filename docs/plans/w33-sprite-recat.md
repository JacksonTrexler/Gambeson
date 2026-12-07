# w33-sprite-recat
Goal: re-check unit vs monster in the 3 `-auto` sheets (109 unit-/monster- sprites, w32 split pieces included) against the user's rules (answers-2026-12-07b): skin tone, eyes not yellow = sapient, void bipeds = Olent.
## Calls (all by eye on contact sheets; renames are AI picks in `-auto`, no ?? in filenames)
- User-named kept untouched: monster-void-halfling (and every other user rename; `name --source` found them).
- monster -> unit (dark/non-yellow eyes, human body): archer-brown-bow, brawler-brown-spear, cultist-red-blade, dryad-green, goblin-blue-vest, soldier-gray-helm, wildling-red.
- void biped -> unit-olent-<kind>: archer, knight-purple-shield, knight-shield-hammer, knight-sword, robed-mage, robed-mage-staff, shade-blue, shade-shield, shade-spear (were monster-void-*).
- Stayed monster: yellow-eyed goblins/frogman/skeleton/treants/slimes/gargoyles/golems, void floaters/jelly/brute-winged, demons, flame heads, parts.
- Astral and rough-effect sheets: no changes (astral goblin has yellow eyes; unit-* there are all human).
- Renames done by git mv of png + .import (tool dry-run is a no-op after); names.csv `new` column updated (LF). Godot re-import done.
- names.csv.import set to importer="keep" in all 3 folders (2 were csv_translation).
- No scene/Units provenance references to old names (grep); only history in docs/plans/w32-sprite-split.md and follow-up.md, left.
- Stale .import files with no png (user renames earlier) left.
- SKILL.md: rules added.
## Renames (old -> new, sheet-base-sprites-void-shades-monsters-auto)
- monster-archer-brown-bow -> unit-archer-brown-bow
- monster-brawler-brown-spear -> unit-brawler-brown-spear
- monster-cultist-red-blade -> unit-cultist-red-blade
- monster-dryad-green -> unit-dryad-green
- monster-goblin-blue-vest -> unit-goblin-blue-vest
- monster-soldier-gray-helm -> unit-soldier-gray-helm
- monster-wildling-red -> unit-wildling-red
- monster-void-archer -> unit-olent-archer
- monster-void-knight-purple-shield -> unit-olent-knight-purple-shield
- monster-void-knight-shield-hammer -> unit-olent-knight-shield-hammer
- monster-void-knight-sword -> unit-olent-knight-sword
- monster-void-robed-mage-staff -> unit-olent-robed-mage-staff
- monster-void-robed-mage -> unit-olent-robed-mage
- monster-void-shade-blue -> unit-olent-shade-blue
- monster-void-shade-shield -> unit-olent-shade-shield
- monster-void-shade-spear -> unit-olent-shade-spear
