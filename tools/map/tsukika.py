# 月霞的地圖：海岸、山、溪、路、梯田、樹石的擺放。輸出 assets/data/tsukika.bin（高度、水面、地表、草木）與 tsukika.json（地點、溪、橋、魔物）。
# 只需要 numpy。用法：python3 tools/map/tsukika.py [預覽圖.png]
# 這裡一律用「東、北」公尺，原點在島的中央；寫檔時換成遊戲的坐標：x＝負的東、z＝北。
import json, math, os, struct, sys, zlib
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HALF, CELL = 576, 2                      # 地圖一半多寬、幾公尺一格
N = HALF * 2 // CELL + 1
TILE = 32                                # 草木照這個大小分區，走近才擺出來
TOP = 92.0                               # 主峰大約多高
_g = np.arange(N) * CELL - HALF
X, Z = np.meshgrid(_g, _g, indexing='ij')
E, NO = -X.astype(float), Z.astype(float)
rng = np.random.default_rng(20)

# ---------- 地點：代號、名字、東、北、整平的半徑、進到多近算到了 ----------
PLACES = [
    ('home', '穗月村', -150, 285, 50, 58), ('tea', '山腰茶屋', 5, 62, 13, 20), ('port', '漁港', 5, -352, 40, 52),
    ('castle', '月霞城', -95, -178, 44, 62), ('fall', '大瀑布', 74, -106, 0, 34), ('shrine', '鳥居參道', -62, -268, 13, 24),
    ('peak', '霧峰', 165, 135, 11, 24), ('hut', '獵師小屋', 240, 262, 12, 20), ('light', '燈塔', 300, -362, 11, 24),
    ('boar', '野豬竹林', -322, 192, 0, 46), ('wolf', '狼嶺', 352, 118, 20, 34), ('bear', '巨熊岩棚', 228, -30, 20, 30),
    ('moss', '溪谷水苔', -250, 62, 0, 24), ('salt', '鹽田', -372, -78, 34, 40), ('bee', '蜂巢山壁', 185, -205, 12, 22),
    ('dojo', '兩人的練習場', -10, 392, 14, 22), ('wreck', '擱淺的貨船', -263, -268, 0, 28), ('small', '山中小社', -92, 168, 11, 18),
    ('mine', '廢鐵礦坑', 105, 300, 11, 20), ('cove', '海蝕洞', 372, -165, 0, 24)]
MAIN = [(-150, 285), (-118, 225), (-92, 176), (-62, 142), (-34, 104), (5, 62), (36, 22), (42, -24), (18, -60), (-4, -90), (12, -122), (-28, -146), (-95, -178), (-88, -222), (-62, -262), (-34, -312), (5, -345)]
SIDE = [[(-150, 285), (-90, 350), (-10, 392), (60, 350), (105, 300), (180, 290), (240, 262), (320, 205), (352, 118)],
        [(-150, 285), (-240, 250), (-322, 192), (-300, 120), (-264, 80), (-280, 54), (-288, 6), (-324, -30), (-368, -70), (-330, -180), (-262, -248)],
        [(5, 62), (62, 58), (108, 84), (96, 122), (138, 116), (165, 135)],
        [(42, -24), (110, -34), (170, -52), (228, -30), (320, 20), (352, 118)],
        [(12, -122), (52, -118)],
        [(52, -118), (110, -150), (185, -199), (290, -200), (366, -168)],
        [(185, -199), (230, -290), (300, -356)],
        [(5, -345), (110, -330), (200, -300), (230, -290)],
        [(-262, -248), (-160, -280), (-62, -262)]]
STREAMS = [[(122, 62), (100, 10), (84, -40), (74, -90), (74, -108), (80, -170), (62, -260), (60, -330), (40, -470)],
           [(60, 152), (-30, 136), (-130, 100), (-240, 45), (-330, 20), (-520, 30)]]
FALL = (74.0, -98.0, 34.0)               # 大瀑布：東、北、落差

# ---------- 工具 ----------
def xz_(e, n): return [round(-float(e), 2), round(float(n), 2)]

def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def noise(base, octs, seed, ridge=False):
    r = np.random.default_rng(seed); out = np.zeros((N, N)); w = 0
    u0 = (np.arange(N) * CELL) / (HALF * 2)
    for o in range(octs):
        k = base * 2 ** o; g = r.uniform(-1, 1, (k + 2, k + 2)); u = u0 * k; i = np.minimum(u.astype(int), k); f = u - i; f = f * f * (3 - 2 * f)
        a, b, c, d = g[np.ix_(i, i)], g[np.ix_(i, i + 1)], g[np.ix_(i + 1, i)], g[np.ix_(i + 1, i + 1)]
        fz, fx = f[None, :], f[:, None]; v = (a * (1 - fz) + b * fz) * (1 - fx) + (c * (1 - fz) + d * fz) * fx
        out += (1 - 2 * np.abs(v) if ridge else v) * .5 ** o; w += .5 ** o
    return out / w

def blob(cx, cy, rx, ry):
    return np.exp(-(((E - cx) / rx) ** 2 + ((NO - cy) / ry) ** 2))

def curve(pts, step=2.0):
    p = np.array(pts, float); q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); o = []
    for i in range(len(p) - 1):
        a0, a1, a2, a3 = q[i:i + 4]
        for t in np.linspace(0, 1, 24, endpoint=False):
            o.append(.5 * (2 * a1 + (a2 - a0) * t + (2 * a0 - 5 * a1 + 4 * a2 - a3) * t * t + (3 * a1 - a0 - 3 * a2 + a3) * t ** 3))
    o = np.array(o + [p[-1]]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(o, axis=0).T))]; n = max(2, int(s[-1] / step))
    u = np.linspace(0, s[-1], n + 1)
    return np.stack([np.interp(u, s, o[:, 0]), np.interp(u, s, o[:, 1])], 1)

def near(p, r):
    """每一格離線 p 多遠、最近的是第幾點（只算 r 公尺內）"""
    D = np.full((N, N), 1e6); K = np.zeros((N, N), int); w = int(r / CELL) + 1
    for j, (e, n) in enumerate(p):
        i, k = int(round((-e + HALF) / CELL)), int(round((n + HALF) / CELL)); a, b, c, d = max(0, i - w), min(N, i + w + 1), max(0, k - w), min(N, k + w + 1)
        q = np.hypot(E[a:b, c:d] - e, NO[a:b, c:d] - n); m = q < D[a:b, c:d]
        D[a:b, c:d][m] = q[m]; K[a:b, c:d][m] = j
    return D, K

def at(a, e, n):
    u = np.clip((-np.asarray(e, float) + HALF) / CELL, 0, N - 1.001); v = np.clip((np.asarray(n, float) + HALF) / CELL, 0, N - 1.001)
    i, k = u.astype(int), v.astype(int); u, v = u - i, v - k
    return (a[i, k] * (1 - v) + a[i, k + 1] * v) * (1 - u) + (a[i + 1, k] * (1 - v) + a[i + 1, k + 1] * v) * u

def soft(v, s):
    k = np.exp(-.5 * (np.arange(-3 * s, 3 * s + 1) / s) ** 2); k /= k.sum()
    return np.convolve(np.pad(v, 3 * s, mode='edge'), k, 'valid')

# ---------- 海岸與山 ----------
q, q2, rg = noise(4, 5, 41), noise(12, 4, 42), noise(6, 4, 47, True)
a = np.arctan2(E, NO)
shore = 446 + 26 * np.sin(a * 3 + .6) + 16 * np.sin(a * 5 + 1.9) + 40 * q + 14 * q2 - np.hypot(E * .98, NO * 1.02)      # 離海岸幾公尺，正的是陸地
for c, m in (((300, -355, 70, 60), 100), ((20, -462, 72, 62), -310), ((-330, -335, 80, 60), -90), ((435, -160, 50, 60), -54), ((-450, 60, 60, 60), -48), ((-262, -290, 34, 30), -34)):
    shore = shore + m * blob(*c)
inl = ss(0, 130, shore)
h = 1.5 * ss(0, 22, shore) + inl * (9 + 11 * q + 4 * q2)
h += inl * TOP * blob(165, 118, 205, 150) * (.62 + .34 * (rg + .3 * q2))                       # 霧峰
h += inl * 30 * blob(-105, -140, 95, 60) + inl * 22 * blob(330, 40, 110, 170)                  # 城山、東稜
h -= inl * 14 * blob(-170, 280, 130, 85) + inl * 14 * blob(5, -345, 140, 62)
cliff = ss(.05, .35, noise(7, 2, 51) + .5 * blob(372, -165, 90, 80) - .9 * blob(5, -380, 170, 90) - .9 * blob(-372, -90, 70, 80) - .8 * blob(-262, -270, 70, 60))      # 斷崖的海岸
h += cliff * 9 * ss(4, 14, shore) * (1 - ss(40, 150, shore))
h = np.where(shore < 0, np.maximum(-9, np.where(shore > -18, shore * .075, -1.35 + (shore + 18) * .16)), np.maximum(h, .05))
# 大瀑布：整條山腰斷成上下兩層，東邊的斷崖比西邊長
s = NO - (FALL[1] + 7 * np.sin((E - FALL[0]) * .06) + 5 * q2); env = ss(72, 34, FALL[0] - E) * ss(125, 60, E - FALL[0])
h += env * FALL[2] * (ss(-2.8, 2.2, s) - ss(-110, 85, s))
low = (6.5 + 1.5 * q2) * ss(30, 110, shore); h = np.where(shore > 0, low + np.logaddexp(0, (h - low) / 1.5) * 1.5, h)      # 內陸不低於海面
# 岩峰：山上一根根豎起來的石柱，避開路和地點
LINES = [curve(p, 6.0) for p in [MAIN] + SIDE] + [curve(p, 6.0) for p in STREAMS]
def gap(e, n):
    return min(min(np.hypot(p[:, 0] - e, p[:, 1] - n).min() for p in LINES), min(math.hypot(e - o[2], n - o[3]) - o[4] - 6 for o in PLACES if o[4]))
crag = np.zeros((N, N)); k = 0; flute = noise(72, 2, 200, True) - .35      # 岩壁上一道一道的裂溝
for _ in range(900):
    e, n = 165 + rng.normal(0, 82), 95 + rng.normal(0, 62); r = rng.uniform(8, 20)
    if k >= 60 or gap(e, n) < r + 8 or at(h, e, n) < 27 or at(env, e, n) > .2 and abs(n + 98) < 30: continue
    t = rng.uniform(0, math.pi); u, v = (E - e) * math.cos(t) + (NO - n) * math.sin(t), (NO - n) * math.cos(t) - (E - e) * math.sin(t)
    d = np.hypot(u / 1.35, v) + 2.6 * q2 + 4.2 * flute; crag = np.maximum(crag, rng.uniform(.9, 1.7) * r * (.62 * ss(r, r * .62, d) + .38 * ss(r * .7, r * .2, d))); k += 1
h += crag
# 整平的地方
lv = {}
for c, _, e, n, r, _ in PLACES:
    if r > 0:
        d = np.hypot(E - e, NO - n); y = float(np.average(h, weights=np.exp(-(d / r) ** 2) * (shore > 6)))
        y = {'port': 2.3, 'salt': 1.5, 'light': 15.6}.get(c, y); lv[c] = y
        h = np.where(shore > -2, h + (y + .25 * q2 - h) * ss(r * 1.55, r * .85, d), h)
# 海蝕洞：斷崖被浪掏出一個小灣，灣底是貼著海面的碎石灘
d = np.hypot((E - 375) / 1.25, NO + 166) + 2.2 * q2; h = np.where((shore > -2) & (d < 26), np.minimum(h, 1.0 - .05 * np.clip(E - 372, 0, 20) + 13 * ss(9, 16.5, d)), h)
KC, KF, KH = np.array([-122.0, -138.0]), np.array([.559, -.829]), 12.5      # 本丸的中心、大門朝哪邊、比城下高多少。四周的石垣是模型（isle.py 的 honmaru）
ku, kw = (E - KC[0]) * -KF[1] + (NO - KC[1]) * KF[0], (E - KC[0]) * KF[0] + (NO - KC[1]) * KF[1]; keep = np.maximum(np.abs(ku) - 21.5, np.abs(kw) - 17.5); lv['keep'] = lv['castle'] + KH
h += (lv['castle'] - .3 - h) * ss(17, 6, keep) * (h > lv['castle'] - .3); h += (lv['keep'] - h) * ss(4.5, 0, keep)
ramp = np.clip((kw - 20) / 24, 0, 1); h += (lv['keep'] - KH * ramp - h) * ss(6.4, 3.4, np.abs(ku)) * (kw > 17) * ss(48, 43, kw)
# 梯田：村子西南邊一階一階
pad = ss(.42, .55, blob(-206, 238, 70, 40) + .10 * q2) * ss(56, 64, np.hypot(E + 150, NO - 285)); st = h / 1.1; f = st - np.floor(st)
h += pad * ((np.floor(st) + ss(.72, 1.0, f)) * 1.1 - h)

# 廢鐵礦坑：從空地往山裡挖一條平的坑道口，盡頭是封起來的洞
PIT = math.radians(170); t = (E - 105) * math.sin(PIT) + (NO - 300) * math.cos(PIT); u = np.abs((E - 105) * math.cos(PIT) - (NO - 300) * math.sin(PIT))
h = np.where((t > 4) & (t < 24), np.minimum(h, lv['mine'] - .8 + 16 * np.maximum(ss(3.4, 9.0, u), ss(15.5, 21, t))), h)

# ---------- 路 ----------
road = np.full((N, N), -9.0); allow = []
for pts, half in [(MAIN, 1.7)] + [(p, 1.15) for p in SIDE]:
    p = curve(pts); y = at(h, p[:, 0], p[:, 1]); y0, y1 = y[0], y[-1]; v = soft(y, 7)
    for _ in range(60):
        for i in range(1, len(v)): v[i] = min(max(v[i], v[i - 1] - .72), v[i - 1] + .72)
        for i in range(len(v) - 2, -1, -1): v[i] = min(max(v[i], v[i + 1] - .72), v[i + 1] + .72)
    t = np.linspace(0, 1, len(v)); m = min(12, len(v) // 3); w = np.zeros(len(v)); w[:m] = np.linspace(1, 0, m); v += (y0 - v[0]) * w; v += (y1 - v[-1]) * w[::-1]
    v = np.maximum(soft(v, 3), .9)
    D, K = near(p, 18); h += (v[K] - h) * ss(half + 9.0, half + 1.0, D); road = np.maximum(road, half - D)
    allow.append((p, v))

# ---------- 溪與橋 ----------
water = np.full((N, N), -1000.0); streams = []; bridges = []; bank = np.full((N, N), 1e6)
for k, pts in enumerate(STREAMS):
    p = curve(pts, 3.0); y = at(h, p[:, 0], p[:, 1]) - .45
    if k == 0:                                                       # 瀑布的上下兩段各自平順，中間直落
        c = int(np.argmin(np.hypot(p[:, 0] - FALL[0], p[:, 1] - FALL[1]))); y = np.r_[soft(y[:c - 1], 4), soft(y[c - 1:], 4)]; y[c - 1:c + 2] = [y[c - 2], y[c + 2] + .1, y[c + 2] + .05]
    else:
        y = soft(y, 5)
    cross = []                                                       # 和路交叉的地方：溪一定比路低，才搭得了橋
    for pp, v in allow:
        dd = np.hypot(pp[:, None, 0] - p[None, :, 0], pp[:, None, 1] - p[None, :, 1]); i, j = np.unravel_index(dd.argmin(), dd.shape)
        if dd[i, j] < 2.0 and 5 <= i <= len(pp) - 6: cross.append((pp, i, max(float(v[i]), 1.0))); y[max(0, j - 2):j + 3] = np.minimum(y[max(0, j - 2):j + 3], max(float(v[i]), 1.0) - .95)
    y = np.maximum(np.minimum.accumulate(y), .02); inland = at(shore, p[:, 0], p[:, 1]) > -26; p, y = p[inland], y[inland]
    D, K = near(p, 24); w = y[K]; side = ss(3.4, 9.5, D)
    h = np.where(D < 20, np.minimum(np.maximum(h, w + .22 * ss(2.4, 4.0, D) - .62 * ss(3.1, 1.6, D) - np.maximum(D - 6.5, 0) * .55), np.where(D < 9.5, w + .28 + side * 7.0, 1e6)), h)
    h = np.where(D < 3.2, w - .62 * ss(3.1, 1.6, D) + .28 * ss(2.0, 3.1, D), h)
    water = np.where(D < 5.5, np.maximum(water, w), water); bank = np.minimum(bank, D)
    streams.append([[round(-e, 2), round(n, 2), round(float(v), 2)] for (e, n), v in zip(p, y)])
    for pp, i, lvl in cross:                                         # 搭橋：順著路的方向，兩頭墊平
        e, n = pp[i]; d = pp[i + 4] - pp[i - 4]; d /= np.hypot(*d); bridges.append([round(-e, 2), round(n, 2), round(lvl, 2), round(-d[0], 4), round(d[1], 4)])
        for sgn in (-1, 1):
            o = np.hypot(E - e - d[0] * sgn * 6.6, NO - n - d[1] * sgn * 6.6); h += (lvl + .02 - h) * ss(8.5, 2.2, o) * (D > 2.6)
        road = np.where((D < 3.2) & (road > -2), -2, road)
h = np.where((shore < 0) & (h > -.02) & (bank > 6), -.02 + shore * .075, h)
water = np.where((h < 0) & (water < 0), 0.0, water)

# ---------- 地表 ----------
gx, gz = np.gradient(h, CELL); slope = np.hypot(gx, gz)
sand = ss(20, 9, shore + 5 * q2) * ss(3.6, 2.2, h) * ss(.7, .35, slope); salt = ss(38, 33, np.maximum(np.abs(E + 372), np.abs(NO + 78) * .8) + 0 * E) * (h < 3)
sand = np.maximum(sand, (h < .3) * 1.0)
bare = np.full((N, N), -9.0)
for c, _, e, n, r, _ in PLACES:
    if r > 0: bare = np.maximum(bare, (r * {'home': .30, 'port': .44, 'castle': .46}.get(c, .62) + (14 * q2 + 10 * noise(40, 2, 77)) * (r > 20) - np.hypot(E - e, NO - n)) * .4)
road = np.maximum(road, np.minimum(bare, 1.6)); road = np.maximum(road, ss(2.5, 0, keep) * 6 - 4.4); road = np.maximum(road, np.where((kw > 15) & (kw < 47), 2.6 - np.abs(ku), -9))
bamboo = ss(.30, .62, blob(-325, 190, 82, 68) + .12 * q2)
red = .5 + .55 * q + .5 * blob(-70, -250, 60, 70) + .35 * blob(-95, 120, 90, 90) + .3 * blob(5, 62, 60, 60) - .5 * bamboo - .25 * ss(30, 70, h)

# ---------- 建築：[種類, 東, 北, 正面朝哪邊（東、北）, 高度或 None＝貼著地] ----------
props = []; decks = []; FOOT = {'minka': 6.4, 'minka0': 6.4, 'machiya': 6.0, 'shop': 6.0, 'inn': 7.4, 'todai': 0, 'hokora': 0, 'torii': -9}
def prop(kind, e, n, fe, fn, y=None): props.append([kind, round(-e, 2), round(n, 2), round(math.atan2(fe, -fn), 4), None if y is None else round(float(y), 2)])
def ring(c, l):                                                       # 圍著地點擺：[種類, 方位角（北是 0、順時針）, 離多遠]，正面朝中心
    o = next(p for p in PLACES if p[0] == c)
    for kd, a_, r in l:
        t_ = 0                                                       # 會壓到路就往旁邊挪
        for t_ in (0, 6, -6, 12, -12, 18, -18, 25, -25, 33, -33):
            x_ = math.radians(a_ + t_); c_ = o[2] + math.sin(x_) * r, o[3] + math.cos(x_) * r
            if min(np.hypot(p[:, 0] - c_[0], p[:, 1] - c_[1]).min() for p, _ in allow) > FOOT.get(kd, 1.6) + 1.5: break
        a_ = math.radians(a_ + t_); prop(kd, o[2] + math.sin(a_) * r, o[3] + math.cos(a_) * r, -math.sin(a_), -math.cos(a_))
ring('home', [('minka', 352, 22), ('minka', 305, 24), ('minka', 238, 22), ('minka', 88, 21), ('minka', 188, 27), ('minka0', 42, 32), ('well', 60, 11), ('woodpile', 322, 17), ('garden', 20, 38), ('garden', 285, 41)])
ring('castle', [('inn', 22, 25), ('shop', 58, 24), ('machiya', 91, 23.5), ('shop', 124, 24), ('shop', 246, 22.5), ('machiya', 276, 23.5), ('machiya', 214, 25), ('machiya', 74, 38), ('machiya', 108, 38), ('machiya', 260, 37), ('machiya', 232, 38), ('well', 300, 13)])
ring('tea', [('shop', 335, 12)])
ring('port', [('machiya', 328, 24), ('shop', 296, 24), ('inn', 40, 24), ('machiya', 74, 25), ('machiya', 262, 26), ('machiya', 312, 38), ('machiya', 58, 39), ('crate', 160, 17), ('crate', 165, 18), ('barrel', 200, 17), ('sacks', 215, 16), ('barrel', 150, 19)])
ring('salt', [('minka', 62, 46), ('minka', 98, 47), ('barrel', 76, 41), ('sacks', 84, 41)]); ring('hut', [('minka', 30, 9), ('woodpile', 100, 7)]); ring('light', [('todai', 0, 0), ('crate', 60, 7)])
ring('small', [('hokora', 0, 6), ('torii', 180, 6), ('toro', 150, 4), ('toro', 210, 4)]);  ring('dojo', [('hokora', 0, 12), ('toro', 330, 11), ('toro', 30, 11)]); ring('peak', [('hokora', 20, 6), ('torii', 200, 5)])
loc = lambda u, w: KC + np.array([-KF[1], KF[0]]) * u + KF * w         # 本丸裡的位置：往右幾公尺、往大門幾公尺
for kd, u, w, f in (('honmaru', 0, 0, 1), ('tenshu', 0, -7, 1), ('mon', 0, 19.6, 1), ('yagura', -18.6, 15.2, 1), ('yagura', 18.6, 15.2, 1), ('yagura', 18.6, -15.2, -1), ('toro', -5, 7, 1), ('toro', 5, 7, 1)): prop(kd, *loc(u, w), *(KF * f), y=lv['keep'])
decks.append([*xz_(*KC), round(-KF[0], 4), round(KF[1], 4), 20.0, 24.0, round(lv['keep'], 2)])      # 平台：中心、朝向、一半多長、一半多寬、高度
def stairs(p, y, half=0.0):                                           # 沿著線鋪石階：每升 17 公分一級，太平的地方不鋪
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; y = np.asarray(y); up = 1 if y[-1] > y[0] else -1
    t = np.arange(0, s[-1], .1); v = np.interp(t, s, y); a_ = np.interp(t, s, p[:, 0]); b_ = np.interp(t, s, p[:, 1]); last = v[0]
    for i in range(6, len(t) - 6):
        if abs(v[i] - last) < .17: continue
        last = v[i]; g_ = (v[i + 5] - v[i - 5]) * up
        if g_ > .13: d = np.array([a_[i + 5] - a_[i - 5], b_[i + 5] - b_[i - 5]]) * -up; prop('step', a_[i], b_[i], d[0], d[1], v[i] + .07)
main_, my = allow[0]; i0 = int(np.argmin(np.hypot(main_[:, 0] + 95, main_[:, 1] + 178))); i1 = int(np.argmin(np.hypot(main_[:, 0] + 34, main_[:, 1] + 312)))
way = main_[i0 + 14:i1]; wy = at(h, way[:, 0], way[:, 1]); stairs(way, wy); t = np.linspace(0, 1, 80); w_ = np.array([loc(0, 20 + 24 * k) for k in t]); stairs(w_, at(h, w_[:, 0], w_[:, 1]))
for k in range(5, len(way) - 3, 6): d = way[k - 2] - way[k + 2]; prop('torii', *way[k], -d[0], -d[1])      # 參道的鳥居：每十二公尺一座
for k in range(8, len(way) - 3, 12):
    d = way[k - 2] - way[k + 2]; d /= np.hypot(*d); [prop('toro', *(way[k] + np.array([-d[1], d[0]]) * s_ * 2.9), -d[0], -d[1]) for s_ in (-1, 1)]
for e, L in ((-16, 5), (6, 7), (28, 5)):                               # 碼頭：從灘上往南伸出去
    n = next(v for v in np.arange(-352, -460, -.5) if at(h, e, v) < 1.25)
    for k in range(L): prop('pier', e, n - 2.6 - k * 6, 0, 1, 1.15)
    decks.append([*xz_(e, n - 2.6 - (L - 1) * 3), 0, 1, L * 3.0, 1.5, 1.19])
    if e != 28: prop('boat', e + 3.9, n - L * 6 + 5, 0, -1, 0)
    if e == 6: prop('boat', e - 3.9, n - L * 6 + 11, 0, 1, 0)
road = np.where((np.abs(ku) < 23.5) & (np.abs(kw) < 19.5), 2.0, road)

# ---------- 小東西與村民：自己找附近空著的平地 ----------
SIZE = {'eki': 2.7, 'yatai': 1.7, 'yatai2': 1.7, 'parasol': 1.6, 'hasa': 2.6, 'fishrack': 2.0, 'net': 2.2, 'chozuya': 2.8, 'taru': 1.1, 'tub': .6, 'jizo': .5, 'chochin': .5, 'nobori': .5, 'nobori2': .5, 'takegaki': 1.2, 'scarecrow': .7, 'bench': 1.0, 'hokora': 2.4,
        'minka': 6.2, 'minka0': 6.2, 'machiya': 5.7, 'shop': 5.9, 'inn': 7.4, 'well': 1.6, 'garden': 2.6, 'step': 0, 'pier': 0, 'honmaru': 0, 'torii': 2.4, 'boat': 4.2, 'tenshu': 13, 'mon': 5.2, 'yagura': 4.5, 'person': .7, 'arch': 0, 'den': 5.5, 'adit': 5, 'bones': 1.0, 'hide': 1.3, 'saltpile': 1.2, 'kiln': 3.4, 'beelog': 1.3, 'makiwara': .7, 'katana': 1.0, 'wreck': 8.0, 'cairn': .8, 'mossrock': 1.7, 'signpost': .6, 'woodpile': 1.4, 'cart': 1.5, 'stump': .8, 'snag': .8, 'log': 1.8, 'crate': .8, 'barrel': .6, 'sacks': .9, 'maple': 1.6, 'campfire': 1.7, 'board': 1.5}
busy = [(-q_[1], q_[2], SIZE.get(q_[0], 1.0)) for q_ in props if SIZE.get(q_[0], 1.0) > 0]
def road_at(e, n): return min(((float(d.min()), p[int(d.argmin())]) for p, d in ((p, np.hypot(p[:, 0] - e, p[:, 1] - n)) for p, _ in allow)), key=lambda q: q[0])
def spot(kind, e, n, off=0.0, move=9.0):                               # 離 (e, n) 最近、放得下的地方。off 是離路邊至少幾公尺
    r = SIZE[kind]
    for d in np.arange(0, move + .1, .75):
        for a_ in np.arange(0, 2 * math.pi, .75 / max(d, .75)) if d else (0,):
            x, y = e + math.cos(a_) * d, n + math.sin(a_) * d; u, w = float(at(ku, x, y)), float(at(kw, x, y))
            if at(slope, x, y) < .42 and at(shore, x, y) > 5 and at(bank, x, y) > 3.2 + r and at(h, x, y) > max(.5, at(water, x, y)) and road_at(x, y)[0] > 1.5 + r + off \
               and not (abs(u) < 27 and abs(w) < 23) and not (abs(u) < 4.2 + r and 15 < w < 50) and all(math.hypot(x - o[0], y - o[1]) > o[2] + r for o in busy): busy.append((x, y, r)); return x, y
    print('  擺不下：', kind, round(e), round(n)); return None
def add(kind, c, a_, d, face='c', move=9.0, off=0.0):                  # 地點、方位角、離中心多遠；face：c 朝中心、r 朝路、數字是方位角
    o = next(p for p in PLACES if p[0] == c); a_ = math.radians(a_); q_ = spot(kind, o[2] + math.sin(a_) * d, o[3] + math.cos(a_) * d, off, move)
    if q_ is None: return None
    t_ = (o[2] - q_[0], o[3] - q_[1]) if face == 'c' else road_at(*q_)[1] - np.array(q_) if face == 'r' else (math.sin(math.radians(face)), math.cos(math.radians(face)))
    if kind not in ('person', 'maple'): prop(kind, *q_, *t_)
    return *q_, *t_
def along(c0, c1, step, kinds, gap=1.0, sides=(-1, 1)):                # 沿著主線兩旁一對一對擺：從離 c0 最近的點到離 c1 最近的點
    i, j = sorted(int(np.argmin(np.hypot(main_[:, 0] - q[0], main_[:, 1] - q[1]))) for q in (c0, c1))
    for m, k in enumerate(range(i, j, step)):
        t_ = main_[min(k + 1, len(main_) - 1)] - main_[max(k - 1, 0)]; t_ = t_ / np.hypot(*t_); nn = np.array([-t_[1], t_[0]])
        for s_ in sides: kd = kinds[m % len(kinds)]; q_ = spot(kd, *(main_[k] + nn * s_ * (1.7 + SIZE[kd] + gap)), move=1.6); q_ and prop(kd, *q_, *(-nn * s_ if kd not in ('nobori', 'nobori2') else t_))
for q_ in [q_ for q_ in props if q_[0] in ('minka', 'minka0') and math.hypot(q_[1] - 150, q_[2] - 285) < 45]:      # 農舍的竹籬：前面留門，兩側各一段
    ca, sa = math.cos(q_[3]), math.sin(q_[3])
    for u, w, t_ in ((-4.6, -8.4, 0), (4.6, -8.4, 0), (-6.9, -8.4, 0), (6.9, -8.4, 0), (-8.2, -7.1, 1), (8.2, -7.1, 1), (-8.2, -4.7, 1), (8.2, -4.7, 1)):
        e, n = -(q_[1] + ca * u + sa * w), q_[2] - sa * u + ca * w
        if road_at(e, n)[0] > 3.0 and at(slope, e, n) < .4 and at(bank, e, n) > 3 and all(math.hypot(e - o[0], n - o[1]) > o[2] + .4 for o in busy if o[2] != 6.2): prop('takegaki', e, n, *((math.sin(q_[3]), -math.cos(q_[3])) if not t_ else (math.cos(q_[3]), math.sin(q_[3]))))
busy += [(-q_[1], q_[2], 1.0) for q_ in props if q_[0] == 'takegaki']
# 營火：有人住的地方才有，[地點, 位置, 面向]。野外沒有現成的，玩家要自己做紮營組、自己搭
fires = []; spots = []
def fire(c, a_, d):
    q_ = spot('campfire', *(np.array(next(p for p in PLACES if p[0] == c)[2:4]) + np.array([math.sin(math.radians(a_)), math.cos(math.radians(a_))]) * d)); o = next(p for p in PLACES if p[0] == c)
    fires.append([c, *xz_(*q_), round(math.atan2(-(o[2] - q_[0]), o[3] - q_[1]), 3)])
busy.append((-153, 287, 1.7)); fires.append(['home', 153, 287, 3.14])
for q_ in (('castle', 305, 10), ('port', 350, 8), ('tea', 200, 8), ('hut', 250, 4), ('salt', 250, 9), ('light', 200, 8)): fire(*q_)
def front(q_, d): return xz_(q_[0] + q_[2] / math.hypot(*q_[2:]) * d, q_[1] + q_[3] / math.hypot(*q_[2:]) * d)
for c, a_, d in (('home', 330, 12), ('castle', 55, 12), ('port', 60, 11)): spots.append(['board', *front(add('board', c, a_, d), 1.3)])      # 公告欄
spots.append(['pack', *front(add('yatai', 'home', 120, 12), 1.9)])                                                                          # 補給處：村裡一攤，城裡和港口用現成的攤位
posts = []                                                             # 驛站：[地點, 站的位置, 到站之後面向哪裡]。有人住的地方才有，走到了才能搭
for c, a_, d in (('home', 165, 15), ('tea', 255, 10), ('castle', 195, 17), ('port', 15, 17), ('hut', 130, 9), ('salt', 45, 24), ('light', 320, 12)): q_ = add('eki', c, a_, d, 'r', 14); posts.append([c, *front(q_, 1.9), round(math.atan2(-q_[2], q_[3]), 3)])
for a_ in ((270, 57), (300, 60), (322, 52), (250, 58), (285, 72)): add('hasa', 'home', *a_, face=200, move=16)
for a_ in ((292, 66), (262, 66), (316, 62)): add('scarecrow', 'home', *a_, face='c', move=16)
for a_ in ((62, 14, 'tub'), (112, 20, 'tub'), (330, 14, 'taru'), (200, 14, 'bench'), (30, 15, 'bench')): add(a_[2], 'home', a_[0], a_[1])
along((-138, 262), (-118, 225), 7, ['chochin', 'jizo']); along((-150, 285), (-140, 266), 5, ['chochin'], 2.2)
for a_ in ((20, 7, 'parasol'), (290, 8, 'parasol'), (45, 8, 'bench'), (270, 9, 'bench'), (0, 7, 'bench'), (160, 9, 'jizo'), (168, 10, 'jizo'), (90, 9, 'chochin'), (210, 9, 'chochin')): add(a_[2], 'tea', a_[0], a_[1], 'r')
along((-20, 84), (24, 40), 6, ['nobori2', 'chochin'])
for a_ in ((196, 24, 'bench'), (212, 26, 'jizo'), (206, 28, 'jizo'), (222, 24, 'chochin'), (180, 26, 'hokora')): add(a_[2], 'fall', a_[0], a_[1])
for a_ in ((106, 12, 'yatai'), (132, 12, 'yatai2'), (254, 11.5, 'yatai2'), (228, 12, 'yatai'), (78, 12, 'yatai'), (44, 13, 'parasol'), (52, 11, 'bench'), (36, 11, 'bench'), (14, 16, 'taru'), (262, 15, 'taru'), (68, 15, 'tub'), (142, 15, 'tub'), (240, 14, 'tub'), (200, 17, 'taru'), (90, 14.5, 'taru')): add(a_[2], 'castle', a_[0], a_[1])
along((-60, -160), (-92, -196), 5, ['chochin', 'nobori'], 1.6)
for w in (24, 31, 38): [prop('nobori' if w != 31 else 'chochin', *loc(s_ * 3.6, w), *KF) for s_ in (-1, 1)]
for a_ in ((40, 14, 'chozuya'), (300, 12, 'hokora'), (75, 13, 'jizo'), (82, 13, 'jizo'), (68, 13, 'jizo'), (330, 9, 'bench')): add(a_[2], 'shrine', a_[0], a_[1])
for a_ in ((20, 12, 'yatai2'), (346, 12.5, 'yatai2'), (120, 22, 'fishrack'), (132, 23, 'fishrack'), (105, 24, 'fishrack'), (222, 23, 'net'), (238, 24, 'net'), (32, 13, 'tub'), (8, 13, 'tub'), (356, 14, 'tub'), (62, 14, 'taru'), (282, 14, 'bench'), (84, 15, 'crate'), (88, 16, 'barrel'), (246, 15, 'sacks'), (100, 14, 'tub'), (140, 20, 'tub')): add(a_[2], 'port', a_[0], a_[1])
along((-34, -312), (2, -342), 5, ['chochin', 'nobori2'], 1.4)
for c in ('castle', 'port'):
    o = next(p for p in PLACES if p[0] == c); q_ = min((p for p in props if p[0] in ('yatai', 'yatai2')), key=lambda p: math.hypot(-p[1] - o[2], p[2] - o[3]) + (0 if p[0] == 'yatai' else 3)); spots.append(['pack', *front((-q_[1], q_[2], math.sin(q_[3]), -math.cos(q_[3])), 1.9)])
# 支線的地點
def rise(c, r):                                                       # 地勢往哪個方位升得最高，又不壓到路
    o = next(p for p in PLACES if p[0] == c); l = [(float(at(h, o[2] + math.sin(math.radians(a_)) * (r + 4), o[3] + math.cos(math.radians(a_)) * (r + 4))), a_) for a_ in range(0, 360, 5) if road_at(o[2] + math.sin(math.radians(a_)) * r, o[3] + math.cos(math.radians(a_)) * r)[0] > 7]; return max(l)[1]
def lean(kind, c, r, a_=None):                                         # 靠著山壁擺，正面朝中心
    a_ = rise(c, r) if a_ is None else a_; o = next(p for p in PLACES if p[0] == c); e, n = o[2] + math.sin(math.radians(a_)) * r, o[3] + math.cos(math.radians(a_)) * r; f_ = (o[2] - e, o[3] - n)
    prop(kind, e, n, *f_, y=at(h, e + f_[0] / r * 2, n + f_[1] / r * 2)); busy.append((e, n, SIZE[kind])); return a_
for a_ in ((60, 7, 'jizo'), (68, 8, 'jizo'), (150, 8, 'bench'), (250, 8, 'cairn'), (300, 9, 'cairn'), (110, 9, 'cairn')): add(a_[2], 'peak', a_[0], a_[1])
for a_ in ((70, 9, 'hide'), (330, 9, 'hide'), (200, 9, 'stump'), (150, 9, 'barrel'), (270, 7, 'bench')): add(a_[2], 'hut', a_[0], a_[1])
for a_ in ((20, 7, 'bench'), (330, 7, 'barrel'), (250, 9, 'tub'), (30, 9, 'signpost')): add(a_[2], 'light', a_[0], a_[1])
for a_ in ((60, 10, 'signpost'), (200, 9, 'bones'), (300, 12, 'log'), (100, 14, 'log')): add(a_[2], 'boar', a_[0], a_[1])
lean('den', 'wolf', 15)
for a_ in ((120, 8, 'bones'), (30, 9, 'bones'), (200, 16, 'snag'), (330, 9, 'cairn')): add(a_[2], 'wolf', a_[0], a_[1])
lean('den', 'bear', 15)
for a_ in ((90, 7, 'bones'), (200, 9, 'bones'), (160, 12, 'log'), (270, 11, 'log')): add(a_[2], 'bear', a_[0], a_[1])
for a_ in ((0, 4, 'mossrock'), (120, 8, 'mossrock'), (200, 7, 'mossrock'), (280, 11, 'mossrock'), (60, 12, 'mossrock'), (320, 8, 'log')): add(a_[2], 'moss', a_[0], a_[1])
for a_ in ((60, 26, 'kiln'), (105, 27, 'kiln'), (20, 16, 'saltpile'), (50, 12, 'saltpile'), (100, 12, 'saltpile'), (150, 16, 'saltpile'), (200, 13, 'saltpile'), (260, 14, 'saltpile'), (310, 17, 'saltpile'), (80, 20, 'tub'), (130, 21, 'woodpile'), (40, 24, 'woodpile')): add(a_[2], 'salt', a_[0], a_[1])
k_ = rise('bee', 11)
for a_ in ((k_, 11, 'beelog'), (k_ + 28, 11, 'beelog'), (k_ - 28, 11, 'beelog'), (k_ + 55, 11, 'beelog'), (k_ + 180, 8, 'bench'), (k_ + 100, 9, 'tub')): add(a_[2], 'bee', a_[0], a_[1])
for a_ in ((90, 9, 'makiwara'), (105, 10, 'makiwara'), (75, 10, 'makiwara'), (0, 7, 'katana'), (270, 10, 'bench'), (240, 11, 'stump')): add(a_[2], 'dojo', a_[0], a_[1])
prop('wreck', -266, -275, .87, .5); busy.append((-266, -275, 8.0)); [add(a_[2], 'wreck', a_[0], a_[1]) for a_ in ((110, 11, 'crate'), (95, 14, 'barrel'), (80, 10, 'sacks'), (275, 12, 'crate'), (285, 14, 'barrel'))]
for a_ in ((60, 6, 'jizo'), (72, 6.5, 'jizo'), (290, 7, 'bench'), (120, 7, 'chochin'), (240, 7, 'chochin')): add(a_[2], 'small', a_[0], a_[1])
k_ = lean('adit', 'mine', 14, 170)
for a_ in ((k_ + 40, 9, 'cart'), (k_ - 45, 9, 'woodpile'), (k_ + 70, 9, 'crate'), (k_ - 80, 9, 'signpost'), (k_ + 100, 9, 'barrel')): add(a_[2], 'mine', a_[0], a_[1])
prop('arch', 386, -164, -1, -.1, y=-.4)                               # 石拱站在灣口的淺水裡，從灘上看出去是一道門
# 村民：[模型, 地點, 方位角, 多遠, 面向（同上）, 名字, 台詞, 走去哪裡（方位角、多遠，沒有就站著）, 大小]。台詞暫定，之後由作者改
FOLK = [('n_', 'home', 200, 9, 'c', '村長', '要下山就沿著這條路一直往南。過了茶屋，就聽得到大瀑布。'), ('s_', 'home', 60, 8.6, 60, '農婦', '井水是從霧峰滲下來的，再熱的天都冰手。'),
        ('r_', 'home', 280, 50, 'c', '農夫', '稻子收得差不多了。野豬晚上會來翻田，得有人看著。', (300, 46)), ('r_', 'home', 320, 44, 200, '農夫', '霧從峰頂壓下來的時候，別往高處走。'),
        ('j_', 'home', 100, 13, 'c', '小孩', '田裡的稻草人是我綁的！', (160, 13), .74), ('s_', 'home', 20, 30, 'c', '農婦', '隔壁那間空著。屋主前陣子搭船走了，鑰匙還寄在我這裡。'),
        ('y_', 'home', 300, 6.8, 'c', '阿楓', '我跟獵師學了三年弓。要出門的話，公告欄那裡可以找我一起走。'),
        ('n_', 'home', 122, 14.6, 'c', '雜貨商', '出遠門先看看背包。進了山裡，可沒有店。'),
        ('j_', 'tea', 345, 5.5, 'r', '茶屋老闆娘', '歇一下再走吧。再往南，水聲會越來越大。'), ('r_', 'tea', 30, 8, 'r', '旅人', '我從漁港一路走上來，參道的鳥居數到一半就忘了。'),
        ('i_', 'fall', 190, 24, 0, '巫女', '潭邊的石頭一年到頭都是濕的，走路當心。'), ('n_', 'fall', 205, 30, 20, '旅人', '走了三天路，就是為了看這一眼。'),
        ('n_', 'castle', 106, 14.6, 'c', '攤商', '今年的柿子特別甜，挑兩顆回去吧。'), ('j_', 'castle', 240, 11, 'c', '町家女子', '晚上燈籠全點起來，從參道上就看得到。', (300, 12)), ('n_', 'castle', 35, 18, 'c', '客棧老闆', '魚是清晨才從漁港挑上來的，晚飯有口福了。'),
        ('u_', 'castle', 180, 14, 'c', '城兵', '城下町不准拔刀。野外我們管不著，自己當心。', (90, 9)), ('s_', 'castle', 132, 9.6, 132, '農婦', '這攤的魚乾是漁港來的，耐放，帶在路上正好。'), ('j_', 'castle', 60, 13, 200, '小孩', '我長大要去守天守！', (20, 9), .74),
        ('i_', 'shrine', 20, 9, 'r', '巫女', '鳥居正中間是留給神明走的，我們靠邊走。', (340, 10)), ('s_', 'shrine', 78, 10, 78, '農婦', '求個平安。家裡的人出海還沒回來。'),
        ('g_', 'port', 230, 20, 230, '漁夫', '浪頭發白就別出海。這幾天都是白的。'), ('g_', 'port', 118, 19, 118, '漁夫', '魚要吊起來吹海風，曬三天剛好。'), ('s_', 'port', 20, 14.6, 'c', '魚販', '剛上岸的竹筴魚，鱗都還亮著！'),
        ('n_', 'port', 190, 12, 180, '船主', '往月煌的船還在等風。上一趟載了個白頭髮的年輕人，後來就沒他的消息了。'), ('g_', 'port', 330, 10, 'c', '漁夫', '搬完這一趟就能歇了。', (170, 14)), ('g_', 'port', 80, 14, 'c', '小孩', '燈塔在那邊！晚上會亮！', (30, 9), .74),
        ('r_', 'peak', 180, 6, 'c', '山裡的老人', '霧散的時候，整座島都在腳下。今天算你運氣好。'), ('r_', 'hut', 240, 6.5, 'c', '獵師', '狼走山脊，熊睡岩棚。往東邊去，別空著手。'), ('n_', 'light', 90, 7, 200, '燈塔守', '起霧那幾天，我整晚不敢睡。燈一滅，就會有船撞上來。'),
        ('s_', 'salt', 90, 16, 'c', '鹽女', '太陽大的日子最好。海水曬乾了，剩下的都是錢。', (180, 9)), ('g_', 'salt', 75, 22, 'c', '鹽工', '灶火不能斷，濃鹵要熬上一整晚。'), ('r_', 'bee', 0, 6, 'c', '養蜂人', '動作放慢，蜂就不會理你。秋天這一批蜜最濃。'),
        ('s_', 'moss', 60, 7, 'c', '採藥婦', '水苔要挑背陰的石頭採。曬乾了墊在傷口上，比布還吸血水。'), ('g_', 'wreck', 60, 5, 200, '漁夫', '船名都被海水磨掉了。看這釘法，不是月霞的船。'),
        ('s_', 'small', 100, 5, 'c', '老婆婆', '要出遠門的人，都會先來這裡拜一拜。'), ('g_', 'mine', 200, 6, 'c', '老礦工', '鐵脈挖空就封起來了。那塊板子上的裂痕……是從裡面撞的。')]
folk = []
for m, c, a_, d, f_, nm, say, *more in FOLK:
    q_ = add('person', c, a_, d, f_, 6, -1.6)
    if q_ is None: continue
    go = add('person', c, *more[0], 'c', 6, -1.6) if more else None
    folk.append([m, *xz_(q_[0], q_[1]), round(math.atan2(-q_[2], q_[3]), 3), nm, say, xz_(go[0], go[1]) if go else None, more[1] if len(more) > 1 else 1.0])
for w, s_, say in ((47.5, -1, '天守不能上去，本丸裡走走倒是可以。'), (47.5, 1, '夜裡從這裡看得到燈塔，就在東南邊的海角。')): e, n = loc(s_ * 4.4, w); folk.append(['u_', *xz_(e, n), round(math.atan2(-KF[0], KF[1]), 3), '城兵', say, None, 1.0])
e, n = 6, next(v for v in np.arange(-352, -460, -.5) if at(h, 6, v) < 1.25) - 22; folk.append(['g_', *xz_(e, n), math.pi, '漁夫', '碼頭盡頭風大，站穩一點。', None, 1.0]); spots.append(['boat', *xz_(6, n + 12)])      # 搭船的地方在碼頭中段

# ---------- 草木：每一筆 [種類, 東, 北, 大小, 高矮, 明暗] ----------
KINDS = ['spruceA', 'spruceB', 'spruceC', 'maple', 'bamboo', 'rock1', 'rock2', 'rock3', 'fern', 'bush', 'snag', 'stump', 'log']
things = []; used = {}
def free(e, n, d):
    k = (int(e // 4), int(n // 4)); r = int(d // 4) + 1
    return all(math.hypot(e - o[0], n - o[1]) >= max(d, o[2]) * .5 + o[2] * 0 + d * .5 for i in range(-r, r + 1) for j in range(-r, r + 1) for o in used.get((k[0] + i, k[1] + j), ()))
def put(kind, e, n, s, sy=1.0, gap=0.0):
    if gap > 0: used.setdefault((int(e // 4), int(n // 4)), []).append((e, n, gap))
    things.append((KINDS.index(kind), e, n, s, sy, rng.uniform(0, 2 * math.pi)))
wood = noise(9, 4, 61) + .44; mk = noise(14, 3, 62)
wood = np.where(bamboo > .2, 1, wood) - 1.3 * pad - .5 * blob(-150, 330, 90, 50) - .4 * blob(5, -330, 110, 60) - .7 * blob(-264, -268, 34, 24) - .8 * blob(300, -388, 46, 30) - .9 * blob(376, -166, 24, 22)      # 村子、漁港疏一點；沙灘上的貨船、海蝕洞與燈塔朝海那邊不長樹
clear = np.zeros((N, N), bool)
for c, _, e, n, r, _ in PLACES: clear |= np.hypot(E - e, NO - n) < (r * 1.08 + 1 if r else 9)
for q_ in props:
    if q_[0] not in ('step', 'toro', 'honmaru'): clear |= np.hypot(X - q_[1], Z - q_[2]) < {'minka': 7.5, 'minka0': 7.5, 'machiya': 6.5, 'shop': 6.5, 'inn': 8.5, 'jizo': 1.2, 'chochin': 1.2, 'nobori': 1.2, 'nobori2': 1.2, 'takegaki': 1.6, 'tub': 1.4}.get(q_[0], 3.5)
clear |= (keep < 12) | (np.abs(ku) < 8) & (kw > 0) & (kw < 52)
F = dict(h=h, slope=slope, road=road, bank=bank, wood=wood, mk=mk, shore=shore, bamboo=bamboo, red=red, clear=clear * 1.0, pad=pad)
EYES = [(-62, -262, 74, -101, .35), (-62, -262, -122, -138, .30), (-28, -146, 74, -101, .25), (14, -122, 74, -101, .10), (40, -120, 74, -101, .04), (68, -142, 74, -101, .02)]      # 站在哪裡、要看到什麼、露出多高以上的部分（比例）
for c, l in (('castle', ((40, 32), (150, 27), (190, 21), (288, 33), (100, 30), (240, 30), (8, 38))), ('home', ((130, 30), (70, 26), (215, 30), (330, 32))), ('port', ((350, 32), (15, 32), (90, 34), (278, 34))), ('tea', ((40, 11), (320, 14)))):      # 房子之間的楓樹
    for a_, d in l:
        q_ = add('maple', c, a_, d); q_ and put('maple', q_[0], q_[1], rng.uniform(.85, 1.1), 1.0, 3.0)
def sight(e, n, top):
    """這棵樹會不會擋住從參道看城和瀑布的視線"""
    for e0, n0, e1, n1, k in EYES:
        d = np.array([e1 - e0, n1 - n0], float); L = np.hypot(*d); d /= L; t = (e - e0) * d[0] + (n - n0) * d[1]; w = abs((e - e0) * d[1] - (n - n0) * d[0])
        if 2 < t < L + 4 and w < 3 + t * .075:
            y0 = at(h, e0, n0) + 1.6; y1 = at(h, e1, n1 - (5 if e1 == 74 else 0)) + (FALL[2] if e1 == 74 else 22) * k
            if at(h, e, n) + top > y0 + (y1 - y0) * t / L: return True
    return False
def scan(step):
    """灑一輪候選點，一次把每張圖在那裡的值查好"""
    c = np.arange(-HALF + 4, HALF - 4, step); e, n = [v.ravel() + rng.uniform(-.46, .46, v.size) * step for v in np.meshgrid(c, c)]
    m = at(shore, e, n) > 3; e, n = e[m], n[m]; o = rng.permutation(len(e)); e, n = e[o], n[o]
    v = {k: at(f, e, n) for k, f in F.items()}
    return e, n, [dict(zip(v, r)) for r in zip(*v.values())]
for e, n, v in zip(*scan(4.4)):
    if v['road'] > -2.4 or v['bank'] < 4.6 or v['clear'] > .05 or v['slope'] > .95 or v['pad'] > .1: continue
    if v['bamboo'] > .45:
        if free(e, n, 3.0): put('bamboo', e, n, rng.uniform(.85, 1.2), gap=3.0)
        continue
    if rng.random() > .92 * float(ss(-.12, .28, v['wood'])) * float(ss(88, 60, v['h'])) or not free(e, n, 4.6): continue
    u = rng.random(); coast = float(ss(70, 25, v['shore'])); high = float(ss(28, 52, v['h']))
    if u < coast * .85: kd = 'spruceC'
    elif rng.random() < float(ss(.45, .95, v['red'])) * .72 * (1 - high): kd = 'maple'
    else: kd = 'spruceB' if rng.random() < .26 + .4 * high else ('spruceC' if rng.random() < .22 else 'spruceA')
    sz = rng.uniform(.84, 1.28) * (.82 if kd == 'maple' else 1)
    if sight(e, n, sz * {'spruceA': 16, 'spruceB': 9, 'spruceC': 14.5, 'maple': 11}[kd]): continue
    put(kd, e, n, sz, gap=4.6)
for e, n, v in zip(*scan(9.0)):                                       # 石頭：坡上、溪邊、海邊多一點
    if v['road'] > -2.6 or v['clear'] > .05 or v['pad'] > .1 or v['slope'] > 1.4: continue
    r = .10 + .30 * float(ss(.4, .9, v['slope'])) + .5 * float(ss(9, 4, v['bank'])) + .22 * float(ss(30, 8, v['shore'])) + .25 * float(ss(60, 80, v['h']))
    if rng.random() > r or v['bank'] < 2.4: continue
    big = rng.random() < .34 and v['bank'] > 5.2
    if big and free(e, n, 4): put('rock2', e, n, rng.uniform(.8, 1.5), rng.uniform(.8, 1.2), 4)
    elif free(e, n, 2.4): put('rock1' if rng.random() < .55 else 'rock3', e, n, rng.uniform(.8, 1.5), gap=2.4 if rng.random() < .5 else 0)
for e, n, v in zip(*scan(4.6)):                                       # 蕨、灌木、枯木
    if v['road'] > -1.4 or v['bank'] < 3.4 or v['clear'] > .5 or v['pad'] > .2 or v['slope'] > 1.0 or v['shore'] < 18 or v['h'] > 74: continue
    u = rng.random(); w = float(ss(-.2, .3, v['wood']))
    if u < .20 + .16 * w: put('fern', e, n, rng.uniform(.8, 1.5))
    elif u < .47: put('bush', e, n, rng.uniform(.9, 1.7)) if v['bamboo'] < .4 else None
    elif u < .484 and w > .4 and free(e, n, 3): put(str(rng.choice(['snag', 'stump', 'log'])), e, n, rng.uniform(.9, 1.2), gap=3)

for p, _ in allow:                                                    # 路旁隔一段就有倒木、枯木、樹樁：玩家撿樹枝和松脂的地方
    for k in range(14, len(p) - 4, 16):
        d = p[k + 2] - p[k - 2]; d = d / np.hypot(*d); s_ = 1 if rng.random() < .5 else -1
        for g_ in (5, 6.5, 8, 10, -5, -7, -9):
            e, n = p[k] + np.array([-d[1], d[0]]) * s_ * g_
            if at(clear, e, n) < .05 and at(slope, e, n) < .55 and at(bank, e, n) > 4.6 and at(shore, e, n) > 12 and at(pad, e, n) < .1 and at(road, e, n) < -2.4 and free(e, n, 2.6): put(('log', 'stump', 'snag')[k // 16 % 3], e, n, rng.uniform(.9, 1.15), gap=2.6); break

# ---------- 魔物：聚在巢穴附近，路上只有零星幾隻 ----------
foes = []
def pack(kind, e, n, r, c):
    for _ in range(200):
        if c <= 0: return
        a0, d = rng.uniform(0, 2 * math.pi), r * math.sqrt(rng.random()); x, y = e + math.cos(a0) * d, n + math.sin(a0) * d
        if at(slope, x, y) < .6 and at(shore, x, y) > 12 and at(bank, x, y) > 5 and all(math.hypot(x + f[1], y - f[2]) > 4 for f in foes) and math.hypot(x + 150, y - 285) > 75:
            foes.append([kind, round(-x, 1), round(y, 1)]); c -= 1
for q_ in (('boar', -322, 192, 34, 6), ('wolf', 352, 118, 22, 6), ('boar', 180, 292, 18, 2), ('wolf', 290, -190, 20, 3), ('boar', -70, 130, 18, 2), ('wolf', 130, -45, 20, 2),
           ('boar', -330, -170, 18, 2), ('wolf', -170, -278, 18, 2), ('boar', 200, -300, 20, 2), ('boar', 60, 350, 18, 2), ('wolf', 40, 0, 16, 2), ('boar', -300, 40, 18, 2)): pack(*q_)

# ---------- 寫檔 ----------
T = np.array(things); y = at(h, T[:, 1], T[:, 2]) - .06; tx = np.floor((-T[:, 1] + HALF) / TILE).astype(int); tz = np.floor((T[:, 2] + HALF) / TILE).astype(int)
o = np.lexsort((T[:, 0], tx * 1000 + tz)); T, y, tx, tz = T[o], y[o], tx[o], tz[o]; c, sn = np.cos(T[:, 5]) * T[:, 3], np.sin(T[:, 5]) * T[:, 3]; z0 = np.zeros(len(T))
g = rng.uniform(.86, 1.1, len(T)); col = [g * rng.uniform(.92, 1.06, len(T)), g, g * rng.uniform(.9, 1.05, len(T)), z0 + 1]
buf = np.stack([c, z0, sn, -T[:, 1], z0, T[:, 3] * T[:, 4], z0, y, -sn, z0, c, T[:, 2]] + col, 1).astype('<f4')
buf[:, [0, 2, 5, 8, 10, 12, 13, 14]] = np.round(buf[:, [0, 2, 5, 8, 10, 12, 13, 14]] * 256) / 256; buf[:, [3, 7, 11]] = np.round(buf[:, [3, 7, 11]] * 64) / 64
key = np.stack([tx, tz, T[:, 0].astype(int)], 1); cut = np.r_[0, np.nonzero(np.any(np.diff(key, axis=0), axis=1))[0] + 1, len(T)]
runs = np.array([[*key[i], i, j - i] for i, j in zip(cut[:-1], cut[1:])], '<i4')
B = lambda v: np.clip(np.round(v), 0, 255).astype(np.uint8)
face = np.stack([B((road + 4) / 6.4 * 255), B(sand * 255), B(red * 200), B(np.maximum(pad * 120, (salt > .5) * 255))], -1)
hx, hz = np.gradient(h, CELL); nl = np.sqrt(hx * hx + hz * hz + 1); dens = np.zeros((N, N)); tr = T[T[:, 0] < 5]      # 法線的 x、z；離海岸幾公尺；樹有多密
np.add.at(dens, (np.round((-tr[:, 1] + HALF) / CELL).astype(int), np.round((tr[:, 2] + HALF) / CELL).astype(int)), 1.0)
kr = np.exp(-(np.arange(-5, 6) / 2.6) ** 2); dens = np.apply_along_axis(lambda v: np.convolve(v, kr, 'same'), 0, dens); dens = np.apply_along_axis(lambda v: np.convolve(v, kr, 'same'), 1, dens)
form = np.stack([B((-hx / nl * .5 + .5) * 255), B((-hz / nl * .5 + .5) * 255), B((shore + 48) / 64 * 255), B(np.clip(dens / 1.6, 0, 1) * 255)], -1)
os.makedirs(ROOT + '/assets/data', exist_ok=True)
with open(ROOT + '/assets/data/tsukika.bin', 'wb') as f:
    f.write(b'LND1' + struct.pack('<5i', N, CELL, HALF, TILE, len(T)))
    for a_ in ((np.round(h * 64) / 64).astype('<f4'), (np.round(water * 64) / 64).astype('<f4'), face.transpose(1, 0, 2), form.transpose(1, 0, 2), buf, runs):      # 地表圖的橫向是 x、直向是 z
        raw = a_.tobytes(); z = zlib.compress(raw, 9); f.write(struct.pack('<2i', len(raw), len(z)) + z)
xz = lambda e, n: [round(-e, 2), round(n, 2)]
json.dump({'kinds': KINDS, 'places': [[c, nm] + xz(e, n) + [r] for c, nm, e, n, _, r in PLACES], 'streams': streams, 'bridges': bridges, 'props': props, 'decks': decks, 'roads': [[xz(*q) for q in np.vstack([p[::4], p[-1:]])] for p, _ in allow], 'fall': xz(FALL[0], FALL[1]) + [FALL[2]], 'foes': foes, 'folk': folk, 'fires': fires, 'spots': spots, 'posts': posts},
          open(ROOT + '/assets/data/tsukika.json', 'w'), ensure_ascii=False, separators=(',', ':'))
print('陸地 %.3f 平方公里，最高 %.0f 公尺，草木 %d（樹 %d），橋 %d，魔物 %d，檔案 %.0f KB' % ((shore > 0).mean() * (HALF * 2 / 1000) ** 2, h.max(), len(T), (T[:, 0] < 5).sum(), len(bridges), len(foes), os.path.getsize(ROOT + '/assets/data/tsukika.bin') / 1024))
for c, nm, e, n, *_ in PLACES: print('  %s 高 %.1f 坡 %.2f' % (nm, at(h, e, n), at(slope, e, n)), end='')
for e0, n0, e1, n1, k in EYES:
    t = np.linspace(.02, .97, 90); y = at(h, e0 + (e1 - e0) * t, n0 + (n1 - n0) * t); y0 = at(h, e0, n0) + 1.6; y1 = at(h, e1, n1 - (5 if e1 == 74 else 0)); H_ = FALL[2] if e1 == 74 else 22
    print('\n  從(%d,%d)看(%d,%d)：地形擋掉下面 %.0f%%' % (e0, n0, e1, n1, 100 * max(0, (((y - y0) / t + y0 - y1) / H_).max())), end='')
print('\n主線最陡 %.2f' % max(abs(np.diff(v)).max() / 2 for _, v in allow[:1]), '支線最陡', [round(float(abs(np.diff(v)).max() / 2), 2) for _, v in allow[1:]])
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import chart
M_ = 28; cut_ = slice(M_, N - M_)                                      # 地圖頁的底圖：四周的海裁掉一點，正中央 1040 公尺見方（isle.gd 的 chart_half）
chart.paint(ROOT + '/assets/maps/%s.webp' % 'tsukika', h[::-1][cut_, cut_], (shore[::-1][cut_, cut_] < 0) * 1.0, ((water > .01) & (h < water))[::-1][cut_, cut_] * 1.0, road[::-1][cut_, cut_], None, CELL,
            [(t[1], t[2], KINDS[int(t[0])]) for t in T[T[:, 0] < 5][::4]], [(-q_[1], q_[2], {'tenshu': 13, 'mon': 5, 'yagura': 5, 'todai': 6}.get(q_[0], 7)) for q_ in props if q_[0] in ('minka', 'minka0', 'machiya', 'shop', 'inn', 'tenshu', 'yagura', 'mon', 'hokora', 'todai')])
if len(sys.argv) > 1:
    from PIL import Image
    n_ = np.stack([-gx, np.ones_like(h), -gz], -1); n_ /= np.linalg.norm(n_, axis=-1, keepdims=True); lum = np.clip(n_ @ np.array([.62, .62, .48]), 0, 1)
    c_ = lambda s_: np.array([int(s_[i:i + 2], 16) for i in (0, 2, 4)], float); im = np.zeros((N, N, 3)) + c_('74794a')
    for m, k in ((ss(.3, .9, red), 'a0633a'), (ss(.8, 1.2, slope), '8a8590'), (sand, 'd2bd90'), (pad, 'c0a552'), (salt, 'dddddd'), (ss(-.2, .3, road), 'efdcae'), ((h < 0) * 1.0, '3f7f8c'), ((h < -1.6) * 1.0, '274a62'), (((water > .01) & (h < water)) * 1.0, '3a78a0')): im += (c_(k) - im) * m[..., None]
    im = im * (.45 + .75 * lum[..., None]); P = {0: (40, 74, 58), 1: (30, 62, 54), 2: (62, 84, 48), 3: (176, 60, 40), 4: (120, 160, 60)}
    im = np.repeat(np.repeat(im[::-1].transpose(1, 0, 2)[::-1], 2, 0), 2, 1)
    for t in T[T[:, 0] < 5]: r_, c0 = int((HALF - t[2]) / CELL * 2), int((t[1] + HALF) / CELL * 2); im[r_ - 1:r_ + 2, c0 - 1:c0 + 2] = P[int(t[0])]
    Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).save(sys.argv[1])
