#!/usr/bin/env python3
"""試作（可丟棄）：從 Noto Serif TC 裁出試玩版用到的字，輸出 src/trial/serif.woff2。
用法：python trial_font.py <@fontsource/noto-serif-tc 解開後的 files 資料夾> <暫存資料夾>"""
import glob, os, sys
from fontTools import merge, subset
from fontTools.ttLib import TTFont
src, tmp = sys.argv[1:3]
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../..'))
text = set(''.join(open(f, encoding='utf8').read() for f in glob.glob('src/**/*.gd', recursive=True))) | set(map(chr, range(32, 127)))
left = {ord(c) for c in text if ord(c) >= 32}
parts = []
for f in sorted(glob.glob(f'{src}/noto-serif-tc-*-600-normal.woff2')):
    use = left & set(TTFont(f, lazy=True).getBestCmap())
    if not use:
        continue
    left -= use
    o = subset.Options()
    o.layout_features = []
    o.hinting = False
    o.notdef_outline = True
    x = subset.load_font(f, o)
    s = subset.Subsetter(o)
    s.populate(unicodes=use)
    s.subset(x)
    x.flavor = None
    parts.append(f'{tmp}/p{len(parts)}.ttf')
    x.save(parts[-1])
m = merge.Merger().merge(parts)
m.flavor = 'woff2'
m.save('src/trial/serif.woff2')
print(len(parts), '段', os.path.getsize('src/trial/serif.woff2'), '位元組，缺', ''.join(map(chr, sorted(left))))
