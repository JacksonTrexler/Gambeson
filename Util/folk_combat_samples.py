#!/usr/bin/env python3
"""Review samples of combat motion (docs/folk/combat.md) from frames the Godot runtime rendered from the live part tree:

  FOLK_CAPTURE=/tmp/ccap godot --headless --path . -s Tests/run.gd -- folk_combat
  python3 Util/folk_combat_samples.py /tmp/ccap [out_dir]

Frames are named <sample>__<column>__<NNN>.png (32 x 32 cells). Each sample becomes combat-<sample>.gif (8x, 24 fps; its columns side by
side, each looping its own frames) and combat-<sample>.png (an 8x strip: one row per column, every frame left to right)."""
import os
import sys
from collections import defaultdict

from PIL import Image

Z = 8
BG = (38, 44, 58, 255)  # a dusk backdrop: the glints and gleams read against it
GROUND = (64, 74, 58, 255)
FPS = 24


def on_bg(img):
    bg = Image.new("RGBA", img.size, BG)
    for y in range(31, img.height):
        for x in range(img.width):
            bg.putpixel((x, y), GROUND)
    bg.alpha_composite(img.convert("RGBA"))
    return bg


def big(img):
    return img.resize((img.width * Z, img.height * Z), Image.NEAREST)


def main():
    src = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else "/mnt/project-files/screenshots/tavern"
    os.makedirs(out, exist_ok=True)
    groups = defaultdict(lambda: defaultdict(list))
    for f in sorted(os.listdir(src)):
        if f.endswith(".png") and f.count("__") == 2:
            s, c, n = f[:-4].split("__")
            groups[s][c].append(os.path.join(src, f))
    for s, cols in sorted(groups.items()):
        seqs = [[on_bg(Image.open(f)) for f in files] for _, files in sorted(cols.items())]
        w, h = seqs[0][0].size
        longest = max(len(q) for q in seqs)
        strip = Image.new("RGBA", (w * longest + longest - 1, h * len(seqs) + len(seqs) - 1), (20, 20, 20, 255))
        for r, q in enumerate(seqs):
            for i, f in enumerate(q):
                strip.paste(f, (i * (w + 1), r * (h + 1)))
        big(strip).save(os.path.join(out, "combat-%s.png" % s))
        gif = []
        for i in range(longest):
            fr = Image.new("RGBA", (w * len(seqs) + len(seqs) - 1, h), (20, 20, 20, 255))
            for c, q in enumerate(seqs):
                fr.paste(q[i % len(q)], (c * (w + 1), 0))
            gif.append(big(fr).convert("P", palette=Image.ADAPTIVE))
        gif[0].save(os.path.join(out, "combat-%s.gif" % s), save_all=True, append_images=gif[1:], duration=1000 // FPS, loop=0, disposal=2)
        print("wrote combat-%s (.png .gif): %d columns, %d frames" % (s, len(seqs), longest))


if __name__ == "__main__":
    main()
