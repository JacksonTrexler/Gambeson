# w91-reticle-contrast: a locked reticle holds on any ground (follow-up of ?866)

Goal: a stat-coloured reticle close to the ground's colour (DEX green on grass) reads weakly; one generic rule, every number a `ReticleTuning` export.

## As built
- `Overlay._on_ground(r)`: adds `ground` (average opaque colour of the tile's atlas art, cached per source and atlas coords) to a reticle (and a burst's) before `Reticle.parts`.
- `Reticle.halo_for(cols, ground, t)`: the line under the outline. Colour black, or white if the darkest line colour has luminance < `halo_flip`. Alpha lerps `halo_max` (line and ground alike in luminance) to `shadow` (gap >= `halo_ok`). No `ground` in the reticle: the old plain dark `shadow`. `Reticle.luma`: sRGB-linear relative luminance.
- `ReticleTuning`: `halo_extra` 1.0 px, `halo_max` 0.7, `halo_ok` 0.25, `halo_flip` 0.05; builds on `shadow` (the floor).
- Halo now also under the filling stat-coloured trace (before only under the white base). Inner lines stay bare (the diamond stays light and thin).
- Test: `reticle_test.test_halo_holds_on_any_ground`.

## Calls
- [T0] Numbers above, all in `Tuning/reticle.tres` defaults (class defaults, file has none overridden).
- [T1] Always on, strength by contrast (not an on/off switch by threshold): one continuous rule, floor = the existing `shadow`.
- [T1] Halo colour from the line's own luminance, not the ground's: a first try (black or white by best contrast with both) washed the stat colours out against a white halo; black under any stat colour is what reads.
- [T1] Ground = the tile art's average colour, not layers/overlays on top (fog, washes, ground effects): the cheap stable read; the halo is only the safety net.
- [T2][taste] Inner lines get no halo, to keep the spec's light thin diamond; the outline alone carries the contrast.

## Mutation spot-check
- `need := 1.0` (ignore the line/ground gap): `the halo is stronger where line and ground are alike` fails.

## Seen
`S/shot_w91-reticle-contrast/{before,after,compare}.png` (live battle, 6 stat colours locked on grass, rough ground and water; 1920x1080). Stone is not on the starter map: rough (brown rock) stands in. After: a dark outline holds on grass for orange, blue, teal; before it sank.
