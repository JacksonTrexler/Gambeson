# w86-misc-follow: four queue cards

## As built
- ?839 `HUD._keep_xp` keeps `_xp_won` as it stood before each journal entry (last 24); `_on_undone` restores it. Test: `hud_test.test_end_screen_undone` (tally drops). Mutation: restore removed -> fails.
- ?817 `Battle.plan_landing`: a glare-tagged skill's Blow `mult *= strength` (the glare's share, decay too). Test `glare_test.test_tier_scaled`. Mutation: line removed -> fails.
- ?822 `Util/icon.py` fang: two fangs under a bar. Redrew the 4 auto icons that used it (brood, pack_hunt, quarry, wildcaller; each verified byte-equal to the old auto output, none hand art). Sheet `docs/agents/img/w86-fang/sheet.png`.
- ?819 `LibraryDesk`: a `Hotbar` row of `SkillSlot`s under the plan's skills screen; drop (from the tree or another slot) -> `Unit.bar_place`, right-click or drag off -> `bar_clear`; saved with the build already (`bar` in Builds.KEYS). `SkillTree._aside` made public `aside` so the desk's visibility handler does not close the plan while a skill is dragged. Test `library_test.test_desk` (moved skill lands in the saved bar). Mutation: bar_place removed -> fails.

## Calls
- [T1] The battle hotbar's arrange code lives inside HUD; the desk reuses the shared parts (SkillSlot drag/drop signals, Unit.bar_place/bar_clear), not HUD.
- [T1] A glare's decay also scales damage (strength carries both).
- [T2][taste] Plan hotbar slots are 22px squares along the screen's bottom edge.
- [T1] Fang redraw only on icons byte-equal to the old auto draw.
