#!/usr/bin/env python3
"""彩色圖示要拍的東西：武器直接用遊戲的模型，沒有模型的物品在這裡用方塊堆。
輸出 tools/art/pics_spec.json，給 pics_shoot.gd 拍照。平常跑 tools/art/pics.sh 就好。"""
import json, math, os, random

random.seed(4)
OUT = {}


def long(name, roll, thick, length=1.0, tilt=18, ang=47, **more):
    """長兵器：刀尖朝右上。遊戲裡的武器又細又長，縮成圖示看不清楚，所以截面加粗 thick 倍"""
    OUT[name] = dict(parts=[name], long=[ang, tilt, roll, thick, length], **more)


def tone(c, a=8):
    d = random.randint(-a, a)
    return '#%02x%02x%02x' % tuple(max(0, min(255, int(c[i:i + 2], 16) + d)) for i in (1, 3, 5))


def vox(name, cells, rot):
    OUT[name] = dict(vox=[[*k, c] for k, c in cells.items()], rot=rot)


def grid(rx, ry, rz):
    for x in range(-rx, rx + 1):
        for y in range(-ry, ry + 1):
            for z in range(-rz, rz + 1):
                yield x, y, z


long('dao', -25, 1.75, tilt=16)
long('sword', 62, 2.2)
long('greatsword', 62, 1.9, 0.95)
long('spear', 55, 3.0, 0.8, tilt=15)
long('dagger', 62, 1.5, 1.05)
long('bow', -20, 1.75, tilt=10, ang=50, cord=[0.2, 0.6])
long('staff', 30, 2.6, 0.85, tilt=15)
long('arrow', 30, 1.5, tilt=15)
long('h_saya', -25, 1.5, tilt=15)
OUT['fist'] = dict(parts=['fist'], rot=[200, 215, 0])
OUT['shield'] = dict(parts=['shield'], rot=[12, -62, 0])
OUT['core'] = dict(parts=['env_crystalB'], rot=[14, 20, 0])


def bandage():
    v = {}
    for x, y, z in grid(5, 7, 7):
        r = math.hypot(y, z)
        if 1.6 < r < 6.9:
            if abs(x) == 5:
                c = '#8f7a5a' if (r + math.atan2(z, y) / math.tau * 2) % 2 < 0.75 else '#efe3c6'
            else:
                c = '#c9b48c' if abs(x) == 4 else '#f0e5cb'
            v[x, y, z] = tone(c, 5)
    for z in range(13):      # 拉出來的一截
        for x in range(-4, 5):
            v[x, -7, z] = tone('#e6d8b6' if abs(x) < 4 else '#c9b48c', 5)
    vox('bandage', v, [24, -38, 0])


def bag():
    v = {}
    for x, y, z in grid(9, 12, 7):
        if y < -9:
            continue
        if y <= 5:
            ok, c = (x / 8.6) ** 2 + ((y + 1) / 8.6) ** 2 + (z / 6.6) ** 2 < 1, '#7c4a26'
            if abs(x) <= 2 and -5 <= y <= -1 and z > 4:
                c = '#e0aa48'
            elif y == -7 or abs(x) == 7:
                c = '#5a3318'
        elif y <= 7:
            ok, c = (x / 4.2) ** 2 + (z / 3.6) ** 2 < 1, '#e0aa48'
        else:
            ok, c = (x / (3.6 + (y - 7) * 0.9)) ** 2 + (z / (3 + (y - 7) * 0.7)) ** 2 < 1, '#94602f'
        if ok:
            v[x, y, z] = tone(c)
    vox('bag', v, [16, -28, 0])


def boot():
    side = ['..aaaaaa....', '..aaaaaa....', '..bbbbbb....', '..bbbbbb....', '..bbbbbb....', '..ggbbbb....', '..bbbbbb....',
            '..bbbbbbb...', '..bbbbbbbb..', '.bbbbbbbbbbb', '.bbbbbbbbbbb', '.ssssssssss.', 'dddd.ddddddd']
    col = dict(a='#b98a4e', b='#6d3d22', g='#e0aa48', s='#3a2115', d='#2a1a12')
    v = {}
    for y, row in enumerate(side):
        for x, ch in enumerate(row):
            if ch == '.':
                continue
            w = 4 if ch == 'a' else 3
            for z in range(-w, w + 1):
                v[x, -y, z] = tone(col[ch])
        if 'g' in row:
            for x in range(2, 8):
                v[x, -y, -3] = v[x, -y, 3] = tone('#c9963e', 6)
    vox('boot', v, [14, -32, 6])


def horn(v, at, size, turn, r0, col, root, speck=None):
    """一根彎的牙或爪：沿著圓弧排愈來愈小的球"""
    for i in range(61):
        t = i / 60
        a = math.pi * (1.08 - turn * t)
        cx, cy = at[0] + size[0] * math.cos(a), at[1] + size[1] * math.sin(a)
        r = r0 * (1 - t) ** 0.8 + 0.7
        k = math.ceil(r)
        for x, y, z in grid(k, k, k):
            if x * x + y * y + z * z <= r * r:
                c = col if t > 0.16 else root
                if speck and 0.34 < t < 0.62 and random.random() < 0.13:
                    c = speck
                v.setdefault((round(cx + x), round(cy + y), z + at[2]), tone(c))


def tusk():
    v = {}
    horn(v, (0, 0, 0), (13, 15), 0.78, 4.6, '#efe2c2', '#8a3a34', '#4fd0cf')
    vox('tusk', v, [12, -25, -8])


def claw():
    v = {}
    for i, z in enumerate((-9, 0, 9)):
        horn(v, (0, i % 2 * 2, z), (12, 15), 0.72, 4.0, '#d9cdb4', '#3a2a22', '#4fd0cf')
    vox('claw', v, [20, -52, -6])


def fang():
    """狼的耳朵和尾巴尖"""
    v = {}
    for y in range(17):
        w = 6.5 * (1 - y / 17) ** 0.8 + 0.5
        for x in range(-7, 8):
            for z in range(-2, 3):
                if abs(x) <= w and abs(z) <= 2 - (y > 11):
                    inner = z == 2 - (y > 11) and abs(x) < w - 2.2
                    v[x - 8, y - 6, z] = tone('#a8686a' if inner else ('#3d4046' if y > 13 else '#6d727b'))
    for y in range(-9, 13):
        r = 4.6 * math.sin(math.pi * min(1, (y + 11) / 24)) ** 0.7
        for x, _, z in grid(5, 0, 5):
            if x * x + z * z <= r * r:
                v[x + 7, y, z] = tone('#e4e2dc' if y > 5 + random.randint(-1, 1) else '#62666f', 12)
    vox('fang', v, [12, -22, -8])


def wing():
    v = {}
    tips = [(0, -13), (9, -11), (18, -7), (25, 1)]      # 三根指骨的尖端
    for x in range(0, 27):
        top = 9 * math.sin(math.pi * min(1, (x + 5) / 30)) ** 0.8 + 1
        for i in range(3):
            (x0, y0), (x1, y1) = tips[i], tips[i + 1]
            if x0 <= x <= x1:
                t = (x - x0) / (x1 - x0)
                low = y0 + (y1 - y0) * t + 5.5 * math.sin(math.pi * t)
        for y in range(math.ceil(low), math.floor(top) + 1):
            v[x, y, 0] = tone('#4fd0cf' if random.random() < 0.025 else '#5d3a4c', 7)
    for tx, ty in tips[:3] + [(26, 2)]:
        for i in range(40):
            t = i / 39
            v[round(3 + (tx - 3) * t), round(8 + (ty - 8) * t), 1] = tone('#a98a86')
    for x in range(0, 24):
        y = round(9 * math.sin(math.pi * min(1, (x + 5) / 30)) ** 0.8 + 1)
        for z in (0, 1, 2):
            v[x, y, z] = tone('#8a6a68')
    for x, y, z in grid(1, 2, 1):
        v[x + 1, y + 10, z + 1] = tone('#d9cdb4')
    vox('wing', v, [10, -20, 14])


def hide(name, base, back, edge, speck=None):
    """攤開的獸皮：身體、四隻腳、脖子，兩側往後垂"""
    v = {}
    for x in range(-15, 16):
        for y in range(-16, 17):
            body = (x / (9.5 - 1.5 * math.cos(y / 6))) ** 2 + (y / 13) ** 2 < 1
            leg = any(abs(abs(x) - 9 - (abs(y - ly) - 1) * 0.2) < 5 and abs(y - ly - (abs(x) - 8) * s * 0.5) < 2.6 for ly, s in ((8, 0.6), (-8, -0.6)))
            neck = abs(x) < 3.6 - (y - 13) * 0.4 and 10 < y < 17
            if not (body or leg or neck):
                continue
            c = back if abs(x) + random.random() * 2 < 3.5 else base
            if (x / 8.5) ** 2 + (y / 12) ** 2 > 0.82 + random.random() * 0.2:
                c = edge
            if speck and abs(x) < 5 and random.random() < 0.10:
                c = speck
            z = round(-(x / 6.5) ** 2)
            v[x, y, z] = tone(c, 13)
            v[x, y, z - 1] = tone(edge)
            if c == back and random.random() < 0.3 or c == speck:
                v[x, y, z + 1] = tone(c, 13)
    vox(name, v, [-18, -24, -8])


def salve():
    v = {}
    for x, y, z in grid(9, 9, 9):
        r = math.hypot(x, z)
        w = 8.2 if y < 2 else (6.2 if y < 5 else 7.2)
        if r > w or y > 6:
            continue
        c = '#8a4f30'
        if y in (-3, -4):
            c = '#d9b277'
        if y >= 5:
            c = '#a5653f'
        if y >= 5 and r < 5.4:
            c = '#6fae5a'
        v[x, y, z] = tone(c)
    for x, y, z in grid(4, 2, 4):
        if x * x + z * z + y * y * 3 < 17:
            v[x, y + 6, z] = tone('#8ccb6c')
    vox('salve', v, [30, -30, 0])


for f in (bandage, bag, boot, tusk, claw, fang, wing, salve):
    f()
hide('hide', '#6b4a33', '#3f2a1e', '#a78a68')
hide('pelt', '#767b85', '#4a4e57', '#b9b7b0')
hide('bearskin', '#4a3226', '#2c1d17', '#7d6149', '#4fd0cf')
json.dump(OUT, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'pics_spec.json'), 'w'))
print(len(OUT), '個模型')
