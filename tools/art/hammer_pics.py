#!/usr/bin/env python3
"""戰錘的彩色圖示（先頂著用的寫實版）：算好的戰錘照片，疊在 bc_icons/ 現成圖格的石塊與光上面 → med/<名稱>.webp。
正式美術畫好之後，改放進 bc_icons/，再把 med/ 裡同名的檔案刪掉。
用法：python3 tools/art/pics_real.py hammer,sword,bell,anvil && python3 tools/art/hammer_pics.py && python3 tools/art/med_icons.py（需要 Pillow、bpy）"""
import json, math, pathlib
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter
HERE = pathlib.Path(__file__).resolve().parent
S = 384
GOLD, BLUE, RED, FIRE = (255, 190, 90), (120, 170, 255), (255, 70, 60), (255, 120, 40)

def tiles():
    out = {}
    for i, b in enumerate(json.loads((HERE / 'bc_icons/manifest.json').read_text())):
        im = Image.open(next((HERE / 'bc_icons/sheets').glob('%02d.*' % i))).convert('RGB')
        w, h = im.size
        for j, t in enumerate(b['tiles']):
            out[t['id']] = (im, tuple(round(v) for v in (j % 5 * w / 5 + 2, j // 5 * h / 5 + 2, (j % 5 + 1) * w / 5 - 2, (j // 5 + 1) * h / 5 - 2)))
    return out
TILES = tiles()
PICS = {p.stem: Image.open(p).convert('RGBA') for p in (HERE / 'pics').glob('*.png')}

def bg(name, dim=1.0, zoom=1.0, at=(0.5, 0.5), flip=False):
    if not name:      # 和其他武器一樣的深褐色底
        m = Image.radial_gradient('L').resize((S, S)).point(lambda v: min(255, int(v * 1.3)))
        im = Image.composite(Image.new('RGB', (S, S), (11, 8, 7)), Image.new('RGB', (S, S), (58, 36, 22)), m)
        n = Image.effect_noise((S // 12, S // 12), 60).resize((S, S), Image.BICUBIC).filter(ImageFilter.GaussianBlur(6))
        return ImageChops.multiply(im, Image.merge('RGB', [n.point(lambda v: min(255, v + 90))] * 3))
    im, (x0, y0, x1, y1) = TILES[name]
    w, h = (x1 - x0) / zoom, (y1 - y0) / zoom
    x, y = x0 + (x1 - x0 - w) * at[0], y0 + (y1 - y0 - h) * at[1]
    im = im.resize((S, S), Image.LANCZOS, (x, y, x + w, y + h))
    return ImageEnhance.Brightness(im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im).enhance(dim)

def layer(name, size, at, turn=0.0, flip=False, pin=(0.5, 0.5)):
    """照片裡的 pin 這一點放到 at，逆時針轉 turn 度"""
    im, n = PICS[name], round(S * size)
    im = im.resize((n, n), Image.LANCZOS)
    if flip:
        im, pin = im.transpose(Image.FLIP_LEFT_RIGHT), (1 - pin[0], pin[1])
    big = Image.new('RGBA', (S * 4, S * 4))
    big.paste(im, (round(S * 2 - pin[0] * n), round(S * 2 - pin[1] * n)))
    big = big.rotate(turn, Image.BICUBIC)
    x, y = round(S * (2 - at[0])), round(S * (2 - at[1]))
    return big.crop((x, y, x + S, y + S))

def hammer(size, at, way, flip=False):
    """錘頭放在 at，柄頂朝 way 度（0 是右、90 是上）。錘面在柄頂方向的左手邊，flip 換到右手邊"""
    base = 133 if flip else 47
    return layer('hammer', size, at, way - base, flip, (0.62, 0.235))

def put(im, top, rim, k=0.6, over=0.55):
    """疊上一件東西：影子、照著光的邊，再讓底圖的光和碎屑蓋回來一點"""
    a = top.getchannel('A')
    dark = ImageChops.offset(a, 3, 9).filter(ImageFilter.GaussianBlur(10)).point(lambda v: int(v * 0.8))
    out = Image.composite(Image.new('RGB', im.size, (4, 3, 3)), im, dark)
    rgb = ImageEnhance.Contrast(ImageEnhance.Brightness(top.convert('RGB')).enhance(0.92)).enhance(1.22)
    edge = ImageChops.subtract(a, ImageChops.offset(a, -4, -5).filter(ImageFilter.GaussianBlur(3)))
    edge = ImageChops.multiply(edge, a).point(lambda v: int(v * k))
    rgb = ImageChops.screen(rgb, Image.composite(Image.new('RGB', im.size, rim), Image.new('RGB', im.size), edge))
    out.paste(rgb, (0, 0), a)
    if over:      # 只有夠亮的地方蓋回來
        hot = im.convert('L').point(lambda v: max(0, min(255, int((v - 150) * 2.6 * over))))
        out = Image.composite(ImageChops.screen(out, im), out, hot)
    return out

def flare(im, at, r, col):
    m = Image.radial_gradient('L').resize((round(S * r * 2),) * 2).point(lambda v: int(max(0, 1 - v / 181) ** 2.2 * 255))
    g = Image.new('L', (S, S))
    g.paste(m, (round(S * (at[0] - r)), round(S * (at[1] - r))))
    im = ImageChops.screen(im, Image.composite(Image.new('RGB', (S, S), col), Image.new('RGB', (S, S)), g))
    ray = Image.new('L', (S, S))
    d = ImageDraw.Draw(ray)
    x, y = at[0] * S, at[1] * S
    for i in range(14):
        t, l = i * 2.4, S * r * (0.45 + (i * 37 % 10) / 14)
        d.polygon([(x + math.cos(t + 1.57) * 3.5, y + math.sin(t + 1.57) * 3.5), (x + math.cos(t) * l, y + math.sin(t) * l), (x - math.cos(t + 1.57) * 3.5, y - math.sin(t + 1.57) * 3.5)], 210)
    return ImageChops.screen(im, Image.composite(Image.new('RGB', (S, S), (255, 240, 205)), Image.new('RGB', (S, S)), ray.filter(ImageFilter.GaussianBlur(1.5))))

def rings(im, at, rs, col):
    m = Image.new('L', (S, S))
    d = ImageDraw.Draw(m)
    for i, r in enumerate(rs):
        d.ellipse([S * (at[0] - r), S * (at[1] - r), S * (at[0] + r), S * (at[1] + r)], outline=230 - i * 45, width=6 - i)
    m = ImageChops.lighter(m, m.filter(ImageFilter.GaussianBlur(9)).point(lambda v: min(255, v * 2)))
    return ImageChops.screen(im, Image.composite(Image.new('RGB', (S, S), col), Image.new('RGB', (S, S)), m))

def drawn():
    yield 'w-hammer', put(bg(''), layer('hammer', 0.90, (0.5, 0.5)), GOLD, 0.3)
    yield 'atk-hammer', put(bg('f-pin'), hammer(1.15, (0.60, 0.36), 62, True), GOLD)
    yield 'butt-hammer', put(bg('r-repel'), layer('hammer', 1.25, (0.33, 0.68), 0, False, (0.05, 0.96)), GOLD)
    yield 'c-cross', put(bg('y-sweep'), hammer(1.15, (0.30, 0.42), 168), GOLD)
    yield 'c-hook', put(bg('k-heel'), hammer(1.15, (0.44, 0.60), 205, True), BLUE)
    yield 'c-drop', put(bg('k-drop'), hammer(1.15, (0.50, 0.60), 232), BLUE)
    yield 'c-spike', put(bg('t-dash', 0.9), hammer(1.15, (0.62, 0.48), 12), BLUE)
    yield 'c-crack', flare(put(bg('i-skull', 0.95), hammer(1.05, (0.60, 0.38), 128), GOLD, over=0), (0.42, 0.50), 0.42, GOLD)
    yield 'c-peck', put(bg('i-bleed'), hammer(1.25, (0.56, 0.36), 142, True), RED)
    b = rings(bg(''), (0.40, 0.60), (0.36, 0.45, 0.54), GOLD)
    b = put(b, layer('bell', 0.72, (0.40, 0.62), 12), GOLD, over=0)
    yield 'c-bell', flare(put(b, hammer(0.95, (0.74, 0.27), 118), GOLD, over=0), (0.56, 0.38), 0.34, GOLD)
    p = put(bg('r-repel', 0.75, 1.25, (0.1, 0.8)), layer('sword', 1.15, (0.52, 0.46), 95), BLUE, over=0)
    yield 'c-parry', flare(put(p, layer('hammer', 1.2, (0.50, 0.52), -8), GOLD, over=0), (0.47, 0.50), 0.40, GOLD)
    a = put(bg('w-judge', 0.85), layer('anvil', 0.82, (0.47, 0.70)), FIRE, over=0)
    yield 'c-anvil', flare(put(a, hammer(1.0, (0.50, 0.30), 160), FIRE, over=0), (0.44, 0.47), 0.36, FIRE)
    yield 'c-quake', put(bg('f-ground'), hammer(1.15, (0.44, 0.44), 208), GOLD)
    yield 'c-fling', put(bg('f-swing'), layer('hammer', 0.98, (0.50, 0.50), -18), GOLD, over=0.8)
    yield 'c-lift', put(bg('g-rising'), hammer(1.1, (0.62, 0.33), 72, True), GOLD)
    yield 'c-rift', put(bg('y-sink'), hammer(0.92, (0.42, 0.36), 205), GOLD)
    yield 'c-fall', put(bg('i-pit'), hammer(1.05, (0.52, 0.47), 222), FIRE)

for name, im in drawn():
    im.resize((256, 256), Image.LANCZOS).save(HERE / 'med' / (name + '.webp'), quality=92, method=6)
