# Throwaway prototype for docs/plans/tileparts.md: dual-grid marching squares, parts -> composed tiles, cache by signature.
import math, random, sys, time
from PIL import Image
T = 32; MACRO = 4  # a ground's macro texture spans 4x4 tiles (periodic), sampled by world position: 16 windows, no repeat under 4 tiles
def hexc(h): h = h.lstrip('#'); return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))
RAMPS = {  # 4 tones deep..light (ramps.json style)
 'grass': ['#3e5a2f', '#4a6737', '#586c42', '#6f8350'],
 'dirt':  ['#6b4a33', '#8a6142', '#a57a52', '#c39a6a'],
 'stone': ['#4a4a52', '#5e5e66', '#76767e', '#8e8e94'],
 'water': ['#2d3f8a', '#3c55b0', '#5470d0', '#8fb0f0'],
}
PRIORITY = {'water': 0, 'dirt': 1, 'grass': 2, 'stone': 3}  # higher draws over lower at a transition
def pnoise(seed, period, cells):  # periodic value noise on a period x period px canvas, `cells` lattice
    rnd = random.Random(seed); g = [[rnd.random() for _ in range(cells)] for _ in range(cells)]
    step = period / cells
    def f(x, y):
        x %= period; y %= period; gx, gy = x / step, y / step
        i, j = int(gx), int(gy); fx, fy = gx - i, gy - j
        fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
        a = g[j % cells][i % cells]; b = g[j % cells][(i + 1) % cells]; c = g[(j + 1) % cells][i % cells]; d = g[(j + 1) % cells][(i + 1) % cells]
        return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy
    return f
# --- parts: base (ramp + macro noise), speckle decal, edge profile
def base_macro(name, seed):
    P = T * MACRO; n1 = pnoise(seed, P, 8); n2 = pnoise(seed + 1, P, 32); ramp = [hexc(c) for c in RAMPS[name]]
    img = Image.new('RGBA', (P, P)); px = img.load()
    for y in range(P):
        for x in range(P):
            v = 0.65 * n1(x, y) + 0.35 * n2(x, y)
            k = 0 if v < 0.28 else 1 if v < 0.5 else 2 if v < 0.75 else 3
            px[x, y] = ramp[k] + (255,)
    return img
EDGE = pnoise(99, T, 4)  # the edge profile part: periodic in a tile, so 16 fixed masks still meet across cells
def mask(bits, rough=0.22):  # bits: corners TL, TR, BL, BR in -> 1; bilinear field + edge noise, threshold .5 (marching squares)
    tl, tr, bl, br = [(bits >> i) & 1 for i in range(4)]
    m = [[0] * T for _ in range(T)]
    for y in range(T):
        for x in range(T):
            u, v = (x + 0.5) / T, (y + 0.5) / T
            f = (tl * (1 - u) + tr * u) * (1 - v) + (bl * (1 - u) + br * u) * v
            f += (EDGE(x, y) - 0.5) * rough * 2
            m[y][x] = 1 if f >= 0.5 else 0
    return m
MASKS = [mask(b) for b in range(16)]
def world(W, H, seed=4):  # a sample field: water pond, dirt path, stone outcrop on grass, with heights
    rnd = random.Random(seed); g = [['grass'] * W for _ in range(H)]; h = [[0] * W for _ in range(H)]
    for y in range(H):
        for x in range(W):
            if (x - 3) ** 2 + (y - 6) ** 2 < 7: g[y][x] = 'water'
            elif abs(y - (x * 0.45 + 1)) < 1.0: g[y][x] = 'dirt'
            elif (x - 11) ** 2 * 0.6 + (y - 2.5) ** 2 < 6: g[y][x] = 'stone'; h[y][x] = 1
    return g, h
def compose(g, h, macro):
    H, W = len(g), len(g[0]); cache = {}; out = Image.new('RGBA', ((W + 1) * T, (H + 1) * T))
    t0 = time.time()
    for j in range(H + 1):
        for i in range(W + 1):  # display cell (i, j): corners are world cells (i-1, j-1) .. (i, j), drawn offset by half a tile
            cs = [(i - 1, j - 1), (i, j - 1), (i - 1, j), (i, j)]
            ters = [g[min(max(y, 0), H - 1)][min(max(x, 0), W - 1)] for x, y in cs]
            hs = [h[min(max(y, 0), H - 1)][min(max(x, 0), W - 1)] for x, y in cs]
            win = (i % MACRO, j % MACRO)
            hb = sum(1 << k for k in range(4) if hs[k] > min(hs))
            key = (tuple(ters), win, hb)
            if key not in cache:
                tile = Image.new('RGBA', (T, T))
                for t in sorted(set(ters), key=PRIORITY.get):
                    bits = sum(1 << k for k in range(4) if PRIORITY[ters[k]] >= PRIORITY[t])
                    src = macro[t].crop((win[0] * T, win[1] * T, win[0] * T + T, win[1] * T + T))
                    m = Image.new('L', (T, T)); mp = m.load()
                    for y in range(T):
                        for x in range(T): mp[x, y] = 255 * MASKS[bits][y][x]
                    tile.paste(src, (0, 0), m)
                if hb and hb != 15:  # cliff part: a lit rim on the high side, a shadow below the drop (south and east faces)
                    hm = MASKS[hb]; tp = tile.load()
                    for y in range(T):
                        for x in range(T):
                            r, gg, b, a = tp[x, y]
                            if hm[y][x] and (y + 1 < T and not hm[y + 1][x] or x + 1 < T and not hm[y][x + 1]): tp[x, y] = (min(r + 40, 255), min(gg + 40, 255), min(b + 40, 255), a)
                            elif not hm[y][x] and (y > 1 and hm[y - 1][x] or y > 2 and hm[y - 2][x]): tp[x, y] = (r * 3 // 5, gg * 3 // 5, b * 3 // 5, a)
                cache[key] = tile
            out.paste(cache[key], (i * T, j * T))
    return out.crop((T // 2, T // 2, W * T + T // 2, H * T + T // 2)), len(cache), time.time() - t0
if __name__ == '__main__':
    out = sys.argv[1]
    macro = {n: base_macro(n, 10 + k) for k, n in enumerate(RAMPS)}
    g, h = world(16, 10)
    img, uniq, dt = compose(g, h, macro)
    img.resize((img.width * 2, img.height * 2), Image.NEAREST).save(out + '/dualgrid_map.png')
    sheet = Image.new('RGBA', (16 * (T + 2), T), (0, 0, 0, 0))
    for b in range(16):
        m = Image.new('RGBA', (T, T)); mp = m.load()
        for y in range(T):
            for x in range(T): mp[x, y] = (230, 220, 180, 255) if MASKS[b][y][x] else (60, 90, 50, 255)
        sheet.paste(m, (b * (T + 2), 0))
    sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(out + '/dualgrid_masks.png')
    # seam test: every pair of horizontally/vertically adjacent masks agrees along the shared edge where the shared corners agree
    bad = 0
    for a in range(16):
        for b in range(16):
            if (a >> 1 & 1) == (b & 1) and (a >> 3 & 1) == (b >> 2 & 1):  # a's right corners == b's left corners
                bad += sum(MASKS[a][y][T - 1] != MASKS[b][y][0] and abs(MASKS[a][y][T-1]-MASKS[b][y][0]) for y in range(T)) > 3
    print('display cells', 17 * 11, 'unique composed tiles', uniq, 'compose s %.2f (python)' % dt, 'edge pairs with >3px step', bad)
