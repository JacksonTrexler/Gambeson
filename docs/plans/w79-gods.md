# w79-gods: Luun and Garbulon build-out (cards 1, 2, 4, then 3)

Brief: `docs/plans/gods-luun-garbulon.md` (F290). Baseline suite: 15430 checks, 0 failed (1477 tests).

## Calls
- [T1] Garbulon keeps `tag = dark` (its damage tag; saves/tests green); "dark" leaves only its domains.
- [T1] Garbulon's pool gains an Illusion school in Dark's place: new `Gods/tabs/illusion.tres` (School, `Trees/illusion.tres`), so a Garbulon cleric's School slot can take the illusion half. Pool: Illusion, Shadow, Slayer, Ruffianism.
- [T0] Illusion tab colour #9e73c7.
- [T1] Luun's pool: Havoc, Slayer, Dark, Shadow, Ruffianism (Dark added; nothing dropped).

## Done
1. Data moves: `Gods/luun.tres` ("dark, moon", +Dark), `Gods/garbulon.tres` ("illusion, pain", Dark -> Illusion). Test: `gods_test.test_domains` +2 checks (mutation: revert the Gods files, both fail).
