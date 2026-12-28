# 厚塗寫實另外做的模型：楓樹、高的闊葉樹、農舍、船帆、鹽堆。樹冠是一團一團的葉簇，面片小而多、多半直立，葉尖才會往下垂。輸出 $OIL_OUT/env.json，由 import.gd 存進 assets/models_o/
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import scenery as S
from scenery import G, UP, trunk, rotm, cyl
from brush import OUT
S.M.clear(); M = S.M; K = 1.6
unit = lambda v: np.array(v, float) / max(1e-6, np.linalg.norm(v))

# ---------- 樹冠：一團一團的葉簇。法線照整團的球面走，明暗才會是一整團而不是一片一片 ----------
def clump(g, r, c, R, n, e, sway=.6, mid=None, tex='tree'):
    """c 中心、R 三軸半徑、n 幾片、e 暗到亮。mid 是整棵樹冠的中心，讓外側比內側亮。每四片有一片平放，把洞補起來"""
    c, R = np.array(c, float), np.array(R, float); mid = c if mid is None else np.array(mid, float); a0 = r.uniform(0, 6.28); n = int(n * 1.75)
    for i in range(n):
        y = 1 - 2 * (i + .5) / n; q = math.sqrt(max(0, 1 - y * y)); a = a0 + i * 2.39996; d = np.array([math.cos(a) * q, y, math.sin(a) * q]); p = c + d * R * r.uniform(.45, .95)
        face = unit(np.array([d[0], 0, d[2]]) + r.normal(size=3) * np.array([.7, .22, .7])) if i % 4 else unit(d + UP * .8 + r.normal(size=3) * .3); t = unit(np.cross(UP + r.normal(size=3) * .18, face)); b = np.cross(face, t); s = max(.42, (R[0] * R[1] * R[2]) ** (1 / 3) * r.uniform(.56, .80)); u0 = .5 * (i % 2); V = []; N = []; C = []; U = []; fl = 1 if r.random() < .5 else -1
        for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            v = p + t * x * s + b * z * s * .92; n_ = unit((v - c) / R); o = unit(v - mid); V.append(v); N.append(n_ * .7 + o * .5 + UP * .15); k = e[0] + (e[1] - e[0]) * np.clip(.5 + .38 * n_[1] + .22 * o[1], 0, 1); C.append((k, k, k, sway * .5)); U.append((u0 + .01 + .48 * (x * fl * .5 + .5), .51 + .48 * (.5 - z * .5)))
        g.tri(tex, V, N, U, C, [0, 1, 2, 0, 2, 3])
def limb(g, a, b, w0, w1):                                         # 枝條：三角柱
    a, b = np.array(a, float), np.array(b, float); d = unit(b - a); s = unit(np.cross(d, [.3, .2, 1])); q = np.cross(d, s)
    for j in range(3):
        e = [s * math.cos(t) + q * math.sin(t) for t in (2.094 * j, 2.094 * (j + 1))]; g.tri('tree', [a + e[0] * w0, a + e[1] * w0, b + e[1] * w1, b + e[0] * w1], [e[0], e[1], e[1], e[0]], [(16 + j * .4, 0), (16.4 + j * .4, 0), (16.4 + j * .4, -1.4), (16 + j * .4, -1.4)], [(.74, .74, .74, 0)] * 4, [0, 1, 2, 0, 2, 3])
def shade(name, h, tr, cs):                                        # 影子：每團兩片
    s = G(); cyl(s, 'tree', [(-.4, tr * 1.2), (h * .9, .05)], 4, 2, 1.3); s.s['tree']['u'] = [u + 16 if i % 2 == 0 else u for i, u in enumerate(s.s['tree']['u'])]
    for i, (c, R) in enumerate(cs):
        for v in ([(1, 0, 0), (0, .3, 1)], [(1, .4, .2), (0, 1, .3)]):
            a, b = [np.array(q) * np.array(R) * 1.05 for q in v]; u0 = .5 * (i % 2); s.tri('tree', [c - a - b, c + a - b, c + a + b, c - a + b], [UP] * 4, [(u0, 1), (u0 + .5, 1), (u0 + .5, .5), (u0, .5)], [(1, 1, 1, 0)] * 4, [0, 1, 2, 0, 2, 3])
    M[name + '_sh'] = s.s
def maple():
    """矮而開展：一層一層扁扁的葉雲，層與層之間透空，看得到枝條"""
    g = G(); r = np.random.default_rng(21); at = trunk(g, 4.8, .25, .7, 7, 6); cs = []; mid = (0, 3.4, 0)
    for b in range(6):
        a = b * 1.047 + r.uniform(-.25, .25); L = r.uniform(1.7, 2.9); y = 2.5 + (b % 3) * .75 + r.uniform(-.15, .2); o = at(1.4 + (b % 3) * .5); e = np.array([math.cos(a) * L, y, math.sin(a) * L]); k = (o + e) / 2 + UP * .25; limb(g, o, k, .10, .065); limb(g, k, e, .065, .03); cs.append((e + UP * .12, (1.30, .42, 1.30)))
        d = np.array([math.cos(a + .7), 0, math.sin(a + .7)]); cs.append((k + d * .75 + UP * .55, (.95, .36, .95)))
    for b in range(3): a = .6 + b * 2.09; cs.append((np.array([math.cos(a) * .85, 4.7 + r.uniform(-.25, .35), math.sin(a) * .85]), (1.10, .42, 1.10)))
    cs.append((np.array([.1, 5.4, 0]), (.85, .42, .85)))
    for i, (c, R) in enumerate(cs): clump(g, r, c, R, 11 if R[0] > 1 else 8, (.40, 1.02), .7, mid)
    q = g.s.pop('tree'); M['maple'] = {'maple': q}; shade('maple', 4.6, .24, cs[::2])
def broad():                                                       # 高的闊葉樹（原本的 spruceC）
    g = G(); r = np.random.default_rng(8); h = 13.5; at = trunk(g, h, .30, .5, 8, 7); cs = []; mid = (0, 9.5, 0)
    for i in range(11):
        t = i / 10; y = 6.0 + 7.6 * t; a = i * 2.4; L = 2.3 * math.sin(math.pi * min(1, .28 + t * .72)) ** .8 * (1 - .15 * t); e = np.array([math.cos(a) * L, y, math.sin(a) * L]); R = 1.75 - .55 * t
        if t < .85: limb(g, at(y - 1.5), e, .10, .035)
        cs.append((e, (R * 1.12, R * .85, R * 1.12)))
    for y, R in ((8.6, 1.7), (11.4, 1.5)): cs.append((at(y), (R, R, R)))
    for c, R in cs: clump(g, r, c, R, 14, (.34, 1.0), .7, mid)
    M['spruceC'] = g.s; shade('spruceC', h, .30, cs)
maple(); broad()

# ---------- 農舍：厚茅草、粗細不一的木頭 ----------
def minka(name, lit):
    g = G(); r = np.random.default_rng(4); X, Z, h = 4.6, 3.4, 2.5; jit = lambda s: r.uniform(-s, s)
    wood = lambda k=1.: tuple(np.array([.62, .54, .48]) * k * r.uniform(.78, 1.16)) + (1,)
    g.box('brick', (-X - .25, -1.2, -Z - .25), (X + .25, .10, Z + .25), 1.7, c=(.9, .86, .82, 1)); g.box('plaster', (-X + .05, .1, -Z + .05), (X - .05, h, Z - .05), 3.2, c=(.80, .74, .63, 1))
    def stone(x, z, s):                                            # 礎石
        n = 7; ring = [(math.cos(2 * math.pi * i / n) * s * r.uniform(.8, 1.15), math.sin(2 * math.pi * i / n) * s * r.uniform(.8, 1.15)) for i in range(n)]
        for i in range(n):
            a, b = ring[i], ring[(i + 1) % n]; n_ = (a[0] + b[0], s * .7, a[1] + b[1]); g.quad('rock', [(x + a[0] * 1.15, -.5, z + a[1] * 1.15), (x + a[0] * .8, .17, z + a[1] * .8), (x + b[0] * .8, .17, z + b[1] * .8), (x + b[0] * 1.15, -.5, z + b[1] * 1.15)], [(i * .2, .3), (i * .2, 0), (i * .2 + .2, 0), (i * .2 + .2, .3)], n=n_); g.tri('rock', [(x, .20, z), (x + b[0] * .8, .17, z + b[1] * .8), (x + a[0] * .8, .17, z + a[1] * .8)], [UP] * 3, [(.5, .5), (.6, .5), (.5, .6)], [(1.1, 1.08, 1.02, 1)] * 3, [0, 1, 2])
    def post(x, z, y0, y1, w):                                     # 原木柱：六角、上細下粗、有點歪
        dx, dz = jit(.035), jit(.035); R = [(math.cos(1.047 * i + .5), math.sin(1.047 * i + .5)) for i in range(7)]; c = wood(.86); w1 = w * r.uniform(.80, .92); u = r.random()
        for a, b in zip(R[:-1], R[1:]): g.tri('plank', [(x + a[0] * w, y0, z + a[1] * w), (x + dx + a[0] * w1, y1, z + dz + a[1] * w1), (x + dx + b[0] * w1, y1, z + dz + b[1] * w1), (x + b[0] * w, y0, z + b[1] * w)], [(a[0], 0, a[1]), (a[0], 0, a[1]), (b[0], 0, b[1]), (b[0], 0, b[1])], [(u, y1 / K), (u, 0), (u + .11, 0), (u + .11, y1 / K)], [c] * 4, [0, 1, 2, 0, 2, 3])
    def boards(x0, x1, y0, y1, z, s, axis='x'):                    # 一塊一塊的木板，寬窄與高低都不同
        x = x0
        while x < x1 - .05:
            w = min(r.uniform(.19, .36), x1 - x); t = .035 + r.uniform(0, .03); lo = (x + .008, y0 + jit(.02), -t) ; hi = (x + w - .008, y1 + jit(.035), t); u = r.random()
            f = [(lo[0], lo[1]), (hi[0], lo[1]), (hi[0], hi[1]), (lo[0], hi[1])]; P = [((a, b, z + s * t) if axis == 'x' else (z + s * t, b, a)) for a, b in f]; nrm = (0, 0, s) if axis == 'x' else (s, 0, 0); c = wood()
            flip = (s < 0) if axis == 'x' else (s > 0); uv = [(u, y0 / K), (u + w / K * .55, y0 / K), (u + w / K * .55, -(y1 - y0) / K), (u, -(y1 - y0) / K)]; g.quad('plank', P[::-1] if flip else P, uv[::-1] if flip else uv, n=nrm, c=c)
            top = [((a, hi[1], z + s * q) if axis == 'x' else (z + s * q, hi[1], a)) for a, q in ((lo[0], t), (hi[0], t), (hi[0], 0), (lo[0], 0))]; g.quad('plank', top[::-1] if flip else top, [(0, 0), (.1, 0), (.1, .03), (0, .03)], n=(0, 1, 0), c=tuple(np.array(c[:3]) * 1.25) + (1,)); x += w
    boards(-X, -.25, .12, 1.02, -Z, -1); boards(2.45, X, .12, 1.02, -Z, -1); boards(-X, X, .12, 1.12, Z, 1)
    for s in (-1, 1): boards(-Z, Z, .12, 1.30 if s > 0 else 1.02, s * X, s, 'z')
    for x in (-X, -2.9, -.32, 2.52, X): stone(x, -Z, .20); post(x, -Z - .02, .1, h + .15, .125)
    for x in (-X, -1.6, 1.6, X): post(x, Z + .02, -.1, h + .15, .12)
    for s in (-1, 1): [post(s * (X + .02), z, -.1, h + .15, .115) for z in (-1.2, 1.1)]
    beam = lambda x0, x1, y, z, w, d, k=.8: g.box('plank', (-(x1 - x0) / 2, -w / 2, -d / 2), ((x1 - x0) / 2, w / 2, d / 2), K, rot=True, c=wood(k), R=rotm('z', jit(.008)) @ rotm('x', jit(.06)), o=((x0 + x1) / 2, y, z))
    for z in (-Z - .06, Z + .06): beam(-X - .35, X + .35, 2.28, z, .20, .16); beam(-X, X, 1.10 if z < 0 else 1.18, z, .10, .10, .9)
    for s in (-1, 1): g.box('plank', (s * (X + .06) - .08, 2.18, -Z - .3), (s * (X + .06) + .08, 2.38, Z + .3), K, c=wood(.8))
    # 紙門與格子窗
    g.box('plank', (-.2, .14, -Z - .06), (2.4, 2.18, -Z + .05), K, c=(.40, .35, .32, 1))
    for i in range(3 if lit else 0):
        x = -.08 + i * .80; g.box('glow', (x, .92, -Z - .09), (x + .74, 2.02, -Z - .05), 1, c=(1, .80, .50, 1))
    for i in range(3):
        x = -.10 + i * .80; g.box('plank', (x, .20, -Z - .11), (x + .78, .92, -Z - .06), K, c=wood(.95))
        if not lit: g.box('plank', (x, .92, -Z - .11), (x + .78, 2.04, -Z - .06), K, c=wood(.8))
        for q in (0, .24, .49, .74): g.box('plank', (x + q - .02, .85, -Z - .13), (x + q + .022, 2.06, -Z - .08), K, c=(.36, .30, .27, 1))
        for y in (.90, 1.27, 1.64, 2.03): g.box('plank', (x - .02, y - .02, -Z - .13), (x + .78, y + .02, -Z - .08), K, rot=True, c=(.36, .30, .27, 1))
    for x0, x1, z, s in ((-3.9, -1.7, -Z, -1), (1.7, 3.9, Z, 1)):
        g.box('plank', (x0, 1.16, z - .03), (x1, 2.0, z + .03), K, c=(.10, .09, .09, 1)); x = x0 + .05
        while x < x1: g.box('plank', (x, 1.12, z + s * .03), (x + .075, 2.04, z + s * .09) if s > 0 else (x + .075, 2.04, z - .03), K, c=wood(.7)) if s > 0 else g.box('plank', (x, 1.12, z - .09), (x + .075, 2.04, z - .03), K, c=wood(.7)); x += r.uniform(.19, .24)
        for y in (1.10, 2.06): g.box('plank', (x0 - .1, y - .05, z - .11), (x1 + .1, y + .05, z + .11), K, rot=True, c=wood(.85))
    # 緣側：長短不齊的木板、短柱、踏腳石
    z = -Z - 1.12
    for i in range(6): d = r.uniform(.15, .21); g.box('plank', (-X + jit(.10), .24 + jit(.008), z), (X + jit(.10), .33 + jit(.008), z + d - .012), K, rot=True, c=wood(1.35)); z += d
    for x in (-X + .15, -1.5, 1.5, X - .15): stone(x, -Z - 1.0, .17); post(x, -Z - .98, .1, h - .02, .095)
    stone(1.1, -Z - 1.45, .34)
    # 屋頂：剖面從簷底繞出來，圓圓的一圈再往上爬；坡面有起伏
    ex, ez, y0, rise, th = X + 1.45, Z + 1.65, h + .02, 4.1, .52; g1 = .38; W = np.random.default_rng(6); ph = W.uniform(0, 6.28, 8)
    wob = lambda a, b: .055 * math.sin(a * 1.9 + ph[0]) + .045 * math.sin(a * 4.3 + b * 2.0 + ph[1]) + .03 * math.sin(b * 5.0 + a * 1.1 + ph[2])
    prof = [(-.85, -.30), (-.10, -.42), (.06, -.34), (.12, -.12), (.03, .10)]      # 往外幾公尺、比簷線高幾公尺
    T = [i / 7 for i in range(8)]; rows = [('p', q) for q in prof] + [('t', t) for t in T[0:]]
    U = np.linspace(-1, 1, 13)
    def spot(side, u, row):
        k, v = row
        if k == 'p': out, up, t = v[0], v[1] * th / .52, 0
        else: t = v * .97; out, up = -.12 * (1 - t), .12
        A, B = (ex, ez) if side in 'fb' else (ez, ex)              # A 沿著屋簷、B 往屋脊
        y = y0 + rise * t ** 1.16 + up + .10 * abs(u) ** 3 * (1 - t) ** 2
        if side in 'fb': run = ex - (ex * g1) * min(t, .5) * 2; a = u * (run + (out if t < .5 else 0)); b = ez * (1 - t) + out; w = wob(a, t * 4 + (0 if side == 'f' else 3)); p = [a, y + w * .6, (b + w) * (-1 if side == 'f' else 1)]
        else: a = u * (ez * (1 - t) + out); b = ex - ex * g1 * min(t, .5) * 2 + out; w = wob(a + 9, t * 4 + (0 if side == 'l' else 3)); p = [(b + w) * (-1 if side == 'l' else 1), y + w * .6, a]
        return np.array(p)
    for side in 'fblr':
        rw = rows if side in 'fb' else [q for q in rows if q[0] == 'p' or q[1] <= .5]
        P = [[spot(side, u, q) for u in U] for q in rw]; run = [0]
        for i in range(1, len(rw)): run.append(run[-1] + np.linalg.norm(P[i][6] - P[i - 1][6]))
        N = [[None] * 13 for _ in rw]
        for i in range(len(rw)):
            for j in range(13):
                du = P[i][min(12, j + 1)] - P[i][max(0, j - 1)]; dv = P[min(len(rw) - 1, i + 1)][j] - P[max(0, i - 1)][j]; n = np.cross(du, dv); N[i][j] = unit(n) * (1 if n @ np.array([0, .35, -1 if side == 'f' else 1] if side in 'fb' else [-1 if side == 'l' else 1, .35, 0]) > 0 else -1)
        flip = side in 'br'
        for i in range(len(rw) - 1):
            for j in range(12):
                q = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]; V = [P[a][b] for a, b in q]; al = 0 if side in 'fb' else 2; uv = [(P[a][b][al] / 2.1, -run[a] / 2.1) for a, b in q]; C = []
                for a, b in q:
                    k = (.50, .60, .84, 1.0, 1.06)[a] if a < 5 else .92 + .12 * math.sin(P[a][b][al] * 1.3 + a) * .5 + .02 * a; m = max(0, math.sin(P[a][b][0] * .9 + ph[4]) * math.sin(P[a][b][2] * 1.1 + a * .8 + ph[5]) - .35) * (1.2 if side in 'bl' else .55) * (a >= 5); C.append((k * (1 - .30 * m), k * (1 + .02 * m), k * (1 - .42 * m), 1))
                n0 = np.cross(V[1] - V[0], V[2] - V[0]); I = [0, 1, 2, 0, 2, 3] if n0 @ N[i][j] > 0 else [0, 2, 1, 0, 3, 2]; g.tri('thatch', V, [N[a][b] for a, b in q], uv, C, I)
        # 簷口垂下來的草梢
        e = P[2]
        for j in range(12):
            for lay, (dy, k) in enumerate(((.22, .92), (.34, .70))):
                a, b = e[j], e[j + 1]; o = N[2][j] * (.05 - .10 * lay); s0 = r.random() * .5
                g.tri('straw', [a + o - UP * dy, b + o - UP * dy, b + o + UP * .12, a + o + UP * .12], [N[3][j]] * 4, [(s0, 1), (s0 + .5, 1), (s0 + .5, 0), (s0, 0)], [(k * .8, k * .8, k * .8, .15)] * 2 + [(k, k, k, 0)] * 2, [0, 1, 2, 0, 2, 3])
    zt = ez * .485; yt = y0 + rise * (.485) ** 1.16; xt = ex - ex * g1 - .16
    for s in (-1, 1): g.tri('plank', [(s * xt, yt, -zt), (s * xt, yt, zt), (s * xt, y0 + rise * .97, 0)], [(s, .1, 0)] * 3, [(0, 0), (1.8, 0), (.9, -1.6)], [(.55, .48, .43, 1)] * 3, [0, 2, 1] if s > 0 else [0, 1, 2])
    # 屋脊：捆起來的茅草、兩根竹竿、跨在上面的馬架
    L = ex - ex * g1 + .12; top = y0 + rise * .97; pr = [(math.cos(t) * .42, math.sin(t) * .40) for t in np.linspace(-.35, math.pi + .35, 7)]
    for i in range(8):
        x0, x1 = -L + 2 * L * i / 8, -L + 2 * L * (i + 1) / 8; y_ = lambda x: top + .02 + .09 * (x / L) ** 2
        for (z0, q0), (z1, q1) in zip(pr, pr[1:]): g.tri('thatch', [(x0, y_(x0) + q0, z0), (x1, y_(x1) + q0, z0), (x1, y_(x1) + q1, z1), (x0, y_(x0) + q1, z1)], [(0, q0 + .1, z0), (0, q0 + .1, z0), (0, q1 + .1, z1), (0, q1 + .1, z1)], [(z0, x0 / 2), (z0, x1 / 2), (z1, x1 / 2), (z1, x0 / 2)], [(.86, .84, .80, 1)] * 4, [0, 2, 1, 0, 3, 2])
    for s in (-1, 1): g.tri('thatch', [(s * L, top + .1, 0)] + [(s * L, top + .11 + q, z) for z, q in pr], [(s, 0, 0)] * 8, [(.5, .5)] + [(.5 + z, .5 + q) for z, q in pr], [(.62, .58, .52, 1)] * 8, sum([[0, i, i + 1] if s < 0 else [0, i + 1, i] for i in range(1, 7)], []))
    for i in range(6):
        x = -L * .86 + i * L * 1.72 / 5 + jit(.06)
        for s in (-1, 1): g.box('bark', (-.07, -.95, -.06), (.07, .62, .06), 1.3, c=(.80, .74, .70, 1), R=rotm('x', s * .62 + jit(.05)) @ rotm('z', jit(.05)), o=(x + s * .06, top + .30, s * -.10))
    for s in (-1, 1): g.box('bark', (-L * .98, -.05, -.05), (L * .98, .05, .05), 1.3, rot=True, c=(1.0, .90, .66, 1), o=(0, top + .02, s * .50), R=np.eye(3))
    # 簷下掛的柿子
    for i, x in enumerate((-3.6, -3.25, -2.9, 3.1, 3.45)):
        z = -Z - 1.0; g.box('plank', (x - .008, 1.22, z - .008), (x + .008, 2.32, z + .008), K, c=(.75, .68, .5, 1))
        for q in range(5):
            y = 1.28 + q * .19 + jit(.02); s = .062; P = [(x + s, y, z), (x, y, z + s), (x - s, y, z), (x, y, z - s)]
            for a, b in zip(P, P[1:] + P[:1]):
                for t in (s * .8, -s): m = np.array([a, b, (x, y + t, z)], float); n = m - np.array([x, y, z]); g.tri('plaster', list(m), list(n), [(0, 0), (.05, 0), (0, .05)], [(.98, .47, .20, 1)] * 3, [0, 2, 1] if t > 0 else [0, 1, 2])
    # 簷下和牆腳壓暗
    for tex, a in g.s.items():
        if tex in ('glow', 'thatch', 'straw'): continue
        v = np.array(a['v']).reshape(-1, 3); c = np.array(a['c']).reshape(-1, 4); k = 1 - .36 * np.clip((v[:, 1] - 1.55) / .8, 0, 1) * (v[:, 1] < 2.7) - .18 * np.clip((.4 - v[:, 1]) / .4, 0, 1); c[:, :3] *= k[:, None]; a['c'] = [round(float(q), 3) for q in c.ravel()]
    M[name] = g.s
minka('minka', True); minka('minka0', False)

# ---------- 帆船的帆與鹽堆：像素版借用白牆的貼圖，厚塗的白牆有剝落的痕跡，這兩樣要換掉 ----------
I = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../env_isle.json')))
sail = I['boat'].pop('plaster'); sail['c'] = [q * (1.12, 1.26, 1.44, 1)[i % 4] for i, q in enumerate(sail['c'])]; sail['u'] = [q * 2.5 for q in sail['u']]; M['boat'] = dict(I['boat'], cloth=sail)
salt = I['saltpile']['plaster']; salt['c'] = [q * 1.55 if i % 4 < 3 else q for i, q in enumerate(salt['c'])]; salt['u'] = [q * .3 for q in salt['u']]; M['saltpile'] = {'plaster': salt}
os.makedirs(OUT, exist_ok=True); json.dump({k: v for k, v in M.items() if k in ('maple', 'maple_sh', 'spruceC', 'spruceC_sh', 'minka', 'minka0', 'boat', 'saltpile')}, open(OUT + 'env.json', 'w')); print({k: sum(len(a['i']) // 3 for a in v.values()) for k, v in M.items()})
