#!/usr/bin/env python3
"""掃過所有程式與資料裡的中文字，產生 src/ui/charset.gd。遊戲載入時先把這些字畫進字型貼圖，
玩的時候就不會因為第一次出現某個字而卡一下。改了文字之後重跑一次就好（build_web.sh 會自動跑）。"""
import glob, json, re, os
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
skip = lambda f: f.endswith('charset.gd')
def lits(paths, pat=r'"((?:[^"\\\n]|\\.)*)"'):
    o = []
    for g in paths:
        for f in glob.glob(g, recursive=True):
            if skip(f): continue
            for line in open(f, encoding='utf8'):
                line = re.sub(r'(^|\s)##.*$', '', line)
                o += re.findall(pat, line)
    return o
cjk = lambda ss: ''.join(sorted({c for s in ss for c in s if ord(c) > 0x7f}))
ASCII = ''.join(map(chr, range(33, 127)))
every = cjk(lits(['src/**/*.gd', 'assets/data/*.json']))
def lines(key, paths=('src/**/*.gd',)):
    """有出現 key 的那幾行裡的所有字串"""
    return [x for g in paths for f in glob.glob(g, recursive=True) if not skip(f) for l in open(f, encoding='utf8') if re.search(key, l) for x in re.findall(r'"((?:[^"\\\n]|\\.)*)"', l)]
# 會彈出來的字：武器與招式名稱、受擊說明、角色身上的提示
pop = cjk(lits(['src/data/weapons.gd'], r'"name": "([^"]+)"') + [s for s in lits(['src/actors/*.gd']) if len(s) <= 8] + lines(r'say\('))
names = lits(['src/data/arts/*.gd'], r'"name": "([^"]+)"')      # 武器與職業
land = [x for f in glob.glob('src/world/*.gd') for b in re.findall(r'^func place\(.*\n((?:\t.*\n)+)', open(f, encoding='utf8').read(), re.M) for x in re.findall(r'"([^"]*)"', b)]      # 地圖回報的所在地名
land += [q[1] for f in glob.glob('assets/data/*.json') for q in json.load(open(f, encoding='utf8')).get('places', [])]      # 大地圖的地名寫在資料裡
big = cjk(lines(r'banner\(|news\(|message\.emit') + names + lines(r'const STAGE') + land + ['！等待同伴扶起連'])      # 發現驛站的橫幅會寫地名
title = cjk(lines(r'hud\.zone\(') + land)
holds = open('src/data/holds.gd', encoding='utf8').read()
badge = re.search(r'const BADGE := "(.*?)"', holds)[1]      # 技能鍵上的「長按」
cue = cjk(lits(['src/**/*.gd'], r'"cue"[:,] "([^"]+)"') + re.findall(r'"([^"]+)"', re.search(r'const CUE := \{(.*?)\n\}', holds, re.S)[1]))      # 按住時中間那一條上面的字
open('src/ui/charset.gd', 'w', encoding='utf8').write(f'''class_name Charset
## 由 tools/charset.py 產生：遊戲裡用到的字，載入時先畫進字型貼圖
const ASCII := "{ASCII.replace(chr(92), chr(92)*2).replace('"', chr(92)+'"')}"
const ALL := "{every}"
const POP := "{pop}"
const BIG := "{big}"
const TITLE := "{title}"
const BADGE := "{badge}"
const CUE := "{cue}"
''')
print(f'全部 {len(every)} 字、彈出 {len(pop)}、橫幅 {len(big)}、標題 {len(title)}')
