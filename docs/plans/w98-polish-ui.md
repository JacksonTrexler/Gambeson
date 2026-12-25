# w98-polish-ui

Hard requirements (forges-requirements.md, bars): no instruction sentences in menus (how-to in Help); ui_check at eight sizes before/after, shots looked at; lean tests; Picker is the kit's choice widget.
- Own: Scripts/SoundLab/, Util/ui_check.gd, docs/help/*.md, PersonaBuilder.gd, own tests.
- Start suite: see end of file.

## Calls
- [T0] SoundLab WIDE_GRID 560 -> 440 design px: wide is 480, mac 504, mac_big 512 design px, so 560 never fired below ultrawide-ish; 440 gives two columns at all three, Fade out in view (shots).
- [T1] ui_check worldforge/worldforge_piece: the branch lacked `return true` (fell to the final `return false`); added.

## Done
1-2: sound lab two columns; ui_check states capture.
- [T1] Persona vocab: Form opt `vocab` ({prop: entries}) gives Fields.TagList a vocabulary: picks only from it, no typed words, outside word refused by put(), a held outside word red with a "Not a known word" hover. also = Bio.BEHAVIOURS; favours = God.all() ids; prefers = Unit.POSTURES + active/passive/toggle + Catalogue.tags() (what Skill.fits reads).
- [T2][taste] Help: builders.md became the shared-kit page (marks, tabs, drafts/undo, keys), same name, so index.md is unchanged.
- Bug caught by suite: vocab aliasing in open_picker (fixed by duplicate()).
## Done
3: crucible.md, builders.md; help.py check ok. 4: test soulforge_test.test_persona_tag_lists_take_only_their_vocabulary (mutation: dropping allows() fails 3 checks).
Suite: start 16837 checks 1 failed (1687 tests); end 16843 checks 0 failed (1688). Shots: S/shot_w98ui_before, _a, _b.
