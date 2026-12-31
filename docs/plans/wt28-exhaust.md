# wt28-exhaust (?986 open items)
- `Exhaustion.open` Skill -> Array[Skill]: used() adds, Battle._settle_wear() erases each wear's skill, recover() clears; potency() checks `s in open`. A mid-cast reaction no longer frees the outer cast's held strength.
- Test: exhaustion_test.test_potency row (mutation: revert to single -> fails).
- pillars.md: two PR 28 interpretive bullets italicised, wording unchanged. ui.md: 3 `'"'"'` -> `'`.
## Calls
- [T1] array over per-wear keying: minimal, same-skill nesting shares one held entry as before.
