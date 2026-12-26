# review-7: review of bioforge-2 02aaf7cd / f0b62a84 / 26bd94db (posture slider, belt shade, skirt cloths, lantern nudge)

## Facts
- Base origin/bioforge-2 @ 26bd94db.
- Stability: bake + compose + grip build on this Mac: pixels identical, but all 87 strip/figure PNGs differ in bytes (02aaf7cd was encoded by another zlib/Pillow). FOLK_JITTER=+-1e-12: pixel-identical, JSON clean.
- Posture code adds integer degrees to the existing `lean` (already snapped trig in folk.py skin); no new trig/rounding.

## Calls
- [T1] PNG byte churn is an encoder difference, not instability: fix by `folk.save_png` (skip the write when the file already holds the same pixels) in bake, compose, part writes and folk_armor's figures. Commit 1.

## Done
