"""把一張地圖的高度、水面、道路畫成遊戲裡地圖頁用的底圖：舊紙上的墨線、暈滃的山、描金的路。
tsukika.py 產生地圖時會順便畫；獵場村那張先用 tools/map/chart_hunt.gd 把資料倒出來，再 python3 tools/map/chart.py 資料檔。
陣列的第一維是由西到東、第二維是由南到北，和遊戲一樣，1 格是 cell 公尺。輸出上北下南、右東左西。"""
import sys, os, json
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
ROOT = os.path.normpath(os.path.dirname(os.path.abspath(__file__)) + '/../..')
SIZE = 1024
c_ = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float)
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def grow(a, order=Image.BILINEAR):                                    # 放大到底圖的大小，轉成上北右東
    return np.asarray(Image.fromarray(np.asarray(a, np.float32).T[::-1]).resize((SIZE, SIZE), order), float)

def paint(out, h, sea, brook, road, woods, cell, trees=(), houses=(), step=8.0, mark=1.0):
    """h 高度、sea 海（0～1）、brook 溪（0～1）、road 路的中心附近是正的（公尺）、woods 樹林的紅葉多寡；trees、houses 是 [東, 北, 種類] 與 [東, 北, 大小]，單位公尺、以圖中心為原點"""
    half = h.shape[0] * cell / 2; px = SIZE / (half * 2); rng = np.random.default_rng(3)
    H = grow(h); S = grow(sea); W = grow(brook); R = grow(road); gy, gx = np.gradient(H, 1 / px); gy = -gy
    grain = np.asarray(Image.fromarray(rng.integers(0, 255, (SIZE // 3, SIZE // 3)).astype(np.uint8)).resize((SIZE, SIZE), Image.BICUBIC).filter(ImageFilter.GaussianBlur(.8)), float) / 255 - .5
    blot = np.asarray(Image.fromarray(rng.integers(0, 255, (14, 14)).astype(np.uint8)).resize((SIZE, SIZE), Image.BICUBIC), float) / 255 - .5
    top = max(20.0, np.percentile(H, 99.5)); im = c_('b59a6a')[None, None] * np.ones((SIZE, SIZE, 1)); k = ss(0, top, H)[..., None]
    im += (c_('8f7450') - im) * k * .75; lum = (-gx * .62 + gy * .62 + .55) / np.sqrt(gx ** 2 + gy ** 2 + 1)      # 光從西北上方來
    im *= (.62 + .62 * np.clip(lum, 0, 1.2))[..., None]
    lv = H / step; line = np.abs(lv - np.round(lv)) / (np.hypot(gx, gy) / step / px + 1e-3); im += (c_('4a3722') - im) * (ss(1.1, .3, line) * ss(.05, .18, np.hypot(gx, gy)) * .42)[..., None]      # 等高線
    sea_c = c_('22343d') + (c_('3b5560') - c_('22343d')) * ss(-9, 0, H)[..., None]; m = ss(.35, .65, S)[..., None]; im += (sea_c - im) * m
    edge = np.asarray(Image.fromarray((S > .5).astype(np.uint8) * 255).filter(ImageFilter.GaussianBlur(1.3)), float) / 255; im += (c_('20170e') - im) * (ss(.15, .5, edge) * ss(.85, .5, edge) * .9)[..., None]      # 海岸線
    for r_ in (9, 18, 28):                                             # 岸邊一圈圈的水紋
        e = np.asarray(Image.fromarray((S > .5).astype(np.uint8) * 255).filter(ImageFilter.GaussianBlur(r_)), float) / 255; im += (c_('7d9599') - im) * (ss(.045, .0, np.abs(e - .80)) * m[..., 0] * (.42 - r_ * .009))[..., None]
    im += (c_('41616c') - im) * (ss(.3, .7, W) * (1 - m[..., 0]))[..., None]
    im += (c_('e4cf9c') - im) * (ss(-.9, .5, R) * (1 - m[..., 0]) * .92)[..., None]
    im *= (1 + grain * .10 + blot * .16)[..., None]; pic = Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).resize((SIZE * 2, SIZE * 2), Image.LANCZOS); d = ImageDraw.Draw(pic); at = lambda e, n: ((e + half) * px * 2, (half - n) * px * 2)
    for e, n, kd in sorted(trees, key=lambda t: -t[1]):                # 樹：針葉是小三角、楓樹是紅點、竹子是綠撇
        x, y = at(e, n); x += rng.uniform(-3, 3); q = mark
        if kd == 'maple': d.ellipse((x - 4 * q, y - 6 * q, x + 4 * q, y + 2 * q), fill=(142, 66, 44), outline=(66, 34, 24))
        elif kd == 'bamboo': d.line((x, y + 3, x + 1, y - 8), fill=(96, 104, 52), width=2); d.line((x - 3, y - 4, x + 1, y - 8), fill=(120, 128, 64), width=2)
        else: d.polygon([(x - 5 * q, y + 2 * q), (x, y - 11 * q), (x + 5 * q, y + 2 * q)], fill=(70, 76, 54), outline=(40, 38, 28))
    for e, n, r in houses:
        x, y = at(e, n); r *= px * 1.5; d.polygon([(x - r, y + r * .7), (x - r, y - r * .2), (x, y - r), (x + r, y - r * .2), (x + r, y + r * .7)], fill=(94, 58, 40), outline=(34, 22, 14))
    pic = pic.resize((SIZE, SIZE), Image.LANCZOS); yy, xx = np.mgrid[-1:1:SIZE * 1j, -1:1:SIZE * 1j]; v = 1 - .34 * ss(.8, 1.35, np.hypot(xx, yy))
    os.makedirs(os.path.dirname(out), exist_ok=True); Image.fromarray(np.clip(np.asarray(pic, float) * v[..., None], 0, 255).astype(np.uint8)).save(out, quality=88, method=6)
    print('地圖頁底圖 %s，%.0f KB' % (os.path.relpath(out, ROOT), os.path.getsize(out) / 1024))

if __name__ == '__main__':
    d = json.load(open(sys.argv[1])); n = d['n']; g = lambda k: np.array(d[k], float).reshape(n, n)
    paint(ROOT + '/assets/maps/hunt.webp', g('h'), g('sea'), g('brook'), g('road'), None, d['cell'], [tuple(t) for t in d['trees']], [tuple(t) for t in d['houses']], 2.0, 2.4)
