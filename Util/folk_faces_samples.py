#!/usr/bin/env python3
"""Review samples of faces, emotes and injuries (docs/folk/faces.md) from frames the Godot runtime rendered from the live part tree:

  FOLK_CAPTURE=/tmp/fcap godot --headless --path . -s Tests/run.gd -- folk_faces
  python3 Util/folk_faces_samples.py /tmp/fcap [out_dir]

Stills are named still__<sample>__<NN>-<label>.png: each sample becomes faces-<sample>.png, a strip of 8x cells and of the head at 16x
under them. Emote frames <sample>__<emote>__<NN>.png become faces-<sample>-<emote>.gif (8x, 16 fps) and a contact strip .png."""
import os
import sys
from collections import defaultdict

from PIL import Image

Z = 8
HZ = 16
BG = (58, 64, 72, 255)
FPS = 16


def on_bg(img):
    bg = Image.new("RGBA", img.size, BG)
    bg.alpha_composite(img.convert("RGBA"))
    return bg


def big(img, z=Z):
    return img.resize((img.width * z, img.height * z), Image.NEAREST)


def head_box(imgs):
    """The box round every frame's upper body (the opaque pixels of rows 0..20), a little padded."""
    x0, y0, x1, y1 = 32, 32, 0, 0
    for im in imgs:
        a = im.convert("RGBA").getchannel("A").crop((0, 0, 32, 19))
        b = a.getbbox()
        if b:
            x0, y0, x1, y1 = min(x0, b[0]), min(y0, b[1]), max(x1, b[2]), max(y1, b[3])
    return (max(x0 - 1, 0), max(y0 - 1, 0), min(x1 + 1, 32), min(y1 + 1, 32))


def main():
    src = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else "/mnt/project-files/screenshots/tavern"
    os.makedirs(out, exist_ok=True)
    stills, plays = defaultdict(list), defaultdict(list)
    for f in sorted(os.listdir(src)):
        if not f.endswith(".png"):
            continue
        parts = f[:-4].split("__")
        if parts[0] == "still" and len(parts) == 3:
            stills[parts[1]].append(os.path.join(src, f))
        elif len(parts) == 3:
            plays[(parts[0], parts[1])].append(os.path.join(src, f))
    for s, files in sorted(stills.items()):
        ims = [Image.open(f).convert("RGBA") for f in files]
        box = head_box(ims)
        hw, hh = box[2] - box[0], box[3] - box[1]
        cw = max(32 * Z, hw * HZ)
        sheet = Image.new("RGBA", (len(ims) * (cw + 8) + 8, 32 * Z + hh * HZ + 24), (30, 30, 36, 255))
        for i, im in enumerate(ims):
            x = 8 + i * (cw + 8)
            sheet.paste(big(on_bg(im)), (x + (cw - 32 * Z) // 2, 8))
            sheet.paste(big(on_bg(im.crop(box)), HZ), (x + (cw - hw * HZ) // 2, 16 + 32 * Z))
        sheet.save(os.path.join(out, "faces-%s.png" % s))
        print("wrote faces-%s.png (%s)" % (s, ", ".join(os.path.basename(f)[:-4].split("__")[2].split("-", 1)[1] for f in files)))
    for (s, e), files in sorted(plays.items()):
        frames = [on_bg(Image.open(f)) for f in files]
        gif = [big(f).convert("P", palette=Image.ADAPTIVE) for f in frames]
        gif[0].save(os.path.join(out, "faces-%s-%s.gif" % (s, e)), save_all=True, append_images=gif[1:], duration=1000 // FPS, loop=0, disposal=2)
        step = max(1, len(frames) // 12)
        pick = frames[::step]
        strip = Image.new("RGBA", (len(pick) * 33 - 1, 32), (30, 30, 36, 255))
        for i, f in enumerate(pick):
            strip.paste(f, (i * 33, 0))
        big(strip).save(os.path.join(out, "faces-%s-%s.png" % (s, e)))
        print("wrote faces-%s-%s (.gif %d frames, .png every %d)" % (s, e, len(frames), step))


if __name__ == "__main__":
    main()
