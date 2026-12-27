# review-8: PR 16 (folk cleric style and casts) review and fixes

Branch `review-8` off origin/folk-clerics @ 94595313, merged origin/main (aa8b3f91, has b2b55b6c ideas_test fix): clean, docs only.

## Facts
- Overlays come from `Util/folk_cleric.py build` (tables); fixes go in the tables, then build, bake, compose, grip build.
- Game cell is 32 px, pad 0 (composed figure strips 32 high): judge clipping at pad 0, not the sample's pad 8.
- Bare hands play the untweaked frames; staff/onehand get a tweak only where a cast lists `"tweaks"`; a frame's `tw.<t>` restores what it wants.
- Frames without `back` inherit the stand's `back: ["ar"]` via `folk.full`, so a tw restoring a frame needs `back: ["ar"]` (C()'s default), not `[]`.
- No new trig in the PR (halos are derived stamp strings): nothing to route through snap.

## Stability (before fixes)
- folk_cleric build/art, folk bake, compose, folk_grip build: clean except `mace-nne-ai.png` bytes (pixels identical; the PR's PNG was saved by another encoder). Left.
- FOLK_JITTER=±1e-12 bake+compose: clean.

## Findings
| # | sev | what | where | status |
|---|---|---|---|---|
| F1 | high | Mace/hammer head leaves the cell at the strike and recoil (style `attack`) and smite release/ease: the weapon vanishes for a frame, every body | 60-cleric attack strike w -10, recoil w 20; smite same | fixed: w -45 / 45 |
| F2 | high | Bless with a symbol (onehand): the raised near hand and symbol are drawn on the hair (gather: symbol on the scalp; charge/peak: hand on the head), cut at the cell top at large | 65 cleric_bless tw.onehand al [120,150]/ALOFT | fixed: symbol at the chest (gather), held out (charge/peak) with the flash beside it; ALOFT dropped; test updated |
| F3 | high | Bare-handed smite: the fist raised behind the head puts the flash over the face/hair (peak, and the charged frames) | cleric_smite base frames | fixed: bare fist goes up and out (FIST_UP = HIGH); weapons keep their frames via `tweaks` + `SMITE_TW` (weapon renders pixel-identical before/after, checked) |
| F4 | low | Small body, charged bare smite: the grown orb grazes the face front | cleric_smite_charged | note |
| F5 | low | Staff turn/bless/smite at stout and large: the tip flash is cut at the cell edge (32 px); edge-touch rate (13.5% sun cleric) in line with other casters (wizard 17.9%) | systemic | note |
| F6 | low | `folk_cleric.py --help` (any unknown command) prints nothing and exits 0 | main() | note |
| F7 | taste | Curse follow: the orb shrinks to a 2 px square far out, reads as a speck | cleric_curse follow | note |
| F8 | taste | Idle/ready: frames 7 and 0 identical (a held beat at the loop seam); mace pray_held holds pairs (reads as 4 frames) | style, PRAY_HELD | note |
| F9 | pre-existing | `figure.py check` KeyError 'slot' on folk skirt parts (`kind`, no `slot`) | Util/figure.py anchored | not this PR |
| F10 | pre-existing | skill.py lint: known_tags.json stale | | not this PR |

## Calls
- [T1] The near hand can't clear the head (doc's own reach note), so "symbol raised over the head" is replaced by "held out before the chest"; the blessing still reads by its flash and motes.
- [T2][taste] Bless onehand is less dramatic now; the Duet may prefer a far-hand gesture or a different flourish.
- [T1] Strike w -45 (the grip quantizes: -28 still drew the head off-cell); recoil/ease w 45.
- [T0] Bless onehand flash at hand_l dx 3 dy -1 (dy -2 or 0 touched the face).
- [T1] Look-gate baseline rewritten for cleric keys only (non-cleric drift from the main merge left as it was); one new fx SPECK (the bless flash's spark), same class the cleric doc already accepts; total errors 2837 -> 2829.

## Checks and tests
- start: targeted 1794 checks, 0 failed (152 tests); full 18613 checks, 0 failed (1820 tests); gate 0 new; --godot no RUNTIME_DIFF; selftest 34/34.
- final: targeted 1794/0; full 18613 checks, 0 failed (1820 tests); gate 0 new (2829 errors vs 2837); --godot no RUNTIME_DIFF; selftest 34/34; tool checks 0 errors; launch only "11 resources still in use".

Crops: S/review8/ (c-*.png before, x-*.png after).
