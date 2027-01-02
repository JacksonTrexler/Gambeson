# wt29-verifyhold (ws-verify-hold ?932)
Goal: verify SoulOps `hold` against FolkItems.fits / FolkGrip.fits (PR 18 merged via PR 36).
## Finding
SoulOps._hold already calls `fi.fits(d.spec(), slot, path)` (light orb and plain items): no code fix needed. Species play no part in fits (halfling staff, orc holy symbol both ok); two_hand/bow tag refused in off; a two-hander (grip two) in main refused while an off item is held; off item refused while main is two-handed.
## Tests
`soulops_test.test_dress_words_and_the_dresser_make_the_same_unit`: kept halfling staff / orc holy symbol / claymore-off rows; added two rows: off item refused `no_room` beside a held claymore; claymore refused in main beside an off item. "before FolkItems" branch kept (FolkItems absent => no_room). Unverified notes dropped (SoulOps comment, ws2-dress.md).
Mutation: fit check replaced by `if false` -> rows fail; restored.
## Report-only (ws-swap-folk-put)
- `SoulOps._folk_put/_folk_spec/_folk_garb`: still exist, static funcs in SoulOps.gd (~652-660); used by hair, beard, wear, garb, hold.
- `UvDoll` has no setters (only `spec()` getter at uv_doll.gd:195; no set_/put funcs), so the swap is not yet possible.
- `SoulDresser` exists (Scripts/Builders/SoulDresser.gd), used by LookBuilder; Tavern.gd does not use it or SoulOps. ws-swap-folk-put still waits.
