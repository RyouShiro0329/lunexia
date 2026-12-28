# 厚塗寫實的小東西：鐵件、布、鳶尾花、爬藤、垂藤、樹根、根草、發光菇、結晶、簷口的稻草。圖上的位置照像素版（assets/tex/）排，模型的貼圖座標才對得上
import math, sys
import numpy as np, cv2
from brush import SRC, OUT, LUM, lum, kuwa, sharp, blur, noise, leafset, Sheet, bleed, save
photo = lambda n, k='Diffuse', f=1: cv2.imread(f'{SRC}tex/{n}_{k}.jpg', f).astype(np.float32)
bgr = lambda *c: np.array(c[::-1], np.float32) * 255
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def ramp(k, cs):                                                   # 明暗 0～1 換成一串顏色
    x = np.linspace(0, 1, len(cs)); return np.dstack([np.interp(k, x, [c[2 - i] * 255 for c in cs]) for i in range(3)]).astype(np.float32)
def finish(n, c, a, r=4, soft=1.0):                                # 透空的圖：先把外面補滿再上筆觸，邊緣收圓
    c = bleed(c, a, 7); c = sharp(kuwa(c, r), 1.6, .9); save(n, c, np.clip((cv2.GaussianBlur(a, (0, 0), soft) - 128) * 1.7 + 134, 0, 255))
def stroke(P, W, w, h, S=4):
    """一條會變粗細的線：回傳（遮罩, 橫向 -1～1, 縱向 0～1）。P 是中心線、W 是每一點的半寬"""
    P = np.array(P, np.float32); t = np.linspace(0, 1, 40); u = np.linspace(0, 1, len(P)); x = np.interp(t, u, P[:, 0]); y = np.interp(t, u, P[:, 1]); q = np.interp(t, np.linspace(0, 1, len(W)), W); m = np.zeros((h, w), np.float32); X = np.zeros_like(m); Y = np.zeros_like(m); d0 = np.full_like(m, 1e9)
    x0, x1, y0, y1 = [int(v) for v in (max(0, (x - q).min() - 3), min(w, (x + q).max() + 4), max(0, (y - q).min() - 3), min(h, (y + q).max() + 4))]
    if x1 <= x0 or y1 <= y0: return m, X, Y
    gy, gx = np.mgrid[y0:y1, x0:x1].astype(np.float32); D, XX, YY = d0[y0:y1, x0:x1], X[y0:y1, x0:x1], Y[y0:y1, x0:x1]
    for i in range(39):
        ax, ay, bx, by = x[i], y[i], x[i + 1], y[i + 1]; dx, dy = bx - ax, by - ay; L = dx * dx + dy * dy + 1e-6; k = np.clip(((gx - ax) * dx + (gy - ay) * dy) / L, 0, 1); ex, ey = gx - ax - dx * k, gy - ay - dy * k; hw = q[i] + (q[i + 1] - q[i]) * k; d = np.hypot(ex, ey) - hw; s = d < D
        D[s] = d[s]; XX[s] = (np.sign(ex * dy - ey * dx) * np.hypot(ex, ey) / np.maximum(hw, .5))[s]; YY[s] = ((i + k) / 39)[s]
    m[y0:y1, x0:x1] = np.clip(.5 - D, 0, 1); return m, np.clip(X, -1, 1), Y
class Pic:
    def __init__(s, w, h): s.w, s.h = w, h; s.c = np.zeros((h, w, 3), np.float32); s.a = np.zeros((h, w), np.float32)
    def lay(s, m, c): s.c = s.c * (1 - m[..., None]) + c * m[..., None]; s.a = np.maximum(s.a, m * 255)
    def line(s, P, W, col): m, x, y = stroke(P, W, s.w, s.h); s.lay(m, col(x, y))

def iron():                                                        # 鐵板：四塊一組，壓邊、鉚釘、沿著接縫往下流的鏽
    r = np.random.default_rng(3); g = lum(photo('metal_plate_02'))[130:642, 500:1012]; rs = photo('rust_coarse_01')[200:712, 200:712]; f = lambda z: (lambda q, k: z * k + np.roll(z, (256, 256), (0, 1)) * (1 - k))(0, np.clip(np.minimum.outer(np.minimum(np.arange(512), np.arange(512)[::-1]), np.full(512, 999)) / 60, 0, 1).astype(np.float32) * np.clip(np.minimum(np.arange(512), np.arange(512)[::-1]) / 60, 0, 1)[None].astype(np.float32))
    g = f(g); g = (g - blur(g, 50)) / 90; rs = np.dstack([f(rs[..., i]) for i in range(3)]); y, x = np.mgrid[0:512, 0:512].astype(np.float32); sx, sy = np.abs((x + 128) % 256 - 128), np.abs((y + 128) % 256 - 128); e = np.minimum(sx, sy)
    n = noise(r, 512, 512, 26) * .6 + noise(r, 512, 512, 8) * .4; k = .21 + g * .5 + n * .02 - .16 * np.exp(-(e / 5) ** 2) + .09 * np.exp(-((e - 12) / 5) ** 2)
    c = ramp(np.clip(k * 1.6, 0, 1), [(.05, .055, .065), (.20, .215, .24), (.36, .38, .41), (.62, .63, .64)]); run = smooth(-.1, .9, n + .9 * np.exp(-(sy / 34) ** 2) - .35 + noise(r, 512, 512, 3) * .10); c = c * (1 - run[..., None] * .8) + rs * .86 * run[..., None] * .8
    for cx in (28, 228, 284, 484):
        for cy in (28, 228, 284, 484):
            d = np.hypot(x - cx, y - cy); q = np.clip(1 - d / 11, 0, 1); c *= (1 - .55 * np.exp(-((d - 11) / 4) ** 2))[..., None]; m = smooth(12, 9.5, d)[..., None]; lit = .30 + .34 * np.clip((-(x - cx) - (y - cy)) / 15, -1, 1) + .10 * q; c = c * (1 - m) + ramp(np.clip(lit, 0, 1), [(.07, .07, .08), (.30, .30, .31), (.66, .65, .62)]) * m
    c = cv2.resize(sharp(kuwa(c, 5), 2, .8), (256, 256), interpolation=cv2.INTER_AREA); save('iron', c * (62 / lum(c).mean()))
def cloth():                                                       # 麻布：顏色由著色器乘上去，這裡只有布紋與皺褶
    r = np.random.default_rng(5); c = lum(photo('hessian_230'))[:512, :512]; k = np.clip(np.minimum(np.arange(512), np.arange(512)[::-1]) / 40, 0, 1).astype(np.float32); m = np.minimum.outer(k, k); c = c * m + np.roll(c, (256, 256), (0, 1)) * (1 - m); c = (c - blur(c, 30)) / 60
    y, x = np.mgrid[0:512, 0:512] / 512 * 2 * np.pi; n = noise(r, 512, 512, 30); fold = np.sin(x * 2 + n * .9 + np.sin(y) * .6) * .6 + np.sin(x * 5 + n * 1.4) * .4; v = np.clip(.62 + .13 * c + .03 * fold, 0, 1)
    c = ramp(v, [(.30, .25, .20), (.62, .55, .45), (.86, .81, .70), (.97, .94, .86)]); c = cv2.resize(sharp(kuwa(c, 3), 1.6, .8), (256, 256), interpolation=cv2.INTER_AREA); save('cloth', c * (200 / lum(c).mean()))

def flower():                                                      # 鳶尾：劍一樣的葉子，三片下垂、三片往上的花瓣
    k = 16; W, H = 40 * k, 22 * k; r = np.random.default_rng(8); p = Pic(W, H); g = [(.05, .10, .06), (.13, .24, .11), (.27, .40, .17), (.48, .58, .27)]
    for i in range(46):
        x = r.choice([4, 7.5, 9, 18, 21, 23, 29, 33, 36.5]) * k + r.normal() * k * 1.1; L = r.uniform(.45, .82) * H; b = r.normal() * .20; z = i / 46
        p.line([(x, H + 6), (x + b * L * .25, H - L * .5), (x + b * L * .8 + r.normal() * 6, H - L)], [k * .34, k * .42, k * .30, k * .02], lambda X, Y: ramp(np.clip(.16 + .30 * z + .30 * Y + .16 * X * (1 if b < 0 else -1) - .10 * (np.abs(X) < .16), 0, 1), g))
    for x, y in ((3.2, 9.5), (7.5, 9.5), (14.6, 4.6), (20.4, 10.4), (26, 1.9), (24.6, 4.6)):
        x *= k; y = max(y, 3.0) * k; s = k * r.uniform(1.3, 1.55); hue = r.uniform(-.03, .04); p.line([(x + r.normal() * 14, H + 5), (x + 2, (y + H) / 2), (x, y)], [k * .16, k * .13], lambda X, Y: ramp(np.clip(.42 + .25 * X, 0, 1), g))
        v = [(.12 + hue, .06, .26), (.27 + hue, .17, .52), (.46 + hue, .36, .76), (.74, .66, .94)]
        def petal(dx, dy, w, t0, t1): p.line([(x, y), (x + dx * s * .55, y + dy * s * .35 - s * .12), (x + dx * s, y + dy * s)], [s * w * .35, s * w, s * w * .95, s * w * .25], lambda X, Y: ramp(np.clip(t0 + (t1 - t0) * Y - .16 * np.abs(X) + .12 * np.cos(X * 9) * Y, 0, 1), v))
        petal(-.55, -1.05, .34, .22, .72); petal(.50, -1.10, .34, .20, .66); petal(0, -1.25, .36, .30, .86)
        petal(-1.35, .55, .40, .55, .80); petal(1.35, .50, .40, .48, .70); petal(.05, .95, .42, .60, .95)
        m, X, Y = stroke([(x, y - s * .1), (x + .04 * s, y + s * .55)], [s * .10, s * .13, s * .03], W, H); p.lay(m, np.zeros((H, W, 3), np.float32) + bgr(.93, .74, .24))
    finish('flower', p.c, p.a, 3, .9)
def leaves(n, w, h, spots, P, size, stem=(), hues=(.42, 1.0)):     # 藤：先畫莖，葉子從底層往上貼，越上層越亮
    r = np.random.default_rng(len(spots)); s = Sheet(w, h); t = Pic(w, h)
    for a, b, q in stem: t.line(a, b, lambda X, Y: np.zeros((h, w, 3), np.float32) + (78 + 34 * X)[..., None] * q)
    s.c[:] = lum(t.c); s.a[:] = t.a
    for i, (x, y, ang) in enumerate(spots):
        z = i / len(spots); s.put(r, P[r.integers(len(P))], x, y, size * r.uniform(.75, 1.15), ang, (hues[0] + (hues[1] - hues[0]) * z) * r.uniform(.86, 1.14), ax=.5, ay=.86)
    c = bleed(np.dstack([s.c, s.g]), s.a); v, g = sharp(kuwa(c[..., 0], 4), 1.6, 1.0), kuwa(c[..., 1], 6); m = s.a > 128; v = np.clip((v - v[m].mean()) / v[m].std() * .15 + .40, .06, .95)
    col = ramp(v, [(.03, .10, .07), (.09, .25, .13), (.22, .43, .18), (.46, .62, .27), (.74, .80, .45)]); col *= 1 + ((g - 128) / 128)[..., None] * bgr(.16, .02, -.10) / 255
    save(n, col, np.clip((cv2.GaussianBlur(s.a, (0, 0), .9) - 128) * 1.7 + 134, 0, 255))
def vines():
    P = [(c / c[a > 128].mean() * 120, a) for c, a in leafset('LeafSet010') + leafset('LeafSet021')[:3]]
    cut = []                                                       # 葉柄切掉，只留葉片
    for c, a in P: w = (a > 100).sum(1); rows = np.where(w > w.max() * .16)[0]; cut.append((c[rows[0]:rows[-1] + 1], a[rows[0]:rows[-1] + 1]))
    r = np.random.default_rng(12); D = math.pi
    k = 8; o = []                                                  # ivy：一圈稀疏的葉子，中間透空
    for i in range(220): a = r.uniform(0, 6.283); d = 26 * r.random() ** .42; o.append(((32 + math.cos(a) * d) * k, (33 + math.sin(a) * d) * k, D + r.normal() * .7))
    st = [([(32 * k, 33 * k), ((32 + math.cos(a) * 14 + 3) * k, (33 + math.sin(a) * 14) * k), ((32 + math.cos(a) * 25) * k, (33 + math.sin(a) * 25) * k)], [7, 5, 2], 1.) for a in np.arange(9) * .7 + .2]; leaves('ivy', 512, 512, o, cut, 50, st)
    o = []                                                         # vine：上緣濃密，下緣垂成幾撮
    for i in range(420):
        x = r.uniform(3, 61); deep = 34 + 22 * max(0, math.exp(-((x - 33) / 6) ** 2)) + 13 * math.exp(-((x - 46) / 5) ** 2) + 16 * math.exp(-((x - 5) / 3) ** 2) + 5 * math.sin(x * .9); y = deep * r.random() ** .8; o.append((x * k, (y + 1) * k, D + r.normal() * .45))
    o.sort(key=lambda q: -q[1] * .5 + r.uniform(0, 160)); leaves('vine', 512, 512, o, cut, 74)
    o = []; st = []                                                # hangvine：左半三條、右半兩條
    for x, L, n in ((6, 66, 90), (15, 80, 116), (22, 60, 84), (36.5, 82, 118), (43, 74, 104)):
        ph = r.uniform(0, 6); f = lambda t, x=x, ph=ph: x + 1.1 * math.sin(t * 5 + ph); st.append(([(f(t) * k, t * L * k) for t in np.linspace(-.02, 1, 9)], [6, 5, 3], .9))
        for i in range(n): t = (i + r.random()) / n; sd = 1 if i % 2 else -1; o.append(((f(t) + sd * r.uniform(.4, 2.6) * (1.15 - .5 * t)) * k, (t * L - 1.5) * k, D - sd * r.uniform(.2, .9)))
    r.shuffle(o); leaves('hangvine', 448, 768, o, cut, 34, st)
def roots():                                                       # 從礦坑頂垂下來的樹根：拿樹皮的照片捲成一條一條
    k = 8; W, H = 48 * k, 64 * k; r = np.random.default_rng(9); p = Pic(W, H); b = lum(photo('pine_bark')); b = cv2.resize(b, (256, 1024)); b = (b - blur(b, 20)) / 60
    for i, (x, L, w) in enumerate(((16, 34, 1.3), (22, 50, 1.6), (27, 30, 1.2), (31, 56, 1.7), (36, 40, 1.4), (19, 48, 1.0), (42, 45, 1.6), (45, 38, 1.1), (40, 28, .9), (25, 53, .8), (33, 20, 1.0), (15, 24, .7), (29, 44, .7), (44, 26, .8))):
        ph = r.uniform(0, 6, 2); P = [((x - 15 + 1.0 + .8 * math.sin(t * 6 + ph[0]) + .5 * math.sin(t * 13 + ph[1])) * k * 1.42, t * L * k) for t in np.linspace(-.03, 1, 14)]; y0 = int(r.integers(0, 500))
        def col(X, Y): t = b[(y0 + Y * L * k).astype(int) % 1024, ((X * .5 + .5) * 90 + i * 17).astype(int) % 256]; return ramp(np.clip(.60 - .26 * Y - .20 * np.abs(X) ** 2 - .14 * X + .42 * t, 0, 1), [(.07, .045, .04), (.21, .14, .11), (.40, .29, .20), (.60, .47, .33)])
        p.line(P, [w * k * 1.15, w * k * .9, w * k * .55, k * .08], col)
        for q in range(4): t = r.uniform(.15, .85); a = P[int(t * 13)]; sd = r.choice([-1, 1]); l = r.uniform(3, 8) * k; p.line([a, (a[0] + sd * l * .35, a[1] + l * .5), (a[0] + sd * l * .45, a[1] + l)], [k * .30, k * .2, k * .05], lambda X, Y: ramp(np.clip(.36 - .2 * Y - .15 * X, 0, 1), [(.07, .045, .04), (.21, .14, .11), (.40, .29, .20), (.60, .47, .33)]))
    finish('roots', p.c, p.a, 3, .8)
def rootgrass():                                                   # 礦坑的草：根部深青、尖端發白
    k = 8; W, H = 48 * k, 32 * k; r = np.random.default_rng(14); p = Pic(W, H)
    for i in range(95):
        x = r.uniform(4, 44) * k; L = r.uniform(.34, .95) * H * (1 - .25 * abs(x / W - .45)); b = r.normal() * .28; z = i / 95
        p.line([(x, H + 5), (x + b * L * .25, H - L * .55), (x + b * L * .95, H - L)], [k * .46, k * .42, k * .22, k * .04], lambda X, Y: ramp(np.clip(.05 + .24 * z + .62 * Y ** 1.3 + .10 * X, 0, 1), [(.03, .11, .12), (.10, .28, .28), (.25, .48, .44), (.55, .75, .66), (.80, .93, .84)]))
    finish('rootgrass', p.c, p.a, 3, .8)
def shroom():                                                      # 發光菇：半球形的傘、垂下來的菌褶、半透明的柄
    k = 10; W, H = 48 * k, 40 * k; r = np.random.default_rng(4); p = Pic(W, H); y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    for cx, cy, R, hh in ((20, 24.5, 3.6, 3), (13.5, 19, 6.7, 5.4), (33, 14.5, 4.8, 4.2), (39, 21.5, 5.2, 4.6), (27, 8, 8.6, 6.8)):
        X, Y = cx * k, cy * k; w = R * k * .19 + 3; bend = r.normal() * 8
        p.line([(X + bend, H + 4), (X + bend * .3, (Y + H) / 2), (X, Y)], [w * 1.25, w * .9, w * .85], lambda u, v: ramp(np.clip(.62 - .30 * u + .22 * v ** 3 + .025 * np.sin(u * 7), 0, 1), [(.22, .34, .38), (.55, .68, .68), (.82, .90, .86), (.96, 1, .97)]))
        rx, ry = R * k, hh * k; u, v = (x - X) / rx, (y - Y) / ry; sag = .16 * (1 - u * u)
        gill = ((np.abs(u) < 1) & (v > -.05) & (v < .10 + .17 * np.sqrt(np.clip(1 - u * u, 0, 1)))).astype(np.float32); p.lay(cv2.GaussianBlur(gill, (0, 0), .8), ramp(np.clip(.34 + .16 * np.cos(u * 34) + .3 * (1 - np.abs(u)) * .6, 0, 1), [(.02, .13, .19), (.07, .33, .40), (.30, .70, .72)]))
        dome = cv2.GaussianBlur(((u * u + np.clip(-v, 0, 9) ** 2 < 1) & (v < .02 + .10 * (1 - u * u))).astype(np.float32), (0, 0), .8); nz = np.sqrt(np.clip(1 - u * u - np.clip(v, -1, 0) ** 2, 0, 1)); lit = np.clip(.42 - .30 * u - .42 * v + .10 * nz - .55 * np.clip(v + .30, 0, 1), 0, 1); col = ramp(lit, [(.04, .28, .36), (.12, .55, .62), (.38, .84, .84), (.80, 1, .97)])
        for q in range(int(R * 1.6)): a = r.uniform(-.8, .8); b = -r.uniform(.1, .85) * math.sqrt(1 - a * a); s = r.uniform(.035, .085); m = np.exp(-(((u - a) / s) ** 2 + ((v - b) / s / 1.0) ** 2))[..., None]; col = col * (1 - m * .75) + bgr(.86, 1, .96) * m * .75
        p.lay(dome, col)
    finish('shroom', p.c, p.a, 3, .8)
def crystal():                                                     # 晶柱：四個切面一亮一暗，裡面有斜斜的裂痕與雲霧
    r = np.random.default_rng(6); W, H = 256, 512; y, x = np.mgrid[0:H, 0:W].astype(np.float32); u = x / 64 % 4; f = np.floor(u).astype(int) % 4; t = u - np.floor(u); v = np.array([.74, .34, .92, .50])[f] + (t - .5) * np.array([-.16, .20, -.12, .18])[f]
    n = noise(r, H, W, 22); m = noise(r, H, W, 6); v += .07 * n + .03 * m
    for i in range(26):
        x0, y0, L, s = r.uniform(0, W), r.uniform(0, H), r.uniform(30, 90), r.uniform(.8, 2.4); X = (x - x0 + W / 2) % W - W / 2; Y = (y - y0 + H / 2) % H - H / 2; d = (X * .42 + Y * .91); e = X * .91 - Y * .42; v += r.choice([.22, -.13]) * np.exp(-(d / s) ** 2 - (e / L * 2) ** 4)
    v += .30 * np.exp(-(np.minimum(t, 1 - t) * 64 / 2.2) ** 2) * (f % 2 == 0); c = ramp(np.clip(v, 0, 1), [(.03, .23, .31), (.10, .47, .56), (.29, .74, .77), (.62, .93, .91), (.93, 1, .98)]); save('crystal', sharp(kuwa(c, 4), 2, .8))
def straw():                                                       # 簷口垂下來的稻草：兩格一組，長短不齊
    r = np.random.default_rng(17); W, H = 512, 256; p = Pic(W, H); th = cv2.imread(OUT + 'thatch.png').astype(np.float32); m = th.reshape(-1, 3).mean(0) / 255
    for i in range(330):
        x = r.uniform(0, W); L = H * r.uniform(.45, .97) * (.86 + .14 * math.sin(x * .05)); z = i / 330; d = r.normal() * 14; p.line([(x, -6), (x + d * .3, L * .5), (x + d, L)], [r.uniform(2, 3.6), r.uniform(1.8, 3), .5], lambda X, Y: np.clip((.50 + .93 * z) * (1.12 - .45 * Y + .22 * X), 0, 1.7)[..., None] * m * 255)
    finish('straw', p.c, p.a, 2, .7)
if __name__ == '__main__':
    for f in (iron, cloth, flower, vines, roots, rootgrass, shroom, crystal, straw):
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]: f(); print(f.__name__, flush=True)
