# wt11-pypixels (?956 wt-pixels-python)

`python3 Util/tile.py px <part> <tone|clear> [x,y ...] [--src FILE] [--out FILE]` is TileOps' `px` on a part file (Python has no verb-line layer, so a subcommand).

Calls:
- Grey for tone t of n: `(t*256+n-1)//n`, as Godot. n is the first slot's ramp length (no look override; a part file has no look).
- Writes Godot's saved format (sub_resource Image, RGBA8 32x32 base64); a blank canvas drops the Image and the `pixels` line.
- `--src`/`--out` let a test run it on a copy; default is in place on `Assets/tiles/parts/<part>.tres`. "Adds the part to the look" has no Python meaning (no look), so not done.
- Test: `tileops_test.test_px_python_writes_what_the_godot_verb_writes` shells the tool line by line and compares canvas bytes and composed tile with the Godot verb.

Mutation: grey `(t*256+n)//n` (off by one) fails "the same lines leave the same canvas bytes"; restored.
