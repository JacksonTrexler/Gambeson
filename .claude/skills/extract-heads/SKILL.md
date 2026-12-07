---
name: extract-heads
description: Crop the head off full unit and monster sprites into Assets/heads/<sheet>/<name>-head.png for later customization (Util/sprites.py heads), then reject bad crops on contact sheets. Use when art needs heads as separate layers.
---

# Extracting heads

```
python3 Util/sprites.py heads <folder|png...> [--out Assets/heads] [--match "unit-*,monster-*"] [--skip "*-head-*"] [--fraction 0.4] [--neck 0.75] [--all-parts] [--dry-run]
python3 Util/sprites.py contact Assets/heads/<sheet> --cols 10 --rows 6 --zoom 10 --out <scratch dir>
```
- Head rows: from the top of the opaque bbox down to the neck, the narrowest row (in the top 60%) under `--neck` x the widest head row; else the top `--fraction` of the height (the log says `neck` or `fraction` per sprite).
- Only the largest island of the crop is kept (drops a held weapon or loose hand); `--all-parts` keeps all.
- Sprites already heads (`*-head-*`) are skipped. Output `/Assets/heads/` is gitignored (for now, the user's word); nothing in the sorted sheets is touched.
- Review (20/80): a Sonnet or Haiku agent reads the contact sheets and lists crops that are not a head (blobs, floaters, golems, treants, wings cut off, weapons kept, 2-3 px specks); delete those PNGs from Assets/heads. Don't tune per sprite; rerun with another `--neck` only if a whole sheet is off.
- Works best on humanoids with a visible neck; on blobs and wide monsters the fraction fallback is a guess.
