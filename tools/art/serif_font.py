#!/usr/bin/env python3
"""從 Noto Serif TC 裁出遊戲用到的字，輸出 assets/fonts/serif.woff2。改了遊戲文字、出現新的字就重跑。
用法：python serif_font.py <@fontsource/noto-serif-tc 解開後的 files 資料夾> <暫存資料夾>
只檢查有沒有缺字：python serif_font.py --check"""
import glob, os, sys
from fontTools import merge, subset
from fontTools.ttLib import TTFont
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../..'))
OUT = 'assets/fonts/serif.woff2'
files = [f for g in ('src/**/*.gd', 'assets/data/*.json', 'tools/studio_shell.html') for f in glob.glob(g, recursive=True)]
left = {ord(c) for f in files for c in open(f, encoding='utf8').read() if ord(c) >= 32} | set(range(32, 127))
if sys.argv[1] == '--check':
    miss = left - set(TTFont(OUT, lazy=True).getBestCmap())
    print('缺字：' + ''.join(map(chr, sorted(miss))) if miss else '字型齊全')
    sys.exit(bool(miss))
src, tmp = sys.argv[1:3]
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
m.save(OUT)
print(len(parts), '段', os.path.getsize(OUT), '位元組，缺', ''.join(map(chr, sorted(left))))
