# w105-plain-words
Goal: concrete ContentCheck messages; Help pages for Home and Arena.
## Facts
- Problem codes (first arg) unchanged; messages only in ContentCheck.gd + Tests/content_check_test.gd (parity.sh compares files, not text).
## Messages (before -> after)
- knob misfit -> scaling or β/d tag with nothing to tune
- density unfit -> no_density note missing; density fits -> no_density note not needed
- bad gist -> gist is empty or has a number
- bad clout -> clout key is not a faction
- bad difficulty -> difficulty is not a known word
- bad slot/rarity/scope -> slot/rarity/scope is not a known slot/rarity/scope
- emblem half -> emblem and scope need each other; bad emblem -> emblem is not a symbol or colour tag
- optional unlent -> optional skill is not lent; look missing -> look file not found
- bad stat -> stat is not an Effect stat; bad tag id -> tag id is not lower_snake; no colour -> tag has no colour
## Help
- docs/help/home.md, arena.md (two pages: two screens), in index.md after Controls.
## Calls
- [T1] two pages, not one: each screen has its own Back and rows.
- [T2][taste] messages name the field and the limit, lower-case, no "bad".
