# 月霞的模型：楓樹、竹子、日式建築。輸出 env_isle.json 和自己的貼圖，匯入：godot --headless -s tools/art/import_art.gd -- isle
# 沿用 scenery.py 的積木（G、cyl、trunk、bough…）；單位公尺，建築的正面朝 -z
import json, math, os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scenery as S
from scenery import G, UP, bough, trunk, rotm, cyl
S.M.clear(); M = S.M; H = os.path.dirname(os.path.abspath(__file__)); K = 1.6

# ---------- 貼圖：白牆、黑灰陶瓦、茅草 ----------
OUT = H + '/tex_isle'; os.makedirs(OUT, exist_ok=True)
def noise(n, f, seed):
    g = np.random.default_rng(seed).random((f, f)); t = np.arange(n) * f / n; i = t.astype(int); u = t - i; u = u * u * (3 - 2 * u); j = (i + 1) % f
    a = g[np.ix_(i, i)] * (1 - u) + g[np.ix_(i, j)] * u; b = g[np.ix_(j, i)] * (1 - u) + g[np.ix_(j, j)] * u; return a * (1 - u[:, None]) + b * u[:, None]
def pal(v, cols):
    c = np.array([[k >> 16 & 255, k >> 8 & 255, k & 255] for k in cols], float); return c[np.clip((v * len(cols)).astype(int), 0, len(cols) - 1)]
n = 64; r = np.random.default_rng(3)
v = .62 + .30 * (noise(n, 4, 1) - .5) + .30 * (noise(n, 16, 2) - .5); v += (r.random((n, n)) < .03) * -.2
Image.fromarray(pal(v, [0x8d8782, 0xa8a29a, 0xc2bbb0, 0xd6cfc2, 0xe6e0d4, 0xf0ebe0]).astype(np.uint8)).save(OUT + '/plaster.png')
im = np.zeros((n, n))                                             # 瓦：直的一壟一壟，每 8 格一列瓦口
for y in range(n):
    for x in range(n):
        q = (x % 8) / 7 * 2 - 1; ro = math.sqrt(max(0, 1 - q * q)) if x % 16 < 8 else .30 + .25 * abs(q)
        im[y, x] = .16 + .55 * ro - (.30 if y % 8 == 7 else 0) + (.12 if y % 8 == 0 else 0)
im += .20 * (noise(n, 16, 7) - .5) + .16 * (noise(n, 4, 8) - .5)
Image.fromarray(pal(im, [0x1b1d25, 0x292c36, 0x3a3e4a, 0x4e535f, 0x666b76, 0x82868e]).astype(np.uint8)).save(OUT + '/kawara.png')
v = np.zeros((n, n)) + .5                                          # 茅草：一層一層往下垂的細草
for _ in range(2600):
    x, y, L = r.integers(0, n), r.integers(0, n), r.integers(3, 9); k = r.uniform(.15, .95)
    for i in range(L): v[(y + i) % n, x] = k - i * .03
v -= (np.arange(n)[:, None] % 16 > 13) * .25
Image.fromarray(pal(v, [0x2f2822, 0x4a3f33, 0x655644, 0x7f6c52, 0x988363, 0xb09b78]).astype(np.uint8)).save(OUT + '/thatch.png')

# ---------- 楓樹：矮、開展、樹冠一層一層像雲 ----------
def retex(name, new):
    for k in (name, name + '_sh'):
        if 'tree' in M[k] and not k.endswith('_sh'): M[k] = {new: M[k]['tree']}
def maple():
    g = G(); r = np.random.default_rng(12); at = trunk(g, 5.4, .27, .5, 7, 6); bl = []
    for b in range(5):                                             # 主枝
        a = b * 1.257 + r.uniform(-.25, .25); d = np.array([math.cos(a), 0, math.sin(a)]); o = at(1.9 + b * .35); L = r.uniform(2.5, 3.3); e = o + d * L * .72 + UP * L * .75
        sd = np.array([-d[2], 0, d[0]]); w = .10
        for q in (sd, np.cross(d, sd)): g.tri('tree', [o - q * w * 1.5, o + q * w * 1.5, e + q * w * .4, e - q * w * .4], [q + UP * .3] * 4, [(16, 0), (16.4, 0), (16.4, -1.6), (16, -1.6)], [(.8, .8, .8, 0)] * 4, [0, 1, 2, 0, 2, 3])
        for lay in range(3):
            c = o + d * L * (.30 + .30 * lay) + UP * (1.5 + lay * .95 + r.uniform(-.2, .3)); LL = 2.7 - lay * .35
            for j in range(4):
                a2 = a + j * 1.57 + r.uniform(-.4, .4); d2 = np.array([math.cos(a2), 0, math.sin(a2)]); s = LL * r.uniform(.72, 1.1); k = .54 + .12 * lay
                bough(g, c - d2 * .25, d2, s, s * .42 + .15, .24, .30, 1, k, k + .46, .7, r.uniform(-.5, .5))
            bl.append((c[1], LL * 1.4, 1, a))
    c = at(5.0)
    for j in range(7): a = j * .9; bough(g, c + UP * r.uniform(-.2, .8), np.array([math.cos(a), 0, math.sin(a)]), 2.3, 1.05, .5, .35, 1, .72, 1.12, .8, r.uniform(-.3, .5))
    M['maple'] = g.s; S.shadow('maple', 5.6, bl, .24)
    q = M['maple_sh']['tree']; M['maple'] = {'maple': M['maple']['tree']}
def bamboo():
    g = G(); r = np.random.default_rng(5); bl = []
    for b in range(6):
        a = b * 1.05 + r.uniform(-.3, .3); o = np.array([math.cos(a), 0, math.sin(a)]) * r.uniform(.25, .95); h = r.uniform(8.2, 11.0); lean = np.array([math.cos(a + r.uniform(-.8, .8)), 0, math.sin(a + r.uniform(-.8, .8))]) * r.uniform(.5, 1.5)
        at = lambda t: o + UP * h * t * (1 - .06 * t * t) + lean * t ** 3; N = 5; rr = r.uniform(.045, .065)
        for i in range(5):
            t0, t1 = i / 5 * 1.0 - (.04 if i == 0 else 0), (i + 1) / 5; p0, p1 = at(max(t0, 0)) - UP * (.3 if i == 0 else 0), at(t1)
            for j in range(3):
                u0, u1 = 2.094 * j, 2.094 * (j + 1); e = lambda u: np.array([math.cos(u), 0, math.sin(u)]); f = lambda t: rr * (1 - .55 * t)
                g.tri('tree', [p0 + e(u0) * f(t0), p1 + e(u0) * f(t1), p1 + e(u1) * f(t1), p0 + e(u1) * f(t0)], [e(u0), e(u0), e(u1), e(u1)], [(16 + j * .3, -h * t0 / 1.2), (16 + j * .3, -h * t1 / 1.2), (16.3 + j * .3, -h * t1 / 1.2), (16.3 + j * .3, -h * t0 / 1.2)], [(.75 + .3 * t0,) * 3 + (0,)] * 4, [0, 1, 2, 0, 2, 3])
        for i in range(8):
            t = .40 + .60 * i / 7; a2 = i * 2.4 + b; d = np.array([math.cos(a2), 0, math.sin(a2)]); L = (1.75 - .75 * abs(t - .72) * 2) * r.uniform(.8, 1.15); k = .50 + .34 * t
            bough(g, at(t), d, L, L * .34 + .12, .28, .62, 0, k, k + .5, 1.1, r.uniform(-.6, .6))
        bl.append((h * .72, 1.7, 0, a)); bl.append((h * .9, 1.3, 0, a + 1))
    M['bamboo'] = {'bamboo': g.s['tree']}; S.shadow('bamboo', 9.5, bl, .10)
maple(); bamboo()

# ---------- 日式建築的積木 ----------
DK = (.46, .42, .42, 1); RED = (1.75, .52, .34, 1); WOOD = (.86, .78, .72, 1)
def roof(g, X, Z, y, rise, tex='kawara', gable=.42, curl=.32, cy=0, o=(0, 0), thick=.16):
    """入母屋：四面斜屋頂，上半截收成山牆，屋簷往四角翹。X、Z 是含屋簷的一半寬，屋脊沿 x"""
    ox, oz = o; T = 6; zz = lambda t: Z * (1 - t); yy = lambda t: y + rise * (t ** 1.22)      # 坡面往上越來越陡
    def xx(t): return X - (X * gable) * min(t, .5) * 2 if t < .5 else X - X * gable
    up = lambda u, t: curl * abs(u) ** 3 * (1 - t) ** 2
    U = [-1, -.8, -.5, 0, .5, .8, 1]
    for s in (-1, 1):
        for i in range(T):
            t0, t1 = i / T, (i + 1) / T
            for a, b in zip(U[:-1], U[1:]):                       # 長的兩面
                p = [(ox + a * xx(t0), yy(t0) + up(a, t0), oz + s * zz(t0)), (ox + b * xx(t0), yy(t0) + up(b, t0), oz + s * zz(t0)), (ox + b * xx(t1), yy(t1) + up(b, t1), oz + s * zz(t1)), (ox + a * xx(t1), yy(t1) + up(a, t1), oz + s * zz(t1))]
                sl = math.hypot(Z, rise) / 1.7; uv = [(q[0] / 1.7, -k * sl) for q, k in zip(p, (t0, t0, t1, t1))]
                g.quad(tex, p if s > 0 else p[::-1], uv if s > 0 else uv[::-1], n=(0, Z, s * rise * 1.2))
            if t1 <= .5:
                for a, b in zip(U[:-1], U[1:]):                   # 短的兩面，只有下半截
                    p = [(ox + s * xx(t0), yy(t0) + up(a, t0), oz + a * zz(t0)), (ox + s * xx(t0), yy(t0) + up(b, t0), oz + b * zz(t0)), (ox + s * xx(t1), yy(t1) + up(b, t1), oz + b * zz(t1)), (ox + s * xx(t1), yy(t1) + up(a, t1), oz + a * zz(t1))]
                    uv = [(q[2] / 1.7, -k * 2.2) for q, k in zip(p, (t0, t0, t1, t1))]; g.quad(tex, p[::-1] if s > 0 else p, uv[::-1] if s > 0 else uv, n=(s * rise, X * gable + .5, 0))
        xg = X - X * gable - .12; z5, y5 = zz(.5) * .96, yy(.5)      # 山牆
        g.tri('plaster' if tex == 'kawara' else 'plank', [(ox + s * xg, y5, oz - z5), (ox + s * xg, y5, oz + z5), (ox + s * xg, yy(1) - .1, oz)], [(s, 0, 0)] * 3, [(0, 0), (z5 * 1.2, 0), (z5 * .6, -1.5)], [(.8, .78, .78, 1)] * 3, [0, 2, 1] if s > 0 else [0, 1, 2])
        for a, b in zip(U[:-1], U[1:]):                           # 屋簷的厚度與底面
            p = [(ox + a * X, y + up(a, 0) - thick, oz + s * Z), (ox + b * X, y + up(b, 0) - thick, oz + s * Z), (ox + b * X, y + up(b, 0), oz + s * Z), (ox + a * X, y + up(a, 0), oz + s * Z)]; g.quad('plank', p if s > 0 else p[::-1], [(0, .2), (1, .2), (1, 0), (0, 0)], n=(0, 0, s), c=DK)
            p = [(ox + s * X, y + up(a, 0) - thick, oz + a * Z), (ox + s * X, y + up(b, 0) - thick, oz + b * Z), (ox + s * X, y + up(b, 0), oz + b * Z), (ox + s * X, y + up(a, 0), oz + a * Z)]; g.quad('plank', p[::-1] if s > 0 else p, [(0, .2), (1, .2), (1, 0), (0, 0)], n=(s, 0, 0), c=DK)
    g.quad('plank', [(ox - X, y - thick, oz - Z), (ox + X, y - thick, oz - Z), (ox + X, y - thick, oz + Z), (ox - X, y - thick, oz + Z)], [(0, 0), (X, 0), (X, Z), (0, Z)], n=(0, -1, 0), c=(.42, .38, .38, 1))
    L = X - X * gable; g.box(tex, (ox - L - .1, yy(1) - .14, oz - .2), (ox + L + .1, yy(1) + .24, oz + .2), 1.7, c=(.8, .8, .84, 1))      # 屋脊
    for s in (-1, 1): g.box(tex, (ox + s * L - .22, yy(1) - .1, oz - .26), (ox + s * L + .22, yy(1) + .62, oz + .26), 1.7, c=(.7, .7, .76, 1))
def bars(g, x0, x1, y0, y1, z, s, step=.32, c=DK):                 # 直的木格子窗
    g.box('plank', (x0, y0, z - .02), (x1, y1, z + .02), K, c=(.10, .10, .12, 1))
    for x in np.arange(x0 + .05, x1, step): g.box('plank', (x - .05, y0, min(z, z + s * .09)), (x + .05, y1, max(z, z + s * .09)), K, c=c)
    for y in (y0, y1): g.box('plank', (x0 - .08, y - .06, min(z, z + s * .12)), (x1 + .08, y + .06, max(z, z + s * .12)), K, rot=True, c=c)
def swap(g, f):                                                    # 把 f 畫的東西轉九十度
    t = G(); f(t); R = rotm('y', math.pi / 2)
    for k, a in t.s.items():
        v = (np.array(a['v']).reshape(-1, 3) @ R.T).ravel().tolist(); q = (np.array(a['n']).reshape(-1, 3) @ R.T).ravel().tolist(); b = g.s.setdefault(k, dict(v=[], n=[], u=[], c=[], i=[])); m = len(b['v']) // 3
        b['v'] += v; b['n'] += q; b['u'] += a['u']; b['c'] += a['c']; b['i'] += [m + i for i in a['i']]
def posts(g, X, Z, y0, y1, nx, nz, w=.12, c=DK):
    for x in np.linspace(-X, X, nx):
        for s in (-1, 1): g.box('plank', (x - w, y0, s * Z - w), (x + w, y1, s * Z + w), K, c=c)
    for z in np.linspace(-Z, Z, nz)[1:-1]:
        for s in (-1, 1): g.box('plank', (s * X - w, y0, z - w), (s * X + w, y1, z + w), K, c=c)

# ---------- 天守：石垣上的五層樓，三重大屋頂 ----------
def tenshu():
    g = G(); lay = [(9.0, 7.6, 0, 5.0), (7.2, 6.0, 6.6, 3.6), (5.4, 4.4, 11.8, 3.2), (3.7, 3.1, 16.4, 3.2)]
    b0, b1, bh = (10.4, 9.0), (9.3, 7.9), 3.2                      # 石垣，往上收
    for i in range(4):
        t0, t1 = i / 4, (i + 1) / 4; f = lambda t, k: b0[k] - (b0[k] - b1[k]) * t ** .6 + (.9 * (1 - t) ** 3)
        for s in (-1, 1):
            g.quad('brick', [(-s * f(t0, 0), bh * t0, s * f(t0, 1)), (s * f(t0, 0), bh * t0, s * f(t0, 1)), (s * f(t1, 0), bh * t1, s * f(t1, 1)), (-s * f(t1, 0), bh * t1, s * f(t1, 1))], [(0, -bh * t0 / 2.6), (7, -bh * t0 / 2.6), (7, -bh * t1 / 2.6), (0, -bh * t1 / 2.6)], n=(0, .3, s))
            g.quad('brick', [(s * f(t0, 0), bh * t0, s * f(t0, 1)), (s * f(t0, 0), bh * t0, -s * f(t0, 1)), (s * f(t1, 0), bh * t1, -s * f(t1, 1)), (s * f(t1, 0), bh * t1, s * f(t1, 1))], [(0, -bh * t0 / 2.6), (6, -bh * t0 / 2.6), (6, -bh * t1 / 2.6), (0, -bh * t1 / 2.6)], n=(s, .3, 0))
    g.quad('dirt', [(-9.4, bh, 8), (9.4, bh, 8), (9.4, bh, -8), (-9.4, bh, -8)], [(0, 0), (5, 0), (5, 4), (0, 4)], n=(0, 1, 0))
    for i, (X, Z, y, h) in enumerate(lay):
        y += bh; g.box('plaster', (-X, y - .2, -Z), (X, y + h, Z), 3.2, skip='-y'); g.box('plank', (-X - .07, y - .2, -Z - .07), (X + .07, y + h * .30, Z + .07), K, c=(.34, .31, .33, 1))      # 下截是黑漆的木板
        for s in (-1, 1):
            for x in np.linspace(-X * .68, X * .68, 4 - (i > 1)): bars(g, x - .55, x + .55, y + h * .42, y + h * .72, s * (Z + .02), s)
        swap(g, lambda t, X=X, Z=Z, y=y, h=h: [bars(t, x - .5, x + .5, y + h * .42, y + h * .72, s * (X + .02), s) for s in (-1, 1) for x in np.linspace(-Z * .6, Z * .6, 3)])
        if i < 3:                                                  # 腰簷：下一層的牆從屋頂中間長出來
            X2, Z2 = lay[i + 1][0], lay[i + 1][1]; y1 = y + h; y2 = lay[i + 1][2] + bh; ov = 1.5
            for s in (-1, 1):
                U = [-1, -.85, -.5, 0, .5, .85, 1]; T = 3; up = lambda u, t: .42 * abs(u) ** 4 * (1 - t)
                for k in range(T):
                    t0, t1 = k / T, (k + 1) / T; f = lambda t: (X + ov - (X + ov - X2) * t, Z + ov - (Z + ov - Z2) * t, y1 - .35 + (y2 - y1 + .45) * t ** 1.2)
                    (xa, za, ya), (xb, zb, yb) = f(t0), f(t1)
                    for a, b in zip(U[:-1], U[1:]):
                        p = [(a * xa, ya + up(a, t0), s * za), (b * xa, ya + up(b, t0), s * za), (b * xb, yb + up(b, t1), s * zb), (a * xb, yb + up(a, t1), s * zb)]; uv = [(q[0] / 1.7, -j * 1.6) for q, j in zip(p, (t0, t0, t1, t1))]; g.quad('kawara', p if s > 0 else p[::-1], uv if s > 0 else uv[::-1], n=(0, ov * 2, s * (y2 - y1)))
                        p = [(s * xa, ya + up(a, t0), a * za), (s * xa, ya + up(b, t0), b * za), (s * xb, yb + up(b, t1), b * zb), (s * xb, yb + up(a, t1), a * zb)]; uv = [(q[2] / 1.7, -j * 1.6) for q, j in zip(p, (t0, t0, t1, t1))]; g.quad('kawara', p[::-1] if s > 0 else p, uv[::-1] if s > 0 else uv, n=(s * (y2 - y1), ov * 2, 0))
            g.quad('plank', [(-X - ov, y1 - .45, -Z - ov), (X + ov, y1 - .45, -Z - ov), (X + ov, y1 - .45, Z + ov), (-X - ov, y1 - .45, Z + ov)], [(0, 0), (8, 0), (8, 7), (0, 7)], n=(0, -1, 0), c=(.5, .46, .46, 1))
            for s in (-1, 1):                                      # 千鳥破風：屋簷上的三角山牆
                if i == 1: continue
                w, hh, zf = 3.0 - i * .3, 2.3, s * (Z + ov * .55); yb = y1 + .15; back = s * Z2
                for e in (-1, 1):
                    p = [(e * w, yb, zf + s * .3), (0, yb + hh, zf + s * .3), (0, yb + hh, back), (e * w, yb, back)]; g.quad('kawara', p if e * s < 0 else p[::-1], [(0, 0), (0, -2), (1.4, -2), (1.4, 0)], n=(e * hh, w, 0))
                g.tri('plaster', [(-w * .86, yb, zf), (w * .86, yb, zf), (0, yb + hh * .86, zf)], [(0, 0, s)] * 3, [(0, 0), (1.4, 0), (.7, -.8)], [(.9, .88, .86, 1)] * 3, [0, 1, 2] if s > 0 else [0, 2, 1])
    X, Z, y, h = lay[3]; y += bh; g.box('plank', (-X - 1.0, y - .12, -Z - 1.0), (X + 1.0, y + .06, Z + 1.0), K, c=DK)      # 最上層的迴廊與欄杆
    for s in (-1, 1):
        for hh in (.45, .85): g.box('plank', (-X - 1, y + hh - .05, s * (Z + .95) - .05), (X + 1, y + hh + .05, s * (Z + .95) + .05), K, rot=True, c=RED); g.box('plank', (s * (X + .95) - .05, y + hh - .05, -Z - 1), (s * (X + .95) + .05, y + hh + .05, Z + 1), K, rot=True, c=RED)
    roof(g, X + 1.9, Z + 1.8, y + h, 3.4, curl=.5)
    for s in (-1, 1): g.box('glow', (s * 3.35 - .12, y + h + 3.7, -.12), (s * 3.35 + .12, y + h + 4.6, .12), 1, c=(.95, .66, .22, 1))      # 屋脊兩端金色的鴟吻
    M['tenshu'] = g.s
tenshu()
def yagura():                                                      # 城角的櫓
    g = G(); g.box('plaster', (-3.6, -.3, -3.0), (3.6, 3.4, 3.0), 3.2); g.box('plank', (-3.67, -.3, -3.07), (3.67, 1.1, 3.07), K, c=(.34, .31, .33, 1))
    for s in (-1, 1): [bars(g, x - .5, x + .5, 1.7, 2.6, s * 3.02, s) for x in (-1.9, 0, 1.9)]
    roof(g, 5.0, 4.4, 3.4, 2.6); M['yagura'] = g.s
yagura()
def honmaru(X=24.0, Z=20.0, h=12.5, bat=3.6, gate=3.6):              # 本丸：一圈往上收的石垣，頂上是白牆，正面中間留門口。原點在頂面的中央
    g = G(); T = 6; o = lambda t: bat * (1 - t) ** 1.7
    for i in range(T):
        t0, t1 = i / T, (i + 1) / T; y0, y1 = h * t0 - h, h * t1 - h; a, b = o(t0), o(t1); c = (.84 + .22 * t0,) * 3 + (1,); y0 -= 3.0 * (i == 0)
        for s_ in (-1, 1):
            for A, B, n, L in (((X, Z), 0, (0, .35, s_), X), ((Z, X), 1, (s_, .35, 0), Z)):
                pt = lambda u, e, y: (u * (A[0] + e), y, s_ * (A[1] + e)) if B == 0 else (s_ * (A[1] + e), y, -u * (A[0] + e))
                for k in range(6):                                 # 一面切成六塊，貼圖才不會拉歪
                    u0, u1 = k / 3 - 1, (k + 1) / 3 - 1; q = [pt(s_ * u0 if B == 0 else s_ * u0, a, y0), pt(s_ * u1, a, y0), pt(s_ * u1, b, y1), pt(s_ * u0, b, y1)]
                    g.quad('brick', q, [(u0 * L / 2.8, -y0 / 2.8), (u1 * L / 2.8, -y0 / 2.8), (u1 * L / 2.8, -y1 / 2.8), (u0 * L / 2.8, -y1 / 2.8)], n=n, c=c)
    for x0, x1, z0, z1 in ((-X, X, -Z, 8 - Z), (-X, X, Z - 8, Z), (-X, 8 - X, 8 - Z, Z - 8), (X - 8, X, 8 - Z, Z - 8)): g.quad('dirt', [(x0, .02, z1), (x1, .02, z1), (x1, .02, z0), (x0, .02, z0)], [(x0 / 4, z1 / 4), (x1 / 4, z1 / 4), (x1 / 4, z0 / 4), (x0 / 4, z0 / 4)], n=(0, 1, 0))
    for x0, x1, z0, z1 in ((-X + .3, -gate, -Z + .3, -Z + .6), (gate, X - .3, -Z + .3, -Z + .6), (-X + .3, X - .3, Z - .6, Z - .3), (-X + .3, -X + .6, -Z, Z), (X - .6, X - .3, -Z, Z)):
        g.box('plaster', (x0, 0, z0), (x1, 1.7, z1), 3.2); g.box('kawara', (x0 - .22, 1.7, z0 - .22), (x1 + .22, 1.92, z1 + .22), 1.7)
        g.box('plank', (x0 - .04, 0, z0 - .04), (x1 + .04, .55, z1 + .04), K, rot=True, c=(.34, .31, .33, 1))
    M['honmaru'] = g.s
honmaru()
def mon():                                                         # 櫓門：下面過人，上面一層白牆
    g = G()
    for s in (-1, 1): g.box('brick', (s * 4.1 - 1.2, -.6, -2.0), (s * 4.1 + 1.2, 3.3, 2.0), 1.7, skip='-y'); g.box('plank', (s * 2.7 - .24, -.3, -1.5), (s * 2.7 + .24, 3.4, 1.5), K, c=DK); g.box('plank', (s * 2.45 - .06, 0, -1.4), (s * 2.45 + .06, 3.0, .9), K, c=(.62, .52, .46, 1))
    g.box('plank', (-5.4, 3.3, -2.1), (5.4, 3.7, 2.1), K, rot=True, c=DK); g.box('plaster', (-5.2, 3.7, -1.9), (5.2, 6.1, 1.9), 3.2); g.box('plank', (-5.27, 3.7, -1.97), (5.27, 4.6, 1.97), K, c=(.34, .31, .33, 1))
    for s in (-1, 1): [bars(g, x - .6, x + .6, 4.8, 5.6, s * 1.92, s) for x in (-3.4, -1.1, 1.1, 3.4)]
    roof(g, 6.7, 3.5, 6.1, 2.5); M['mon'] = g.s
mon()
def todai():                                                       # 燈塔：石頭塔身，上面點燈的木屋
    g = G(); cyl(g, 'brick', [(-1.5, 3.0), (2.5, 2.45), (6.4, 2.1), (6.5, 0)], 10, 3, 1.8); g.box('plank', (-2.7, 6.4, -2.7), (2.7, 6.62, 2.7), K, rot=True, c=DK)
    g.box('glow', (-1.3, 6.9, -1.3), (1.3, 8.3, 1.3), 1, c=(1, .78, .42, 1)); posts(g, 1.45, 1.45, 6.6, 8.6, 4, 4, .08)
    for y in (6.75, 7.6, 8.4): [g.box('plank', (-1.55, y - .06, s * 1.45 - .06), (1.55, y + .06, s * 1.45 + .06), K, rot=True, c=DK) for s in (-1, 1)]; [g.box('plank', (s * 1.45 - .06, y - .06, -1.55), (s * 1.45 + .06, y + .06, 1.55), K, rot=True, c=DK) for s in (-1, 1)]
    for s in (-1, 1): g.box('plank', (-2.6, 7.3, s * 2.55 - .05), (2.6, 7.4, s * 2.55 + .05), K, rot=True, c=RED); g.box('plank', (s * 2.55 - .05, 7.3, -2.6), (s * 2.55 + .05, 7.4, 2.6), K, rot=True, c=RED); posts(g, 2.55, 2.55, 6.6, 7.4, 4, 4, .05, RED)
    roof(g, 2.9, 2.7, 8.6, 1.9, curl=.4); M['todai'] = g.s
todai()
def hokora():                                                      # 小社
    g = G(); g.box('brick', (-2.0, -.8, -1.9), (2.0, .5, 1.9), 1.7, skip='-y'); g.box('plank', (-1.2, .5, -.9), (1.2, 2.3, 1.2), K, c=WOOD); posts(g, 1.3, 1.1, .5, 2.4, 3, 2, .09, RED)
    g.box('plank', (-.62, .6, -.98), (.62, 2.05, -.9), K, c=(.36, .31, .3, 1)); g.box('glow', (-.34, 1.1, -1.02), (.34, 1.8, -.97), 1, c=(1, .72, .34, 1)); g.box('brick', (-.8, -.4, -2.5), (.8, .25, -1.9), 1.7); roof(g, 2.3, 2.2, 2.3, 1.9, 'thatch', .34, .12, thick=.26); M['hokora'] = g.s
hokora()
# ---------- 鳥居、石燈籠、石階 ----------
g = G()
for s in (-1, 1): cyl(g, 'plank', [(-.4, .30), (.5, .25), (4.6, .21)], 10, 2, 1.3, s * 1.95); cyl(g, 'brick', [(-.4, .42), (.35, .36), (.36, .0)], 10, 2, 1.2, s * 1.95)
for a in range(len(g.s['plank']['c']) // 4): g.s['plank']['c'][a * 4:a * 4 + 3] = RED[:3]
g.box('plank', (-2.75, 3.45, -.13), (2.75, 3.78, .13), K, rot=True, c=RED); g.box('plank', (-.16, 3.78, -.10), (.16, 4.5, .10), K, c=RED)
for a, b in zip((-1, -.6, 0, .6), (-.6, 0, .6, 1)):                # 上面兩根橫木，兩頭微微翹起
    y = lambda u: 4.5 + .26 * u * u
    for (y0, y1, z, c) in ((0, .30, .20, RED), (.30, .50, .30, (.30, .27, .29, 1))):
        X = 3.3; p = [(a * X, y(a) + y0), (b * X, y(b) + y0), (b * X, y(b) + y1), (a * X, y(a) + y1)]
        for s in (-1, 1): q = [(u, v, s * z) for u, v in p]; g.quad('plank', q if s > 0 else q[::-1], [(0, .3), (2, .3), (2, 0), (0, 0)], n=(0, 0, s), c=c)
        g.quad('plank', [(p[3][0], p[3][1], z), (p[2][0], p[2][1], z), (p[2][0], p[2][1], -z), (p[3][0], p[3][1], -z)], [(0, .3), (2, .3), (2, 0), (0, 0)], n=(0, 1, 0), c=c); g.quad('plank', [(p[0][0], p[0][1], -z), (p[1][0], p[1][1], -z), (p[1][0], p[1][1], z), (p[0][0], p[0][1], z)], [(0, .3), (2, .3), (2, 0), (0, 0)], n=(0, -1, 0), c=tuple(np.array(c) * .6))
        for e, u, v0, v1 in ((-1, a, p[0], p[3]), (1, b, p[1], p[2])):
            if abs(u) == 1: q = [(v0[0], v0[1], z), (v0[0], v0[1], -z), (v1[0], v1[1], -z), (v1[0], v1[1], z)]; g.quad('plank', q if e > 0 else q[::-1], [(0, .3), (.4, .3), (.4, 0), (0, 0)], n=(e, 0, 0), c=c)
M['torii'] = g.s
g = G(); cyl(g, 'rock', [(-.2, .36), (.18, .32), (.19, .15), (1.0, .13), (1.02, .30), (1.16, .32)], 8, 1, 1.5); g.box('rock', (-.20, 1.16, -.20), (.20, 1.52, .20), 1.5); g.box('glow', (-.12, 1.22, -.21), (.12, 1.46, .21), 1, c=(1, .74, .36, 1)); g.box('glow', (-.21, 1.22, -.12), (.21, 1.46, .12), 1, c=(1, .74, .36, 1)); cyl(g, 'rock', [(1.52, .44), (1.62, .40), (1.86, .10), (2.02, .07)], 8, 1, 1.5); M['toro'] = g.s
g = G(); g.box('brick', (-1.7, -.7, -.24), (1.7, 0, .9), 1.7, skip='-y', c=(1.06, 1.04, 1.0, 1)); M['step'] = g.s      # 一級石階，往 +z 是上坡
# ---------- 農舍（茅草）、町屋（瓦）、茶屋、倉庫 ----------
def minka(name='minka', lit=True):                                 # lit：有人住，紙門透光；沒人住就關著木板窗
    g = G(); X, Z, h = 4.6, 3.4, 2.5; g.box('brick', (-X - .3, -1.2, -Z - .3), (X + .3, .28, Z + .3), 1.7); g.box('plaster', (-X, .28, -Z), (X, h, Z), 3.2, c=(.86, .80, .70, 1)); posts(g, X, Z, .2, h + .1, 5, 4)
    g.box('plank', (-X - .05, .28, -Z - .05), (X + .05, 1.0, Z + .05), K, c=(.56, .50, .48, 1)); bars(g, -3.9, -1.9, 1.1, 2.0, -Z - .02, -1); bars(g, 1.9, 3.9, 1.1, 2.0, Z + .02, 1)
    g.box('plank', (-.2, .28, -Z - .08), (2.4, 2.15, -Z + .05), K, c=(.7, .62, .54, 1)); [g.box('glow' if lit else 'plank', (x, .9, -Z - .10), (x + .98, 2.0, -Z - .02), 1, c=(1, .82, .52, 1) if lit else (.52, .47, .44, 1)) for x in (.02, 1.2)]
    for x in np.arange(.02, 2.3, .33): g.box('plank', (x - .025, .85, -Z - .13), (x + .025, 2.05, -Z - .09), K, c=DK)
    for y in (1.27, 1.63): g.box('plank', (0, y - .02, -Z - .13), (2.2, y + .02, -Z - .09), K, c=DK)
    g.box('plank', (-X, .20, -Z - 1.1), (X, .32, -Z), K, rot=True, c=(.9, .8, .7, 1))      # 緣側
    for x in (-X + .2, -1.4, 1.4, X - .2): g.box('plank', (x - .09, -.8, -Z - 1.05), (x + .09, h, -Z - .87), K, c=DK)
    roof(g, X + 1.5, Z + 1.7, h - .15, 4.2, 'thatch', .38, .05, thick=.42); M[name] = g.s
minka(); minka('minka0', False)
def machiya(name, X, Z, h, up):
    g = G(); g.box('brick', (-X - .2, -1.4, -Z - .2), (X + .2, .22, Z + .2), 1.7); g.box('plaster', (-X, .22, -Z), (X, h, Z), 3.2); posts(g, X, Z, .1, h, 5, 4); g.box('plank', (-X - .05, .2, -Z - .05), (X + .05, 1.15, Z + .05), K, c=(.44, .38, .37, 1))
    for s in (-1, 1): bars(g, -X * .8, -X * .25, 1.25, 2.15, s * (Z + .02), s)
    g.box('plank', (.2, .2, -Z - .1), (X * .72, 2.3, -Z + .02), K, c=(.34, .28, .27, 1)); g.box('glow', (.36, 1.0, -Z - .12), (X * .72 - .16, 2.15, -Z - .04), 1, c=(1, .78, .46, 1))
    for x in np.arange(.36, X * .72 - .1, .28): g.box('plank', (x - .03, .9, -Z - .15), (x + .03, 2.2, -Z - .11), K, c=DK)
    if up:
        X2, Z2 = X - .7, Z - .7; roof(g, X + .9, Z + 1.0, h, 1.7, gable=.25); g.box('plaster', (-X2, h + .4, -Z2), (X2, h + 3.2, Z2), 3.2)
        posts(g, X2, Z2, h + .4, h + 3.2, 4, 3); [bars(g, x - .8, x + .8, h + 1.7, h + 2.6, s * (Z2 + .02), s) for s in (-1, 1) for x in (-X2 * .5, X2 * .5)]; roof(g, X2 + 1.1, Z2 + 1.1, h + 3.2, 2.0)
    else: roof(g, X + 1.0, Z + 1.1, h, 2.3)
    M[name] = g.s
machiya('machiya', 4.2, 3.6, 2.8, False); machiya('inn', 5.6, 4.6, 3.0, True)
# ---------- 碼頭一節、木船 ----------
g = G(); 
for z in np.arange(-3, 3, .42): g.box('plank', (-1.5, -.10, z), (1.5, .04, z + .37), 1.2, rot=True, c=(.92 + .12 * math.sin(z * 7), .84 + .1 * math.sin(z * 7), .78, 1))
for s in (-1, 1): g.box('plank', (s * 1.35 - .1, -.30, -3), (s * 1.35 + .1, -.10, 3), K, rot=True, c=DK); [cyl(g, 'bark', [(-5, .17), (.55, .15), (.56, 0)], 7, 2, 1.3, s * 1.45, z) for z in (-2.2, 1.4)]
M['pier'] = g.s
g = G(); N = 9; L = 9.0                                            # 船身：肋線放樣，船頭翹起
def rib(t):
    w = 1.55 * math.sin(math.pi * min(1, (t + .10) * .93)) ** .55 * (1 - .25 * t); k = -.35 + 1.15 * max(0, t - .72) ** 1.3 * 3; top = .95 + 1.5 * max(0, t - .55) ** 1.6 + .35 * max(0, .18 - t) * 4; z = L * (t - .5)
    return [(-w, top, z), (-w * .82, k + .55, z), (-w * .3, k, z), (w * .3, k, z), (w * .82, k + .55, z), (w, top, z)]
def hull(g, gone=()):                                              # gone：破掉的船板（第幾節, 第幾片）
    for i in range(N):
        a, b = rib(i / N), rib((i + 1) / N)
        for j in range(5):
            if (i, j) in gone: continue
            p = [a[j], a[j + 1], b[j + 1], b[j]]; m = np.mean(np.array(p), 0); nn = np.cross(np.array(p[1]) - np.array(p[0]), np.array(p[3]) - np.array(p[0])); nn = nn if nn @ (m - np.array([0, .8, m[2]])) > 0 else -nn; uv = [(q[2] / 1.6, j * .4 + e) for q, e in zip(p, (0, .4, .4, 0))]
            g.quad('plank', p, uv, n=nn, c=(.78, .66, .58, 1)); g.quad('plank', [tuple(np.array(q) * [.93, 1, 1] + [0, .04, 0]) for q in p[::-1]], uv[::-1], n=-nn, c=(.55, .48, .45, 1))
hull(g)
g.quad('plank', [(-1.2, .32, 3), (1.2, .32, 3), (1.2, .32, -4), (-1.2, .32, -4)], [(0, 0), (2, 0), (2, 5), (0, 5)], n=(0, 1, 0), c=(.8, .72, .66, 1)); cyl(g, 'bark', [(0, .13), (7.4, .08)], 8, 1, 1.3)
g.box('plank', (-2.3, 6.7, -.1), (2.3, 6.86, .06), K, rot=True, c=DK)
for i in range(5): y0, y1 = 2.1 + i * .92, 2.1 + (i + 1) * .92; b0, b1 = [-.55 * math.sin(math.pi * k / 5) for k in (i, i + 1)]; q = [(-2.1, y0, b0), (2.1, y0, b0), (2.1, y1, b1), (-2.1, y1, b1)]; g.quad('plaster', q, [(0, 0), (1.4, 0), (1.4, -.3), (0, -.3)], n=(0, 0, 1), c=(1.0, .92, .78, 1)); g.quad('plaster', q[::-1], [(0, 0), (1.4, 0), (1.4, -.3), (0, -.3)], n=(0, 0, -1), c=(.8, .74, .64, 1))
M['boat'] = g.s
# ---------- 店面：町屋加上暖簾與招牌 ----------
IND = (.26, .36, .66, 1); CLR = (1.25, .30, .24, 1); PAPER = (1.08, 1.02, .92, 1); STR = (1.05, .92, .66, 1)
def cloth(g, x0, x1, y0, y1, z, c, n=1, sway=.05, mark=None):      # 掛著的布，兩面都看得到。n 是分成幾片
    w = (x1 - x0) / n
    for i in range(n):
        a, b = x0 + i * w + .015, x0 + (i + 1) * w - .015; d = sway * math.sin(i * 2.1 + 1)
        q = [(a, y0, z + d), (b, y0, z + d * .6), (b, y1, z), (a, y1, z)]; uv = [(0, y1 - y0), (b - a, y1 - y0), (b - a, 0), (0, 0)]
        g.quad('plaster', q, uv, n=(0, .2, 1), c=c); g.quad('plaster', [(x, y, zz - .012) for x, y, zz in q[::-1]], uv[::-1], n=(0, .2, -1), c=c)
    if mark:                                                       # 布上的圓紋
        r_ = min(.30, (y1 - y0) * .24); m = ((x0 + x1) / 2, (y0 + y1) / 2 + .06); k = [(m[0] + r_ * math.cos(t), m[1] + r_ * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 9)]
        for u, v in zip(k[:-1], k[1:]):
            for s, zz in ((1, z + abs(sway) + .02), (-1, z - abs(sway) - .03)): t = [(m[0], m[1], zz), (*u, zz), (*v, zz)]; g.tri('plaster', t, [(0, 0, s)] * 3, [(0, 0), (.1, 0), (.1, .1)], [mark] * 3, [0, 1, 2] if s > 0 else [0, 2, 1])
def shop():
    machiya('shop', 4.2, 3.6, 2.8, False); g = G(); g.s = M['shop']; Z = 3.6
    cloth(g, .24, 3.0, 1.62, 2.32, -Z - .24, IND, 4, .04); g.box('plank', (.1, 2.30, -Z - .28), (3.1, 2.36, -Z - .20), K, rot=True, c=WOOD)
    g.box('plank', (-3.3, 2.95, -Z - 1.2), (-.6, 3.65, -Z - 1.08), K, rot=True, c=(.42, .32, .28, 1)); g.box('plaster', (-3.1, 3.08, -Z - 1.23), (-.8, 3.52, -Z - 1.19), 1, c=(1.35, 1.05, .52, 1))      # 屋簷上的橫招牌
    for x in (-2.9, -1.0): g.box('plank', (x - .05, 2.7, -Z - 1.16), (x + .05, 3.0, -Z - .9), K, c=DK)
    g.box('plank', (-3.6, .1, -Z - .75), (-.4, .52, -Z - .1), K, rot=True, c=WOOD); [g.box('plank', (x, .52, -Z - .68), (x + .62, .72, -Z - .18), K, c=c) for x, c in ((-3.4, (.9, .5, .3, 1)), (-2.65, (.5, .8, .4, 1)), (-1.9, (1.2, .9, .4, 1)), (-1.15, (.8, .75, .7, 1)))]
shop()
# ---------- 攤子、幡旗、燈籠、紅傘 ----------
def yatai(name, awn, goods):                                       # 兩輪的攤子，櫃台朝 -z
    g = G(); X, Z = 1.35, .62
    for sx in (-1, 1):
        for sz in (-1, 1): g.box('plank', (sx * X - .05, 0, sz * Z - .05), (sx * X + .05, 2.25, sz * Z + .05), K, c=DK)
    g.box('plank', (-X, .55, -Z), (X, .92, Z), K, rot=True, c=WOOD); g.box('plank', (-X - .12, .92, -Z - .14), (X + .12, 1.0, Z + .1), K, rot=True, c=(.95, .86, .76, 1))
    for x, c in zip(np.linspace(-X + .12, X - .62, 4), goods): g.box('plank', (x, 1.0, -Z + .02), (x + .5, 1.12, -Z + .62), K, c=(.62, .52, .44, 1)); [S_ball(g, x + .12 + .26 * (k % 2), 1.17, -Z + .18 + .28 * (k // 2), .13, c) for k in range(4)]
    for s in (-1, 1):                                              # 兩面斜的布棚
        q = [(-X - .3, 2.18, s * (Z + .42)), (X + .3, 2.18, s * (Z + .42)), (X + .3, 2.72, 0), (-X - .3, 2.72, 0)]; N_ = 6
        for i in range(N_):
            u0, u1 = i / N_, (i + 1) / N_; L_ = lambda a, b, u: tuple(a[j] + (b[j] - a[j]) * u for j in range(3)); p = [L_(q[0], q[1], u0), L_(q[0], q[1], u1), L_(q[3], q[2], u1), L_(q[3], q[2], u0)]; c = awn if i % 2 else PAPER
            uv = [(u0 * 2, 1), (u1 * 2, 1), (u1 * 2, 0), (u0 * 2, 0)]; g.quad('plaster', p if s > 0 else p[::-1], uv, n=(0, 1, s * .5), c=c); g.quad('plaster', p[::-1] if s > 0 else p, uv, n=(0, -.6, s * .3), c=tuple(k * .7 for k in c[:3]) + (1,))
    cloth(g, -X, X, 1.78, 2.14, -Z - .40, awn, 5, .03); [cyl(g, 'plank', [(0, .30), (.02, .30)], 10, 2, 1) for _ in ()]
    for s in (-1, 1): lantern(g, s * (X + .12), 1.72, -Z - .42, .15)
    M[name] = g.s
def S_ball(g, x, y, z, r, c):
    for a in range(5):
        t0, t1 = a * 2 * math.pi / 5, (a + 1) * 2 * math.pi / 5; p = [(x + r * math.cos(t0), y - r * .4, z + r * math.sin(t0)), (x + r * math.cos(t1), y - r * .4, z + r * math.sin(t1)), (x, y + r * .8, z)]
        nn = (math.cos((t0 + t1) / 2), .8, math.sin((t0 + t1) / 2)); g.tri('plaster', p, [nn] * 3, [(0, 0), (.1, 0), (.05, .1)], [c] * 3, [0, 2, 1])
def lantern(g, x, y, z, r, c=(1, .60, .30, 1)):                    # 紙燈籠：上下黑框，中間發亮
    n_ = len(g.s['glow']['c']) if 'glow' in g.s else 0; cyl(g, 'glow', [(y - r * 1.25, r * .62), (y - r * .7, r), (y + r * .7, r), (y + r * 1.25, r * .62)], 8, 1, 1, x, z)
    g.s['glow']['c'][n_:] = list(c) * ((len(g.s['glow']['c']) - n_) // 4); g.box('plank', (x - r * .62, y + r * 1.2, z - r * .62), (x + r * .62, y + r * 1.42, z + r * .62), K, c=(.2, .18, .2, 1)); g.box('plank', (x - r * .62, y - r * 1.42, z - r * .62), (x + r * .62, y - r * 1.2, z + r * .62), K, c=(.2, .18, .2, 1))
yatai('yatai', IND, [(1.3, .45, .25, 1), (.55, .95, .35, 1), (1.25, .95, .45, 1), (.95, .35, .45, 1)]); yatai('yatai2', CLR, [(.72, .82, .95, 1), (1.1, .52, .42, 1), (.60, .70, .80, 1), (.95, .90, .82, 1)])
def nobori(name, c, m):                                            # 直幅的幡旗
    g = G(); cyl(g, 'bark', [(-.3, .045), (3.7, .03), (3.71, 0)], 6, 1, 1.3); g.box('plank', (-.05, 3.56, -.025), (.82, 3.61, .025), K, rot=True, c=DK); cloth(g, .06, .78, .95, 3.55, 0, c, 1, .03, m); M[name] = g.s
nobori('nobori', IND, PAPER); nobori('nobori2', CLR, PAPER)
g = G(); cyl(g, 'plank', [(-.3, .06), (2.7, .05), (2.71, 0)], 6, 1, 1.3); g.box('plank', (-.04, 2.5, -.04), (.72, 2.58, .04), K, rot=True, c=DK); g.box('plank', (.60, 2.36, -.01), (.62, 2.5, .01), K, c=DK); lantern(g, .61, 2.08, 0, .21); M['chochin'] = g.s
g = G(); cyl(g, 'plank', [(-.3, .05), (2.62, .04)], 6, 1, 1.3); N = 12                                      # 野點的紅傘
for i in range(N):
    a, b = [2 * math.pi * k / N for k in (i, i + 1)]; f = lambda t, r, y: (r * math.cos(t), y, r * math.sin(t)); c = CLR if i % 2 else (1.1, .25, .21, 1)
    for (r0, y0), (r1, y1) in (((0, 2.74), (.85, 2.50)), ((.85, 2.50), (1.55, 2.12))):
        p = [f(a, r1, y1), f(b, r1, y1), f(b, r0, y0), f(a, r0, y0)]; m = (math.cos((a + b) / 2) * .4, 1, math.sin((a + b) / 2) * .4); uv = [(0, .4), (.4, .4), (.4, 0), (0, 0)]; g.quad('plaster', p[::-1], uv, n=m, c=c); g.quad('plaster', p, uv, n=(0, -1, 0), c=(.72, .24, .20, 1))
    g.box('plaster', (1.50 * math.cos(a) - .02, 1.98, 1.50 * math.sin(a) - .02), (1.50 * math.cos(a) + .02, 2.12, 1.50 * math.sin(a) + .02), 1, c=PAPER)
M['parasol'] = g.s
# ---------- 田裡和漁港的東西 ----------
g = G()                                                            # 稻架：收割的稻束倒掛著曬
for s in (-1, 1):
    for t in (-1, 1): g.box('bark', (-.05, 0, -.05), (.05, 2.05, .05), 1.3, R=rotm('x', t * .22), o=(s * 2.1, -.05, -t * .42))
for y in (1.15, 1.85): g.box('bark', (-2.5, y - .05, -.05), (2.5, y + .05, .05), 1.3, rot=True)
for y in (1.15, 1.85):
    for i, x in enumerate(np.arange(-2.3, 2.3, .29)):
        for s in (-1, 1): d = .05 * math.sin(i * 2.3 + y); g.quad('thatch', [(x, y - .62 + d, s * .26), (x + .29, y - .62 - d, s * .26), (x + .24, y + .08, s * .07), (x + .05, y + .08, s * .07)][::s], [(0, .7), (.29, .7), (.24, 0), (.05, 0)][::s], n=(0, .3, s), c=(1.32, 1.12, .62, 1) if i % 3 else (1.16, .98, .54, 1))
M['hasa'] = g.s
g = G(); cyl(g, 'bark', [(-.3, .05), (1.95, .04)], 6, 1, 1.3); g.box('bark', (-.85, 1.42, -.035), (.85, 1.50, .035), 1.3, rot=True)      # 稻草人
g.box('plaster', (-.34, .75, -.13), (.34, 1.52, .13), 1, c=(.42, .46, .66, 1)); [g.box('plaster', (min(s * .3, s * .74), 1.18, -.09), (max(s * .3, s * .74), 1.52, .09), 1, c=(.38, .42, .62, 1)) for s in (-1, 1)]
g.box('thatch', (-.38, .52, -.16), (.38, .78, .16), 1, c=STR); [g.box('thatch', (s * .80 - .09, 1.3, -.08), (s * .80 + .09, 1.6, .08), 1, c=STR) for s in (-1, 1)]; g.box('plaster', (-.15, 1.55, -.15), (.15, 1.86, .15), 1, c=PAPER)
cyl(g, 'thatch', [(1.80, .48), (2.12, .06), (2.13, 0)], 9, 2, 1); M['scarecrow'] = g.s
def takegaki(name, L_):                                            # 竹籬
    g = G(); BM = (1.02, 1.10, .62, 1)
    for i, x in enumerate(np.arange(-L_ / 2 + .06, L_ / 2, .17)): y = 1.02 + .07 * math.sin(i * 2.7); g.box('plank', (x - .045, -.25, -.03), (x + .045, y, .03), K, c=tuple(k * (.9 + .12 * math.sin(i * 1.9)) for k in BM[:3]) + (1,))
    for y in (.30, .78): g.box('plank', (-L_ / 2, y - .035, -.07), (L_ / 2, y + .035, .07), K, rot=True, c=(.92, .92, .56, 1))
    for x in (-L_ / 2 + .05, L_ / 2 - .05): g.box('bark', (x - .07, -.4, -.07), (x + .07, 1.14, .07), 1.3)
    M[name] = g.s
takegaki('takegaki', 2.4)
g = G()                                                            # 曬魚架
for s in (-1, 1): [g.box('bark', (s * 1.6 - .05, -.2, t * .45 - .05), (s * 1.6 + .05, 1.9, t * .45 + .05), 1.3) for t in (-1, 1)]; [g.box('bark', (s * 1.6 - .04, y - .04, -.55), (s * 1.6 + .04, y + .04, .55), 1.3) for y in (1.1, 1.8)]
for y in (1.1, 1.8):
    for t in (-1, 0, 1):
        g.box('bark', (-1.75, y + .02, t * .42 - .025), (1.75, y + .07, t * .42 + .025), 1.3, rot=True)
        for i, x in enumerate(np.arange(-1.45, 1.5, .24)):
            c = (.74, .80, .92, 1) if (i + t) % 3 else (.98, .72, .60, 1); z = t * .42; q = [(x - .02, y - .42, z), (x + .07, y - .42, z), (x + .10, y - .22, z), (x + .025, y, z), (x - .05, y - .22, z)]
            for s in (-1, 1): g.tri('plaster', [(a, b, d + s * .01) for a, b, d in q], [(0, 0, s)] * 5, [(0, 0), (.1, 0), (.1, .2), (.05, .3), (0, .2)], [c] * 5, [0, 1, 2, 0, 2, 4, 2, 3, 4] if s > 0 else [0, 2, 1, 0, 4, 2, 2, 4, 3])
M['fishrack'] = g.s
g = G()                                                            # 晾著的漁網和浮球
for x in (-1.9, 0, 1.9): g.box('bark', (x - .06, -.3, -.06), (x + .06, 1.95, .06), 1.3)
g.box('bark', (-2.1, 1.82, -.04), (2.1, 1.90, .04), 1.3, rot=True); sag = lambda x: .18 * math.cos(x * math.pi / 1.9)
for i, x in enumerate(np.arange(-1.85, 1.86, .185)): g.box('bark', (x - .008, .35 + .5 * sag(x), .05 + .10 * math.sin(i)), (x + .008, 1.84, .066 + .10 * math.sin(i)), 1.3, c=(1.3, 1.15, .85, 1))
for y in np.arange(.5, 1.8, .185): g.box('bark', (-1.85, y - .008, .05), (1.85, y + .008, .066), 1.3, c=(1.3, 1.15, .85, 1))
for i, x in enumerate(np.arange(-1.7, 1.8, .42)): S_ball(g, x, .38 + .5 * sag(x), .08, .10, (1.2, .55, .30, 1) if i % 2 else (.55, .85, .80, 1))
M['net'] = g.s
g = G()                                                            # 疊起來的酒樽，草蓆包著
for x, y in ((-.62, 0), (0, 0), (.62, 0), (-.31, .62), (.31, .62)):
    cyl(g, 'plaster', [(y, .27), (y + .1, .30), (y + .5, .30), (y + .6, .27), (y + .601, 0)], 9, 1, 1, x, 0); [cyl(g, 'thatch', [(y + h_, .312), (y + h_ + .05, .312)], 9, 1, 1, x, 0) for h_ in (.08, .47)]; g.box('plaster', (x - .11, y + .2, -.325), (x + .11, y + .42, -.29), 1, c=CLR)
M['taru'] = g.s
g = G(); cyl(g, 'plank', [(0, .40), (.52, .46), (.53, .40), (.40, .38)], 10, 3, 1.2); [cyl(g, 'bark', [(y, .425 + y * .1), (y + .05, .43 + y * .1)], 10, 1, 1) for y in (.1, .38)]      # 木盆裡的魚
for i in range(7): a = i * 2.4; r_ = .06 + .035 * i; S_ball(g, r_ * math.cos(a), .44, r_ * math.sin(a), .10, (.70, .78, .92, 1) if i % 3 else (1.1, .58, .48, 1))
M['tub'] = g.s
# ---------- 路邊的地藏、參道的手水舍 ----------
g = G(); g.box('rock', (-.34, -.2, -.30), (.34, .22, .30), 1.2); cyl(g, 'rock', [(.22, .22), (.5, .24), (.82, .17), (.86, .10)], 8, 1, 1.2); cyl(g, 'rock', [(.84, .10), (.92, .19), (1.08, .20), (1.20, .11), (1.22, 0)], 8, 1, 1.2)
cyl(g, 'plaster', [(.62, .27), (.86, .15)], 8, 1, 1); n_ = len(g.s['plaster']['c']) // 4; g.s['plaster']['c'] = list(CLR) * n_; M['jizo'] = g.s
g = G(); posts(g, 1.5, 1.2, -.2, 2.4, 2, 2, .09); roof(g, 2.3, 1.9, 2.35, 1.3); g.box('brick', (-1.9, -.6, -1.6), (1.9, .06, 1.6), 1.7); g.box('rock', (-1.0, .06, -.48), (1.0, .82, .48), 1.3); g.quad('plaster', [(-.88, .835, .36), (.88, .835, .36), (.88, .835, -.36), (-.88, .835, -.36)], [(0, 0), (1.6, 0), (1.6, .6), (0, .6)], n=(0, 1, 0), c=(.34, .58, .74, 1))
g.box('plank', (-.95, .92, -.03), (.95, .97, .03), K, rot=True, c=STR); [g.box('plank', (x - .02, .88, -.30), (x + .02, .92, .34), K, c=STR) for x in (-.5, 0, .5)]; M['chozuya'] = g.s
# ---------- 支線地點的東西 ----------
def turn(a, R, o=(0, 0, 0)):                                       # 把一整件轉個角度、挪個位置
    for q in a.values(): q['v'] = (np.array(q['v']).reshape(-1, 3) @ R.T + o).round(3).ravel().tolist(); q['n'] = (np.array(q['n']).reshape(-1, 3) @ R.T).round(3).ravel().tolist()
    return a
def join(g, a):
    for k, q in a.items(): b = g.s.setdefault(k, dict(v=[], n=[], u=[], c=[], i=[])); m = len(b['v']) // 3; [b[e].extend(q[e]) for e in 'vnuc']; b['i'] += [m + e for e in q['i']]
def rocks(g, l):                                                   # 堆石頭：[x, y, z, 大小, 三軸比例, 種子]
    for x, y, z, r_, sc, sd in l: S.boulder('_', r_, sc, sd, 1, .6); join(g, turn(M.pop('_'), rotm('y', sd * 1.7), (x, y, z)))
g = G(); N_ = 11                                                   # 海蝕洞口的石拱
rocks(g, [(5.4 * math.cos(t), 5.6 * math.sin(t) - .6, .5 * math.sin(t * 3), 2.05 + .5 * abs(math.cos(t)), (1.0, 1.05, 1.25), 20 + i) for i, t in enumerate(np.linspace(0, math.pi, N_))] + [(7.6, -.4, 1.4, 2.2, (1.2, .9, 1.1), 41), (-7.8, -.4, -1.0, 2.4, (1.1, 1.0, 1.2), 42), (6.6, 2.2, 2.0, 1.8, (1, 1, 1), 43)]); M['arch'] = g.s
g = G(); rocks(g, [(-4.2, -.5, .8, 2.2, (1.0, 1.25, 1.5), 51), (4.3, -.5, .6, 2.3, (1.0, 1.2, 1.4), 52), (-2.2, -.4, 3.2, 2.3, (1.2, 1.3, 1.0), 53), (2.2, -.4, 3.4, 2.4, (1.2, 1.3, 1.0), 54), (0, 3.0, 1.0, 4.0, (1.35, .34, 1.05), 55), (.6, 4.0, 2.2, 2.4, (1.3, .5, 1.0), 56)]); M['den'] = g.s      # 岩棚：三面石頭撐著一塊大石板
g = G(); rocks(g, [(-3.4, -.6, 1.4, 2.4, (1.1, 1.3, 1.2), 61), (3.4, -.6, 1.4, 2.4, (1.1, 1.3, 1.2), 62), (0, 2.5, 2.2, 3.0, (1.5, .8, 1.0), 63), (-5.4, -.6, 2.6, 2.0, (1.2, .9, 1.2), 64), (5.4, -.6, 2.8, 2.0, (1.2, .9, 1.2), 65), (0, -.4, 4.2, 3.2, (1.4, 1.3, .9), 66)])      # 封起來的礦坑口
g.box('plank', (-1.45, 0, .1), (1.45, 2.7, .2), 1, c=(.04, .04, .05, 1)); [g.box('bark', (x - .16, -.4, -.25), (x + .16, 2.8, .1), 1.3) for x in (-1.5, 1.5)]; g.box('bark', (-1.95, 2.7, -.3), (1.95, 3.05, .15), 1.3, rot=True)
for y, a_ in ((.55, .06), (1.15, -.10), (1.75, .04), (2.25, .28)): g.box('plank', (-1.7, -.13, -.05), (1.7, .13, .05), K, rot=True, c=(.80, .72, .66, 1), R=rotm('z', a_), o=(0, y, -.30))
M['adit'] = g.s
g = G(); BONE = (.90, .84, .70, 1)                                # 吃剩的骨頭
for i in range(5):
    for s_ in (-1, 1): g.box('plaster', (-.03, 0, -.03), (.03, .55, .03), 1, c=BONE, R=rotm('x', s_ * .55) @ rotm('z', .1 * i), o=(-.5 + i * .24, 0, s_ * .32))
g.box('plaster', (-.75, .02, -.04), (.7, .10, .04), 1, c=BONE); g.box('plaster', (.78, 0, -.14), (1.18, .24, .14), 1, c=BONE); g.box('plaster', (1.12, .02, -.09), (1.42, .14, .09), 1, c=BONE); [g.box('plaster', (.98, .12, s_ * .145 - .01), (1.08, .20, s_ * .145 + .01), 1, c=(.1, .08, .08, 1)) for s_ in (-1, 1)]
g.box('plaster', (-1.0, .02, .9), (-.35, .09, .98), 1, c=BONE, R=rotm('y', .6)); g.box('plaster', (.2, .02, -1.2), (.9, .09, -1.12), 1, c=BONE, R=rotm('y', -.5)); M['bones'] = g.s
g = G()                                                            # 撐開來曬的獸皮
for s_ in (-1, 1): g.box('bark', (s_ * .95 - .05, -.3, -.05), (s_ * .95 + .05, 2.0, .05), 1.3)
for y in (.25, 1.85): g.box('bark', (-1.1, y - .04, -.04), (1.1, y + .04, .04), 1.3, rot=True)
hd = [(-.72, .45), (-.5, .62), (-.60, 1.05), (-.78, 1.60), (-.3, 1.5), (0, 1.72), (.3, 1.5), (.78, 1.62), (.60, 1.05), (.5, .62), (.72, .45), (0, .55)]
for s_ in (-1, 1):
    for a, b in zip(hd, hd[1:] + hd[:1]): t = [(0, 1.05, s_ * .012), (*a, s_ * .012), (*b, s_ * .012)]; g.tri('thatch', t, [(0, 0, s_)] * 3, [(0, 0), (.3, 0), (.3, .3)], [(.72, .50, .34, 1) if s_ > 0 else (1.15, .92, .72, 1)] * 3, [0, 2, 1] if s_ > 0 else [0, 1, 2])
M['hide'] = g.s
g = G(); cyl(g, 'plaster', [(-.05, 1.05), (.35, .72), (.72, .32), (.95, .06), (.951, 0)], 9, 2, 1); n_ = len(g.s['plaster']['c']) // 4; g.s['plaster']['c'] = [.90, .90, .97, 1] * n_; M['saltpile'] = g.s      # 鹽堆
g = G(); posts(g, 2.3, 1.9, -.3, 2.3, 2, 2, .10); roof(g, 3.1, 2.7, 2.25, 2.4, 'thatch', .4, .04, thick=.34); g.box('brick', (-1.5, -.2, -1.0), (1.5, .75, 1.0), 1.7); g.box('glow', (-.5, .1, -1.03), (.5, .5, -.99), 1, c=(1, .42, .14, 1)); g.box('rock', (-1.35, .75, -.85), (1.35, .92, .85), 1, c=(.5, .5, .55, 1)); g.quad('plaster', [(-1.25, .93, .75), (1.25, .93, .75), (1.25, .93, -.75), (-1.25, .93, -.75)], [(0, 0), (2, 0), (2, 1), (0, 1)], n=(0, 1, 0), c=(1.0, 1.08, 1.15, 1)); M['kiln'] = g.s      # 煮鹽的灶屋
g = G()                                                            # 蜂箱：挖空的樹幹，蓋木板壓石頭
for x, h_ in ((-.62, .78), (.12, .88), (.80, .72)): cyl(g, 'bark', [(.12, .27), (h_, .25)], 8, 2, 1.2, x, 0); g.box('plank', (x - .34, h_, -.34), (x + .34, h_ + .07, .34), K, c=WOOD); g.box('rock', (x - .13, h_ + .07, -.11), (x + .13, h_ + .24, .11), 1); g.box('plank', (x - .10, .2, -.30), (x + .10, .25, -.24), K, c=(.1, .08, .07, 1)); S_ball(g, x + .05, .36, -.28, .05, (1.4, 1.0, .3, 1))
g.box('plank', (-1.1, 0, -.36), (1.2, .12, .36), K, rot=True, c=DK); M['beelog'] = g.s
g = G(); g.box('bark', (-.09, -.3, -.09), (.09, 1.75, .09), 1.3); cyl(g, 'thatch', [(.55, .15), (.6, .22), (1.45, .22), (1.5, .15), (1.51, 0)], 8, 2, 1); [cyl(g, 'bark', [(y, .235), (y + .05, .235)], 8, 1, 1) for y in (.72, 1.02, 1.32)]; g.box('bark', (-.55, 1.18, -.05), (.55, 1.27, .05), 1.3, rot=True); M['makiwara'] = g.s      # 練習用的草靶
g = G()                                                            # 木刀架：並排插著兩把
for s_ in (-1, 1): g.box('plank', (s_ * .55 - .05, 0, -.05), (s_ * .55 + .05, 1.0, .05), K, c=DK); g.box('plank', (s_ * .55 - .07, 0, -.24), (s_ * .55 + .07, .08, .24), K, c=DK)
for y in (.52, .86): g.box('plank', (-.6, y - .04, -.03), (.6, y + .04, .03), K, rot=True, c=DK); g.box('plank', (-.72, y + .02, -.10), (.62, y + .08, -.05), K, rot=True, c=(1.25, .98, .70, 1)); g.box('bark', (.34, y + .012, -.108), (.62, y + .088, -.042), 1, c=(.7, .3, .3, 1))
M['katana'] = g.s
g = G(); hull(g, {(1, 0), (2, 0), (2, 1), (3, 1), (5, 0), (6, 0), (4, 4), (7, 4), (5, 3)}); a = np.array                                  # 擱淺的貨船：歪著、船板破了、桅桿斷了
for i in range(1, N): p = [np.array(q) * [.97, 1, 1] for q in rib(i / N)]; [g.quad('bark', [p[j] + a([0, 0, -.06]), p[j + 1] + a([0, 0, -.06]), p[j + 1] + a([0, 0, .06]), p[j] + a([0, 0, .06])], [(0, 0), (.5, 0), (.5, .1), (0, .1)], c=(.7, .62, .6, 1)) for j in range(5)]
cyl(g, 'bark', [(0, .15), (2.6, .13), (2.7, 0)], 8, 1, 1.3); M['wreck'] = turn(g.s, rotm('z', .42) @ rotm('x', -.10), (0, -.15, 0)); g = G(); g.s = M['wreck']; [g.box('bark', (-.12, 0, -3.6), (.12, .24, 3.4), 1.3, c=(.8, .72, .68, 1), R=rotm('y', .9) @ rotm('x', .03), o=(3.4, .05, -2.0))]; turn(g.s, np.eye(3) * 1.75); [q.update(n=(np.array(q['n']) / 1.75).round(3).tolist()) for q in g.s.values()]
g = G(); rocks(g, [(0, 0, 0, .52, (1.2, .55, 1.1), 71), (.05, .42, 0, .38, (1.1, .6, 1.1), 72), (-.02, .74, .03, .27, (1.1, .65, 1.0), 73), (0, .98, 0, .17, (1, .7, 1), 74)]); M['cairn'] = g.s      # 疊石
g = G(); r = np.random.default_rng(8)                              # 長滿青苔的溪石和可以採的水苔
for i in range(5): rocks(g, [(r.uniform(-1.3, 1.3), -.05, r.uniform(-1.1, 1.1), r.uniform(.3, .62), (1.2, .6, 1.1), 80 + i)])
g.s['rockmoss']['c'] = [e * k for q in np.array(g.s['rockmoss']['c']).reshape(-1, 4).tolist() for e, k in zip(q, (.62, 1.05, .52, 1))]; M['mossrock'] = g.s
# ---------- 驛站：掛鈴的牌子、拴馬的橫木、一頂駕籠；玩家搭的營地 ----------
def kago(g, x, z):                                                 # 駕籠：一根長槓吊著竹編的座箱，沿 x 擺
    b = lambda a, c, t='plank', w=False: g.box(t, a, c, K, rot=w, c=WOOD if t == 'plank' else (1, 1, 1, 1)); b((x - 1.75, 1.18, z - .05), (x + 1.75, 1.28, z + .05), w=True)
    b((x - .52, .10, z - .36), (x + .52, .20, z + .36), w=True); g.box('thatch', (x - .50, .20, z - .34), (x + .50, .55, z + .34), 1.4, c=(1.15, 1.02, .80, 1)); g.box('plank', (x - .56, 1.02, z - .42), (x + .56, 1.10, z + .42), K, rot=True, c=DK)
    for sx in (-1, 1):
        for sz in (-1, 1): g.box('bark', (x + sx * .48 - .03, .2, z + sz * .32 - .03), (x + sx * .48 + .03, 1.04, z + sz * .32 + .03), 1.3)
        g.box('bark', (x + sx * .3 - .03, 1.08, z - .03), (x + sx * .3 + .03, 1.2, z + .03), 1.3); g.box('bark', (x + sx * 1.45 - .035, 0, z - .035), (x + sx * 1.45 + .035, 1.2, z + .035), 1.3)      # 吊繩、歇腳時撐著槓的木杖
    cloth(g, x - .46, x + .46, .58, 1.02, z - .38, IND, 2, .03); g.box('plaster', (x - .42, .54, z - .28), (x + .42, .62, z + .28), 1, c=CLR)
g = G()
for x in (-2.15, -.75): g.box('plank', (x - .07, -.4, -.07), (x + .07, 2.35, .07), K, c=DK)                             # 牌子
roof(g, 1.15, .52, 2.3, .42, 'thatch', .3, .03, o=(-1.45, 0), thick=.10); g.box('plank', (-2.0, 1.05, -.05), (-.9, 1.85, .05), K, rot=True, c=(1.02, .92, .80, 1)); g.box('plaster', (-1.88, 1.14, -.065), (-1.02, 1.76, -.05), 1, c=PAPER)
for y, w in ((1.62, .30), (1.48, .22), (1.34, .30), (1.22, .16)): g.box('plank', (-1.45 - w, y - .018, -.075), (-1.45 + w, y + .018, -.06), K, c=(.10, .09, .10, 1))      # 紙上的墨字，遠看就是幾劃
cyl(g, 'iron', [(1.96, 0), (1.97, .10), (2.08, .085), (2.16, .03), (2.24, .012)], 8, 1, 1, -.52, 0); g.box('plank', (-.75, 2.2, -.035), (-.42, 2.27, .035), K, rot=True, c=DK)      # 鈴：聽到就知道要換班了
for x in (-.35, 2.35): g.box('bark', (x - .06, -.4, .84), (x + .06, 1.12, .96), 1.3)                                    # 拴馬的橫木和水槽
g.box('bark', (-.55, .92, .85), (2.55, 1.02, .95), 1.3, rot=True); g.box('plank', (1.0, .0, 1.05), (2.2, .42, 1.5), K, rot=True, c=DK); g.box('plaster', (1.06, .36, 1.11), (2.14, .425, 1.44), 1, c=(.30, .42, .52, 1))
kago(g, 1.05, -.05); M['eki'] = g.s
g = G()                                                            # 營地：原點是火堆，火的後面（+z）用獸皮搭一面斜棚，底下鋪乾草
for k in range(7): a_ = k * .9; g.box('rock', (-.13, -.05, -.1), (.13, .14, .1), 1.6, R=rotm('y', a_), o=(math.cos(a_) * .5, 0, math.sin(a_) * .5))
for k in range(4): g.box('bark', (-.055, -.42, -.055), (.055, .42, .055), .8, R=rotm('y', k * .8 + .3) @ rotm('z', 1.15), o=(0, .15, 0), c=(.7, .66, .64, 1))
S.fire(g, 0, .10, 0, 1.0, 1.3, 3)
for s_ in (-1, 1): g.box('bark', (-.045, -.3, -.045), (.045, 1.55, .045), 1.3, R=rotm('z', s_ * .07), o=(s_ * 1.25, 0, 1.35)); g.box('bark', (-.035, -2.05, -.035), (.035, .1, .035), 1.3, R=rotm('x', -.86), o=(s_ * 1.18, 1.46, 1.36))
g.box('bark', (-1.5, 1.42, 1.31), (1.5, 1.50, 1.39), 1.3, rot=True)
HD = (.80, .56, .38, 1); r = np.random.default_rng(5); U_, V_ = 6, 4; pt = [[None] * (V_ + 1) for _ in range(U_ + 1)]
for i in range(U_ + 1):
    for j in range(V_ + 1):
        u, v = i / U_ * 2 - 1, j / V_; sag = .10 * (1 - u * u) * math.sin(math.pi * v); pt[i][j] = (u * (1.34 + .07 * math.sin(j * 2.3 + i)), 1.52 - 1.50 * v - sag, 1.34 + 1.62 * v + (.10 * math.sin(i * 2.1) if j == V_ else 0))
for i in range(U_):
    for j in range(V_):
        p = [pt[i][j], pt[i + 1][j], pt[i + 1][j + 1], pt[i][j + 1]]; uv = [(q[0] * .8, q[2] * .8) for q in p]; k = r.uniform(.88, 1.08); c = tuple(e * k for e in HD[:3]) + (1,)
        g.quad('thatch', p[::-1], uv[::-1], n=(0, .73, .68), c=c); g.quad('thatch', p, uv, n=(0, -.73, -.68), c=tuple(e * .62 for e in c[:3]) + (1,))
g.box('thatch', (-1.0, 0, 1.45), (1.0, .10, 2.25), 1.3, c=(1.05, .95, .72, 1)); g.box('plaster', (-.82, .08, 1.55), (.82, .16, 2.1), 1, c=(.42, .34, .30, 1)); g.box('plaster', (-.86, .14, 1.6), (-.52, .32, 2.05), 1, c=(.62, .46, .32, 1))
for i in range(3): g.box('bark', (1.05, .02 + .11 * (i // 2), .55 + .16 * (i % 2) + .08 * (i // 2)), (1.95, .13 + .11 * (i // 2), .67 + .16 * (i % 2) + .08 * (i // 2)), 1.3, rot=True)      # 備用的柴
M['camp'] = g.s
g = G()                                                            # 驛車：四輪的篷車，車頭朝 +z；獵場村等客用
def wheel(x, z, r, y):
    for k in range(12): g.box('plank', (-.045, r - .10, -r * .275), (.045, r, r * .275), K, c=DK, R=rotm('x', k * math.pi / 6), o=(x, y, z))
    for k in range(4): g.box('plank', (-.03, -r + .08, -.03), (.03, r - .08, .03), K, c=WOOD, R=rotm('x', k * math.pi / 4), o=(x, y, z))
    g.box('iron', (x - .09, y - .08, z - .08), (x + .09, y + .08, z + .08), 1)
for x in (-.86, .86): wheel(x, -.95, .55, .55); wheel(x, 1.05, .44, .44)
for z, y in ((-.95, .55), (1.05, .44)): g.box('bark', (-.84, y - .05, z - .05), (.84, y + .05, z + .05), 1.3, rot=True)
g.box('plank', (-.72, .72, -1.55), (.72, .84, 1.55), K, c=WOOD); g.box('plank', (-.10, .56, -1.0), (.10, .72, 1.2), K, c=DK)
for x in (-.72, .66): g.box('plank', (x, .84, -1.55), (x + .06, 1.28, .95), K, c=(.86, .74, .62, 1))
g.box('plank', (-.72, .84, .89), (.72, 1.22, .95), K, rot=True, c=(.86, .74, .62, 1)); g.box('plank', (-.62, .98, 1.02), (.62, 1.08, 1.42), K, rot=True, c=WOOD)      # 車夫的座位
for x in (-.34, .34): g.box('bark', (x - .04, .50, 1.5), (x + .04, .58, 3.3), 1.3)                                       # 車轅，馬牽去吃草了
arc = [(math.cos(t) * .76, 1.24 + math.sin(t) * .86) for t in np.linspace(0, math.pi, 8)]; zs = np.linspace(-1.62, .98, 5)      # 布篷：一圈圈木箍撐起來
for i, (z0, z1) in enumerate(zip(zs, zs[1:])):
    for (x0, y0), (x1, y1) in zip(arc, arc[1:]):
        c = (.94, .87, .72, 1) if i % 2 else (.88, .80, .66, 1); n_ = ((x0 + x1) / 2, (y0 + y1) / 2 - 1.24, 0); m_ = math.hypot(*n_[:2]); n_ = tuple(e / m_ for e in n_); p = [(x0, y0, z0), (x1, y1, z0), (x1, y1, z1), (x0, y0, z1)]; uv = [(0, 0), (.4, 0), (.4, .6), (0, .6)]
        g.quad('plaster', p, uv, n=n_, c=c); g.quad('plaster', p[::-1], uv[::-1], n=tuple(-e for e in n_), c=tuple(e * .55 for e in c[:3]) + (1,))
g.box('thatch', (-.62, .84, -1.45), (.62, .98, .8), 1.3); g.box('plank', (-.58, .98, -1.35), (-.05, 1.42, -.75), K, c=WOOD); g.box('plaster', (.05, .98, -1.4), (.55, 1.30, -.8), 1, c=(.62, .46, .32, 1))      # 車上的貨
lantern(g, .80, 1.36, 1.0, .12); M['wagon'] = g.s
json.dump(M, open(H + '/env_isle.json', 'w'))
print({k: sum(len(a['i']) // 3 for a in v.values()) for k, v in M.items()})
