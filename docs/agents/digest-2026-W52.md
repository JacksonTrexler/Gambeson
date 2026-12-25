# Weekly digest, 2026 W52: Tier 2 taste calls, one line each (`docs/direction/autonomy.md`); skim or ignore, silence keeps them

## Wave 79 (2026-12-22)
- [taste] Name **Reflex ??** (martial reaction, General Martial tree tier 4, glyph Rf; w79-react-cast).
- [taste] Name **Grave Sight ??** (passive on Mortis Arcalis after Grave Aura, max V; "Memento Mori" not used; w79-death-skills).
- [taste] Dread: range 2 + rank, cost "moderate ap, low cost"; the status and skill name are the user's, no ??.
- [taste] Colours: Dazed #9a8fb8 (between Disturbed and Planar); risk ramp bands and a blue-to-red CVD-safe ramp under High contrast (`Tuning/risk.tres`).
- [taste] Risk icon: an 8 px square in the tile's top-right corner, dark backing, band-coloured outline and a pattern per band (outline, dots, stripes, crosshatch, solid); the odds brackets draw plain while it shows. Skull: white on black, pulsing, new `Icons/UI/skull.png`.
- [taste] The Library: dust as one screen-space shader over the whole place (fade to old paper, dim, vignette, speckle); names Library, Libranium, Sealed and "<Class> <n>" are the user's or plain, no ??. Shots `docs/agents/img/w79-library/` (`library-hall.png`, `library-gate.png`, `library-desk.png`, `library-build-screen.png`).
- [taste] Prep banner is rows of symbols and counts, glyphs drawn in code (`Scripts/PrepGlyph.gd`): `docs/agents/img/w79-ui/prep-banner.png`.
- [taste] Bottom skills bar at 3 rows, camera clear of it: `docs/agents/img/w79-ui/bar-1920x1080-3rows.png`, `bar-1024x768-3rows.png`, `bar-1024x768-4rows-shrunk.png`, `bar-1170x2532-3rows.png`, `bar-3440x1440-3rows-after.png`.
- [taste] Choice and Settings checked unchanged at four sizes: `docs/agents/img/w79-ui/choice-<WxH>.png`, `settings-gameplay-1024x768.png`, `settings-controls-1170x2532.png`.

## Wave 79 part 2 (2026-12-22)
- [taste] Name **Strained ??** (the status Mindpalace puts on after an undo; w79-mindpalace). Mindpalace itself is the user's name, no ??.
- [taste] Names **Unnerved ??** (fret status) and **Phantom Pain ??** (Garbulon's illusion skill); it reuses Blinthe's cherub rather than a new phantom (w79-gods).
- [taste] Name **Leashbell ??** (a rare trinket carrying `tether_ease`; w79-icons-items).
- [taste] 325 placeholder glyph icons by rule (id words, then tags), not hand picks; the sheet is `docs/agents/img/w79-icons/sheet.png`, the fang is the weakest.
- [taste] Sample skill-use CSV committed at `docs/plans/w79-analytics-sample.csv` (30 seeds, one day) as data for the AI card; `reports/` stays gitignored. No `.claude/` edit: the suite runs `analytics.py check`.
- [taste] Snapshots are opt-in per unit (`Battle.undo_for`), the log always on: a snapshot for every action cost +40% on an AI unit turn.
- [taste] An undo is logged as its own entry and the undone one flagged: time travel is part of the record.
- [taste] AI self-buffs only when threatened within a walk, not every turn a foe is in sight.

## Wave 80 (2026-12-22)
- [taste] Names **Intricacy ??**, **Long Night ??**, **Complicate ??** (Luun's tree; w79-luun). "Complexity" (Glossary) is the user's word, no ??.
- [taste] Long Night is a stall reward as damage taken down per hit, growing by round, floor 1: works against every hit.
- [taste] Scenario names `open`, `choke`, `water`, `long`, `fog`, `stars`, no ??; file tag order `<tag>.<scenario>` (w80-sim-maps). A Pray holder gets a god (eros) in the non-open maps only.
- [taste] Pad Undo is LT/RT + Select (w80-undo-follow).
- [taste] Quick cast: the pad's confirm on one's own unit with a picked skill quick-casts instead of rest or stand-down; a faint commanded leader gets "No target"; refusal floats "No" with a gold log line (w80-quickcast).
- [taste] Library sim and bestiary pages use spin boxes with `x` / `fights` affixes, HP as a percent: `docs/agents/img/w80-library/`.

## Wave 81 (2026-12-22)
- [taste] AI ground (traps, zones) is laid after the walk, with what the turn leaves: blows, then the walk, then ground (w81-ai-recheck).
- [taste] A form or prayer goes before the blows only unless a blow worth more would be priced out of its AP; then it waits for the turn-end pass (w81-ai-recheck).
- [taste] Beastshape goes through `_radiate` (self-only foresee worth), not `_support`'s effect-based self-buff gate (w80-ai-zones).
- [taste] A guard is raised at turn end with the leftover AP: blows first, shield after (w80-ai-zones).
- [taste] After scrying, the unit still walks toward the last sighting (w80-ai-zones).
- [taste] Bestiary headers "HP" / "Lv" as muted words over number columns; unmet foes are silhouettes named "???" (w81-library-3).

## Wave 82 to 83 (2026-12-22)
- [taste] A folded field's tooltip lines come where the skill's behaviours speak (after its effects); gist phrases of folded behaviours come last (w82-cast-b, w82-cast-b1b, w83-cast-b1c).
- [taste] Coalescing's gist reads "holding it in place and engulfing it"; Brainfog's save-bonus clause sits in the disable line (w82-cast-b1b).
- [taste] Lovely Caster's gist: "Heals allies beside it."; Striking Features: "Somewhat increases attack stat and upgrades Strike." (w83-cast-b1c).
- [taste] Conspire's text says "Damage taken: -33% (ally)", not "Friendly fire taken: +0.33" (w83-cast-b1c).
- [taste] Home is a 13x7 plank floor with a door, a bench, a bedroll and a lantern, drawn in code (w83-home): `docs/agents/img/w83-home/`.
- [taste] Idea buttons show only icons; the score is the tooltip; a unit with no points has no ideas (w83-library-ideas): `docs/agents/img/w83-library-ideas/`.

## Wave 83 to 85 (2026-12-22)
- [taste] Flamecharmed's line says the rule ("Healed by allies: an ally's fire blow heals it by the share it resists past 100%"), not "from rank V" (w83-cast-b1d).
- [taste] The `guard` tag is shown "Guard ??"; Shields Up!'s lines read "Damage taken: -20% (guard) for 1 turn" and its gist "somewhat improving guard damage resistance" (w83-cast-b1d).
- [taste] Humbled reads with max_hp's line, not "N max HP cut" (w83-cast-b1d).
- [taste] The Ideas progress mark is a thin gold strip on the Ideas button's foot, no text (w84-ideas-chunk).
- [taste] One field for the skill tweak, `Effect.tweak`, not on Item or Skill; one pass, no chains (w84-skill-tweak).
- [taste] The Ring of Blue Blazes' line: "Skill rank: +1 (fire); gains Water; drawn blue" (w84-skill-tweak).

## Wave 85 to 86 (2026-12-22)
- [taste] Tests for debuff pricing are two: against a blow, and no stacking (w85-ai-debuffs).
- [taste] Plan hotbar slots are 22px squares along the screen's bottom edge (w86-misc-follow).
- [taste] The fang glyph is two fangs under a bar; four auto icons (brood, pack_hunt, quarry, wildcaller) redrawn: `docs/agents/img/w86-fang/sheet.png` (w86-misc-follow).
- [taste] Ring of Blue Blazes sits in Loot/alabaster with weight 1, like its other epics (w85-ai-debuffs).
- [taste] `lost()` counts the Dazed a new summon adds to bodies already held (w86-ai-follow).
- *Milestone `polish-16` tagged at 4bb678fd. The user's 2026-12-23 words on italics for interpreted direction are in `docs/agents/answers-2026-12-22.md`.*

## Wave 86 to 87 (2026-12-22)
- [taste] `bar_refusal` lives on Unit beside `bar_place` (w87-tidy).

## Waves 91 to 93 (2026-12-23)
- [taste] Reticle: inner lines get no halo, to keep the light thin diamond; the outline alone carries contrast. Shots `scratchpad/shot_w91-reticle-contrast/{before,after,compare}.png` (w91-reticle-contrast).
- [taste] Builders: UI builder theme row labels drop "Font" and "color" (the card and the swatch say it). UI check `.ui-check/{before,after}` (w92-builders).
- [taste] UI sounds are synthesized placeholders, unheard, until `FREESOUND_API_KEY` pulls real ones; each is a path swap in its cue. Visible: a pale 2 px focus ring on every screen, gold stays "chosen"; shots `.ui-check/{before,after}` (w92-ui-sound).
- [taste] Sound Lab: sample-browser library (arrows audition the row, Enter opens it, opening edits a copy, the game's cue changes only on Save) (w92-sound-lab).
- [taste] Sound Lab: review colour is the one list signal (gold unreviewed, green kept, red rejected), the second column the kind (w92-sound-lab).
- [taste] Sound Lab: pitch variance shows the game's jitter dimmed while unset; layout top bar / library left / wave / transport / sliders; shots `.ui-check/sl3/sounds-{wide,portrait}.png` (w92-sound-lab).
- [taste] Forges: key names Skillkey ??, Worldkey ??, Journeykey ??, Allkey ??, all legendary; Stash tabs Gear ?? and Consumables ?? beside the user's Key Items and Quest Items (w92-forges-plan).
- [taste] Forges: pattern kind labels "Burst ??", "Square ??", "Ring ??", "Line ??", "Wall ??", "Cone ??", "Cross ??", "Chain ??"; the Crucible mark is an anvil with a warm glow, `Ui.GOLD` label like the Library's (w92-forges-plan).
- [taste] Pattern: kind labels "Burst ??" etc. through `Pattern.label()`, ids plain; PatternView colours (caster `Ui.MOVE` outline, aim `Ui.GOLD` outline, cells `Ui.FOE` by level, level-0 dim); shot `scratchpad/shot_w93-pattern/views.png` (w93-pattern).
- [taste] Picker: Enter in the box takes the top row; an unmatched word is a last row "+ word". Order: pinned, recent picks (8 a scope), then the list; with a word, best score first. Recents in `user://forge_recent.json`. Enums stay OptionButtons; the "Known tags" tooltip is gone. Shots `scratchpad/uishot_after` (w93-kit-pick).

## Waves 93 to 95 (2026-12-23)
- [taste] Kit: pad RT / LT = next / previous section, Select+Start = New; New keeps the old work as `<kind>.prev`; Undo / Redo are bottom-bar buttons, History a closed card under the preview. Shots `scratchpad/shot_w93e/{before,after}` (w93-kit-edit).
- [taste] Crucible: tile icons drawn in code (spark, mountains, flame, speaker, window, lock) with per-forge tints, the glow breathes and embers rise; "UI builder" a plain label (no ??); Back 33 design px tall. Shots `scratchpad/shot_crucible/{before,after,after2}` (w94-crucible).
- [taste] Forge shell: marks "!" (bad, red) and "?" (warn, amber), the word beside it on focus and as its tooltip; the lock is the Crucible's padlock; "Try it (2)", "Save (3)" and "Add to game (3)" show the bad count; status line `N bad  M warn  <last action>`. Cues: save two rising notes, try a sweep into a ring, bad one soft low dip, good a rising ding, place a tiny tick. Shots `scratchpad/wt-w94-base/.ui-check/{before,after,after2}` (w94-kit-shell).
- [taste] Pixel: right mouse erases; pad LB / RB step the palette; the canvas starts at the largest zoom under 192 px; the palette is a drawn grid of 9 px swatches; tool labels Pen / Fill / Line / Pick / Mirror / Grid are plain (no ??). Shots `scratchpad/shot_w94/{a,b,c,d}` (w94-pixel).
- [taste] Snare's channel entry in SkillTerms reads `trap` (was the field name `lays`) (w95-verbs-a).

## Waves 95 to 96 (2026-12-23)
- [taste] Skillforge: chip labels are tag words as they are; pattern kind chips "Burst ??" etc. (`Pattern.KINDS`); the Status tab is named "Status" (the user's word), its class `EffectBuilder` (w95-skillforge).
- [taste] Worldforge: size words Small up to 5, Medium up to 9, Large above; key characters `#~,sS&%@+*=o^`; tabs "Tile" and "Set piece" are the user's words; nothing invented (w95-worldforge-tiles).
- [taste] Soulforge: bar title "Soulforge"; "Persona" is a one-word button that gives a unit a bio (w95-soulforge).
- [taste] Keys: a key's description reads "Key item: opens Soulforge"; new ` ??` names "Skillkey ??", "Worldkey ??", "Journeykey ??" and "Allkey ??" (Soulkey is the user's word) (w96-keys).
- *Host's merge call: the tab-name const is `TAB_NAME` only (`TAB` was folded into it; forges-requirements R75).*

## Waves 96 to 97 (2026-12-23)
- [taste] Map tab: title "Map builder"; tools Ground / Height / Anchor / Fill / Ring; height chip `x` ("Noise"); event values are the brush alone (w96-worldforge-maps).
- [taste] Allforge: tabs "Item", "Appearance", "Icon"; chip words are the enum words; no `./gall` script (w96-allforge).
- [taste] Scenarios: no icons yet (w97-scenarios).
- [taste] Soulforge Figure card: chips for Species, Body, Animation, Facial hair; preview lines "Dwarf, Stout" and "Bearded" when worn (w97-soul-species).
- *Host's merge call: the forge kit's Try it opens `Scenario.ARENA_MAP` through `Play.go` (24a22435).*

## Waves 97 to 98 (2026-12-23)
- [taste] Editor plugin screen: plain buttons, the forges' own names (w97-editor).
- [taste] grip's gist phrase: "holding it" for a bare grip, "drowning it" with drowns (w97-verbs-b).
- [taste] Journeyforge words: tabs "Journey", "Scenario"; "Steps", "+ Step", "Up", "Down", "x", "Party", "Start level", "Carried", "Plays", "Scene", "Put in journey"; Arena objective "Custom battle" (w98-journeyforge).

## Waves 98 to 99 (2026-12-23)
- [taste] Unit card test file: two tests, Soulforge shows the card and info_for equals what the HUD shows (w98-unitcard).
- [taste] Help: `builders.md` is the shared-kit page, same name (w98-polish-ui).
- [taste] Help "Recipes" section in `builders.md`: four title lines, one `god build` line (w99-recipes).

## Cloud batch (2026-12-24)
- [taste] Help page titles "Cast time", "The reticle", "The clock and sound", "Adjust UI" (help-today).
- [taste] Status names Cherished ??, Kindled ??, Grounded ??, Buoyed ?? and the four domain picks (w85-pray-rank-one).
