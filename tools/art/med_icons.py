#!/usr/bin/env python3
"""醫療物品、合成材料、受傷狀態的彩色圖示：med/ 裡的去背原圖配上暗色底，拼成一張圖集。
戰錘（w-、atk-、butt-、c- 開頭）的圖由 hammer_pics.py 產生，本來就畫滿整格，直接放進來。
正式美術畫好之後，改放進 bc_icons/，再把這裡同名的檔案刪掉。用法：python3 tools/art/med_icons.py（需要 Pillow）"""
import json, pathlib
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
COLS, CELL, PAD = 8, 128, 3
S = (CELL - 2 * PAD) * 2      # 先用兩倍大小畫，縮小後邊緣才平滑

def back():
    """四周暗、中間微亮的底"""
    m = Image.radial_gradient('L').resize((S, S))
    return Image.composite(Image.new('RGB', (S, S), (13, 10, 9)), Image.new('RGB', (S, S), (66, 50, 38)), m.point(lambda v: min(255, int(v * 1.25))))

def tile(p):
    im = Image.open(p).convert('RGBA')
    if p.stem[:2] not in ('t-', 'h-'):
        return im.convert('RGB').resize((S, S), Image.LANCZOS)
    n = int(S * (0.80 if p.stem.startswith('t-') else 0.74))
    im = im.resize((n, n), Image.LANCZOS)
    rgb = ImageEnhance.Contrast(ImageEnhance.Color(im.convert('RGB')).enhance(1.08)).enhance(1.12)
    out = back()
    at = ((S - n) // 2, (S - n) // 2)
    dark = Image.new('L', (S, S))
    dark.paste(im.getchannel('A'), (at[0] + 4, at[1] + 9))
    out = Image.composite(Image.new('RGB', (S, S), (5, 4, 3)), out, dark.filter(ImageFilter.GaussianBlur(9)).point(lambda v: int(v * 0.8)))
    out.paste(rgb, at, im.getchannel('A'))
    return out

names = sorted(p.stem for p in (HERE / 'med').glob('*.webp'))
ids = names + ['hud-' + n for n in names]
sheet = Image.new('RGBA', (COLS * CELL, -(-len(ids) // COLS) * CELL))
round_ = Image.new('L', (S, S))
ImageDraw.Draw(round_).ellipse((1, 1, S - 2, S - 2), fill=255)
for i, id_ in enumerate(ids):
    t = tile(HERE / 'med' / (id_.removeprefix('hud-') + '.webp')).convert('RGBA')
    if id_.startswith('hud-'):
        t.putalpha(round_)
    sheet.paste(t.resize((S // 2, S // 2), Image.LANCZOS), (i % COLS * CELL + PAD, i // COLS * CELL + PAD))
sheet.save(ROOT / 'assets/ui/med_pics.webp', quality=90, method=6)
(ROOT / 'src/ui/med_ids.gd').write_text('extends RefCounted\n## 由 tools/art/med_icons.py 產生。\n\nconst COLS := %d\nconst CELL := %d\nconst PAD := %d\nconst IDS := %s\n' % (COLS, CELL, PAD, json.dumps(ids)))
print('完成：%d 個圖示' % len(names))
