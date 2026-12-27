#!/usr/bin/env python3
"""Review samples of runtime composition (docs/folk/runtime.md) from frames the Godot runtime rendered from the live part tree:

  FOLK_CAPTURE=/tmp/cap godot --headless --path . -s Tests/run.gd -- folk_runtime
  python3 Util/folk_runtime_samples.py /tmp/cap [out_dir]

Frames are named <sample>__<anim>__<NN>.png (32 x 32 cells, the tree's render()). Writes runtime-<sample>-<anim>.png (an 8x strip on a
ground-coloured backdrop) and runtime-<sample>-<anim>.gif (8x, 16 fps), and runtime-overview.gif (every sample's first animation side by
side, looping)."""
import os
import sys
from collections import defaultdict

from PIL import Image

Z = 8
BG = (90, 143, 60, 255)  # the sampler's grass
FPS = 16


def load(src):
    groups = defaultdict(list)
    for f in sorted(os.listdir(src)):
        if f.endswith(".png") and f.count("__") == 2:
            s, a, n = f[:-4].split("__")
            groups[(s, a)].append(os.path.join(src, f))
    return groups


def on_bg(img):
    bg = Image.new("RGBA", img.size, BG)
    bg.alpha_composite(img.convert("RGBA"))
    return bg


def big(img):
    return img.resize((img.width * Z, img.height * Z), Image.NEAREST)


def main():
    src = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else "/mnt/project-files/screenshots/tavern"
    os.makedirs(out, exist_ok=True)
    groups = load(src)
    firsts = {}
    for (s, a), files in sorted(groups.items()):
        frames = [on_bg(Image.open(f)) for f in files]
        w, h = frames[0].size
        strip = Image.new("RGBA", (w * len(frames) + (len(frames) - 1), h), (40, 40, 40, 255))
        for i, f in enumerate(frames):
            strip.paste(f, (i * (w + 1), 0))
        big(strip).save(os.path.join(out, "runtime-%s-%s.png" % (s, a)))
        gif = [big(f).convert("P", palette=Image.ADAPTIVE) for f in frames]
        gif[0].save(os.path.join(out, "runtime-%s-%s.gif" % (s, a)), save_all=True, append_images=gif[1:], duration=1000 // FPS, loop=0,
                    disposal=2)
        firsts.setdefault(s, []).append(frames)
        print("wrote runtime-%s-%s (.png .gif), %d frames" % (s, a, len(frames)))
    # the overview: each sample's animations played in turn, side by side
    seqs = {s: [f for fr in v for f in fr] for s, v in firsts.items()}
    if seqs:
        n = max(len(v) for v in seqs.values())
        w, h = 32, 32
        names = sorted(seqs)
        out_frames = []
        for i in range(n):
            canvas = Image.new("RGBA", (len(names) * (w + 4) + 4, h + 4), BG)
            for j, s in enumerate(names):
                v = seqs[s]
                canvas.alpha_composite(v[i % len(v)], (4 + j * (w + 4), 2))
            out_frames.append(big(canvas).convert("P", palette=Image.ADAPTIVE))
        out_frames[0].save(os.path.join(out, "runtime-overview.gif"), save_all=True, append_images=out_frames[1:], duration=1000 // FPS,
                           loop=0, disposal=2)
        print("wrote runtime-overview.gif (%s)" % ", ".join(names))


if __name__ == "__main__":
    main()
