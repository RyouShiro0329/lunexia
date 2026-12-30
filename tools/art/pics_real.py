#!/usr/bin/env python3
"""彩色圖示的寫實模型：用 Blender（pip install bpy，需要 Python 3.13）堆模型、打光算圖。
用法：pics_real.py [名稱,名稱…]，不寫名稱就全部重做 → tools/art/pics/<名稱>.png，接著跑 pics.js 拼圖。
長兵器沿 z 排，尖端朝上、握把在 z<0；其他東西正面朝 -y。加新的東西：寫一個函式，再登記到最後面的 JOB。"""

import bpy, math, os, sys, random
from mathutils import Vector, Matrix
from math import sin, cos, pi, radians as rad

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'pics')
RES = 640
SPP = 64


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    c = s.cycles
    c.device = 'CPU'
    c.samples = SPP
    c.use_denoising = True
    c.max_bounces = 6
    s.render.resolution_x = s.render.resolution_y = RES
    s.render.film_transparent = True
    s.view_settings.view_transform = 'AgX'
    s.view_settings.look = 'AgX - Medium High Contrast'
    s.render.image_settings.color_mode = 'RGBA'
    w = bpy.data.worlds.new('w')
    s.world = w
    w.use_nodes = True
    n = w.node_tree
    bg = n.nodes.get('Background') or n.nodes.new('ShaderNodeBackground')
    out = n.nodes.get('World Output') or n.nodes.new('ShaderNodeOutputWorld')
    n.links.new(bg.outputs[0], out.inputs[0])
    # 反射用的漸層天空：上亮下暗、有亮帶，金屬才有東西可以反射
    t = n.nodes.new('ShaderNodeTexCoord')
    m = n.nodes.new('ShaderNodeSeparateXYZ')
    r = n.nodes.new('ShaderNodeValToRGB')
    mp = n.nodes.new('ShaderNodeMapRange')
    mp.inputs[1].default_value = -1
    n.links.new(t.outputs['Generated'], m.inputs[0])
    n.links.new(m.outputs[2], mp.inputs[0])
    n.links.new(mp.outputs[0], r.inputs[0])
    n.links.new(r.outputs[0], bg.inputs[0])
    e = r.color_ramp.elements
    e[0].color = (0.02, 0.018, 0.02, 1)
    e[1].color = (0.55, 0.6, 0.75, 1)
    for p, c in [(0.42, (0.05, 0.05, 0.07, 1)), (0.5, (0.32, 0.3, 0.3, 1)), (0.56, (0.10, 0.11, 0.15, 1)), (0.74, (0.9, 0.85, 0.75, 1)), (0.84, (0.2, 0.24, 0.34, 1))]:
        q = e.new(p)
        q.color = c
    bg.inputs[1].default_value = 0.75

    def area(loc, en, col, sz):
        l = bpy.data.lights.new('l', 'AREA')
        l.energy = en
        l.color = col
        l.size = sz
        o = bpy.data.objects.new('l', l)
        s.collection.objects.link(o)
        o.location = loc
        o.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()

    area((-4, -5, 6), 520, (1, 0.88, 0.70), 2.2)
    area((5, 1.5, -1), 420, (0.45, 0.62, 1), 2.0)
    area((1, -7, 1), 90, (1, 1, 1), 4)
    cam = bpy.data.cameras.new('c')
    cam.type = 'ORTHO'
    o = bpy.data.objects.new('c', cam)
    s.collection.objects.link(o)
    o.location = (0, -20, 0)
    o.rotation_euler = (pi / 2, 0, 0)
    s.camera = o
    return s, o


def mat(name, col, rough=0.4, metal=0, bump=0, scale=20, var=0.25, stretch=(1, 1, 1), emit=None, coat=0, sss=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    N = m.node_tree
    b = N.nodes.get('Principled BSDF')
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    b.inputs['Coat Weight'].default_value = coat
    if sss:
        b.inputs['Subsurface Weight'].default_value = sss
        b.inputs['Subsurface Radius'].default_value = (0.3, 0.12, 0.06)
    tc = N.nodes.new('ShaderNodeTexCoord')
    mp = N.nodes.new('ShaderNodeMapping')
    mp.inputs['Scale'].default_value = stretch
    no = N.nodes.new('ShaderNodeTexNoise')
    no.inputs['Scale'].default_value = scale
    no.inputs['Detail'].default_value = 8
    N.links.new(tc.outputs['Object'], mp.inputs[0])
    N.links.new(mp.outputs[0], no.inputs['Vector'])
    r = N.nodes.new('ShaderNodeValToRGB')
    r.color_ramp.elements[0].position = 0.3
    r.color_ramp.elements[1].position = 0.72
    r.color_ramp.elements[0].color = (*[c * (1 - var) for c in col], 1)
    r.color_ramp.elements[1].color = (*[min(1, c * (1 + var)) for c in col], 1)
    N.links.new(no.outputs[0], r.inputs[0])
    N.links.new(r.outputs[0], b.inputs['Base Color'])
    if bump:
        bp = N.nodes.new('ShaderNodeBump')
        bp.inputs['Strength'].default_value = bump
        bp.inputs['Distance'].default_value = 0.02
        N.links.new(no.outputs[0], bp.inputs['Height'])
        N.links.new(bp.outputs[0], b.inputs['Normal'])
    if emit:
        b.inputs['Emission Color'].default_value = (*emit, 1)
        b.inputs['Emission Strength'].default_value = 1.5
    return m


def mesh(v, f, m, smooth=True, sub=0, bevel=0, auto=None):
    me = bpy.data.meshes.new('m')
    me.from_pydata(v, [], f)
    me.validate()
    me.update()
    o = bpy.data.objects.new('o', me)
    bpy.context.scene.collection.objects.link(o)
    for x in (m if isinstance(m, list) else [m]):
        me.materials.append(x)
    import bmesh

    b = bmesh.new()
    b.from_mesh(me)
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    b.to_mesh(me)
    b.free()
    for p in me.polygons:
        p.use_smooth = smooth
    if bevel:
        q = o.modifiers.new('b', 'BEVEL')
        q.width = bevel
        q.segments = 3
        q.limit_method = 'ANGLE'
    if sub:
        q = o.modifiers.new('s', 'SUBSURF')
        q.levels = q.render_levels = sub
    if auto:
        me.set_sharp_from_angle(angle=rad(auto))
    return o


def loft(rings, m, cap=True, **k):
    n = len(rings[0])
    v = [p for r in rings for p in r]
    f = []
    for i in range(len(rings) - 1):
        for j in range(n):
            a = i * n + j
            b = i * n + (j + 1) % n
            f.append((a, b, b + n, a + n))
    if cap:
        f += [tuple(range(n)), tuple(range(len(v) - n, len(v)))]
    return mesh(v, f, m, **k)


def lathe(prof, m, axis='z', at=(0, 0, 0), n=64, **k):
    R = []
    for r, h in prof:
        q = []
        for i in range(n):
            a = i / n * 2 * pi
            x, y = max(r, 1e-4) * cos(a), max(r, 1e-4) * sin(a)
            p = {'z': (x, y, h), 'y': (x, h, y), 'x': (h, x, y)}[axis]
            q.append(tuple(p[d] + at[d] for d in range(3)))
        R.append(q)
    k.setdefault('auto', 35)
    return loft(R, m, **k)


def torus(R, r, at, m, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, location=at, rotation=rot, major_segments=64, minor_segments=16)
    o = bpy.context.object
    o.data.materials.append(m)
    bpy.ops.object.shade_smooth()
    return o


def ball(r, at, m, sc=(1, 1, 1), seg=48):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=at, segments=seg, ring_count=seg // 2)
    o = bpy.context.object
    o.scale = sc
    o.data.materials.append(m)
    bpy.ops.object.shade_smooth()
    return o


def tube(pts, r, m):
    c = bpy.data.curves.new('c', 'CURVE')
    c.dimensions = '3D'
    c.bevel_depth = r
    c.bevel_resolution = 4
    s = c.splines.new('POLY')
    s.points.add(len(pts) - 1)
    for q, p in zip(s.points, pts):
        q.co = (*p, 1)
    o = bpy.data.objects.new('t', c)
    bpy.context.scene.collection.objects.link(o)
    c.materials.append(m)
    return o


def wrap(z0, z1, rx, ry, turns, r, m, phase=0, sgn=1):
    N = int(turns * 28)
    tube([(cos(sgn * t / N * turns * 2 * pi + phase) * rx, sin(sgn * t / N * turns * 2 * pi + phase) * ry, z0 + (z1 - z0) * t / N) for t in range(N + 1)], r, m)


steel = lambda: mat('steel', (0.80, 0.82, 0.86), 0.30, 1, 0.10, 9, 0.14, (14, 14, 0.8))
dark = lambda: mat('iron', (0.24, 0.25, 0.28), 0.42, 1, 0.35, 14, 0.35)
brass = lambda: mat('brass', (0.78, 0.50, 0.18), 0.28, 1, 0.18, 16, 0.25)
leather = lambda c=(0.16, 0.075, 0.035): mat('lea', c, 0.55, 0, 0.5, 26, 0.4)


def greatsword():
    S = steel()
    I = dark()
    L = leather()
    R = []
    for i in range(41):
        t = i / 40
        z = t * 3.7
        w = 0.36 * (1 - 0.22 * t)
        tip = max(0, (t - 0.86) / 0.14)
        w *= math.sqrt(max(0, 1 - tip**1.7))
        th = 0.085 * (1 - 0.35 * t) * (1 - 0.6 * tip)
        w = max(w, 0.004)
        fu = 0.05 * min(1, max(0, (0.80 - t) / 0.35))
        g = w * 0.30
        R.append(
            [
                (-w, 0, z),
                (-g * 1.25, -th, z),
                (-g, -th + fu * 0.9, z),
                (g, -th + fu * 0.9, z),
                (g * 1.25, -th, z),
                (w, 0, z),
                (g * 1.25, th, z),
                (g, th - fu * 0.9, z),
                (-g, th - fu * 0.9, z),
                (-g * 1.25, th, z),
            ]
        )
    loft(R, S, smooth=False)
    # 護手：兩端外張
    pr = []
    for i in range(-20, 21):
        t = i / 20
        h = 0.085 + 0.075 * abs(t) ** 3
        d = 0.10 + 0.02 * abs(t)
        pr.append([(t * 0.92, cos(a) * d, -0.06 + 0.12 * t * t + sin(a) * h) for a in [k / 20 * 2 * pi for k in range(20)]])
    loft(pr, I, auto=40)
    loft([[(cos(a) * r, sin(a) * r * 0.75, z) for a in [k / 32 * 2 * pi for k in range(32)]] for r, z in [(0.17, -0.2), (0.2, -0.1), (0.22, 0.02), (0.12, 0.16)]], I)
    lathe([(0.085, -1.3), (0.105, -1.0), (0.10, -0.6), (0.09, -0.15)], L)
    wrap(-1.28, -0.18, 0.102, 0.102, 13, 0.022, leather((0.24, 0.12, 0.055)))
    lathe([(0, -1.70), (0.09, -1.69), (0.19, -1.6), (0.215, -1.5), (0.19, -1.39), (0.10, -1.31), (0.10, -1.27)], I)
    torus(0.215, 0.022, (0, 0, -1.5), brass())


def dao():
    S = mat('ji', (0.36, 0.39, 0.45), 0.22, 1, 0.12, 8, 0.15, (16, 16, 0.8))
    H = mat('ha', (0.86, 0.89, 0.95), 0.16, 1, 0.05, 10, 0.06)
    g = brass()
    R = []
    n = 48
    cx = lambda t: -0.62 * t * t + 0.10 * t
    for i in range(n + 1):
        t = i / n
        z = t * 3.6
        w = 0.20 * (1 - 0.22 * t)
        x = cx(t)
        tip = max(0, (t - 0.93) / 0.07)
        th = 0.052 * (1 - 0.3 * t) * (1 - 0.7 * tip)
        e = x + w - 2 * w * tip**1.5 * 0.96
        b = x - w
        rg = b + (e - b) * 0.42
        hm = b + (e - b) * (0.66 + 0.05 * sin(t * 46) + 0.03 * sin(t * 97))
        q = (e - hm) / (e - rg) if e > rg else 0
        R.append(
            [
                (b, 0, z),
                (b + (e - b) * 0.12, -th, z),
                (rg, -th * 1.12, z),
                (hm, -th * 1.12 * q, z),
                (e, 0, z),
                (hm, th * 1.12 * q, z),
                (rg, th * 1.12, z),
                (b + (e - b) * 0.12, th, z),
            ]
        )
    o = loft(R, [S, H], smooth=False)
    for p in o.data.polygons:
        if p.index < n * 8 and p.index % 8 in (3, 4):
            p.material_index = 1
    lathe([(0, -0.05), (0.30, -0.05), (0.33, -0.02), (0.33, 0.03), (0.30, 0.06), (0, 0.06)], dark())
    torus(0.33, 0.022, (0, 0, 0), g)
    lathe([(0.15, 0.05), (0.155, 0.2), (0.12, 0.21)], g)
    ray = mat('ray', (0.75, 0.72, 0.62), 0.6, 0, 0.8, 60, 0.2)
    loft([[(cos(a) * 0.13 - 0.05 * (z / 1.3) ** 2, sin(a) * 0.10, -z - 0.05) for a in [k / 28 * 2 * pi for k in range(28)]] for z in [i * 0.13 for i in range(11)]], ray)
    red = leather((0.30, 0.025, 0.035))
    for s, p in [(1, 0), (-1, pi), (1, pi), (-1, 0)]:
        N = 170
        tube(
            [(cos(s * t / N * 4.5 * 2 * pi + p) * 0.142 - 0.05 * (t / N) ** 2, sin(s * t / N * 4.5 * 2 * pi + p) * 0.112, -0.1 - 1.2 * t / N) for t in range(N + 1)],
            0.024,
            red,
        )
    lathe([(0, -1.47), (0.12, -1.46), (0.155, -1.40), (0.15, -1.28)], g, at=(-0.05, 0, 0))


def shield():
    W = mat('wood', (0.20, 0.095, 0.04), 0.55, 0, 0.6, 5, 0.5, (7, 1, 0.6))
    I = dark()
    S = steel()
    for i in range(7):
        x0 = -1.5 + i * 3 / 7 + 0.012
        x1 = x0 + 3 / 7 - 0.024
        v = []
        M = 16
        for s in (-1, 1):
            for j in range(M + 1):
                x = x0 + (x1 - x0) * j / M
                h = math.sqrt(max(0.001, 1.5**2 - x * x))
                y = -0.16 * (1 - (x * x) / 2.25)
                v += [(x, y + s * 0.05, -h), (x, y + s * 0.05, h)]
        f = []
        K = 2 * (M + 1)
        for s in (0, K):
            for j in range(M):
                f.append((s + 2 * j, s + 2 * j + 2, s + 2 * j + 3, s + 2 * j + 1))
        for j in range(M):
            f += [(2 * j, 2 * j + 2, K + 2 * j + 2, K + 2 * j), (2 * j + 1, 2 * j + 3, K + 2 * j + 3, K + 2 * j + 1)]
        f += [(0, 1, K + 1, K), (2 * M, 2 * M + 1, K + 2 * M + 1, K + 2 * M)]
        mesh(v, f, W, auto=30, bevel=0.012)
    lathe([(1.36, -0.10), (1.40, -0.17), (1.58, -0.13), (1.60, 0), (1.56, 0.10), (1.36, 0.08)], I, axis='y')
    lathe([(0.62, -0.17), (0.60, -0.23), (0.44, -0.25), (0.40, -0.30), (0.34, -0.44), (0.2, -0.56), (0.0, -0.60)], S, axis='y')
    for k in range(16):
        a = k / 16 * 2 * pi
        ball(0.055, (1.48 * cos(a), -0.17, 1.48 * sin(a)), S, seg=20)
    for k in range(8):
        a = (k + 0.5) / 8 * 2 * pi
        ball(0.045, (0.53 * cos(a), -0.25, 0.53 * sin(a)), I, seg=20)


def bandage():
    C = mat('cloth', (0.74, 0.66, 0.52), 0.85, 0, 0.7, 70, 0.14)
    pts = []
    N = 420
    for i in range(N + 1):
        t = i / N
        a = t * 2 * pi * 8.5
        r = 0.30 + 0.70 * t + 0.006 * sin(a * 5)
        pts.append((r * cos(a), r * sin(a)))
    a0 = 8.5 * 2 * pi
    x, y = pts[-1]
    pts = [(px, -py) for px, py in pts]
    # 收尾接一段攤平的布
    end = pts[-1]
    v = []
    f = []
    for px, pz in pts:
        v += [(px, -0.62, pz), (px, 0.62, pz)]
    for i in range(len(pts) - 1):
        f.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
    o = mesh(v, f, C)
    q = o.modifiers.new('s', 'SOLIDIFY')
    q.thickness = 0.045
    v = []
    f = []
    for i in range(31):
        t = i / 30
        X = 0.05 + 2.0 * t
        Z = -1.01 + 0.05 * sin(t * 8) * t
        v += [(X, -0.62, Z), (X, 0.62, Z)]
    for i in range(30):
        f.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
    o = mesh(v, f, C)
    q = o.modifiers.new('s', 'SOLIDIFY')
    q.thickness = 0.045
    S = mat('st', (0.45, 0.36, 0.24), 0.8)
    for z in (-0.54, 0.54):
        tube([(0.08 + 1.9 * i / 60, z, -0.975 + 0.05 * sin(i / 60 * 8) * i / 60) for i in range(61)], 0.008, S)


def boot():
    L = leather((0.19, 0.085, 0.04))
    D = leather((0.05, 0.03, 0.022))
    T = leather((0.42, 0.25, 0.12))
    g = brass()
    # 由上往下、再往前的截面：中心、半寬、半長、傾角
    secs = [
        ((-0.02, 1.75), 0.50, 0.56, 0),
        ((0, 1.2), 0.47, 0.52, 0),
        ((0.02, 0.65), 0.43, 0.48, 0),
        ((0.03, 0.28), 0.42, 0.50, 6),
        ((0.08, 0.0), 0.43, 0.60, 20),
        ((0.24, -0.28), 0.44, 0.66, 42),
        ((0.52, -0.45), 0.46, 0.60, 64),
        ((0.88, -0.56), 0.47, 0.50, 78),
        ((1.22, -0.62), 0.43, 0.42, 86),
        ((1.48, -0.66), 0.32, 0.30, 92),
        ((1.60, -0.68), 0.12, 0.14, 94),
    ]
    R = []
    for (x, z), w, l, a in secs:
        a = rad(a)
        R.append([(x + cos(q) * l * cos(a), sin(q) * w, z + cos(q) * l * sin(a)) for q in [k / 20 * 2 * pi for k in range(20)]])
    loft(R, L, sub=2)
    loft(
        [
            [(x * s + 0.02, y * s, z) for x, y in [(cos(q) * 0.56, sin(q) * 0.50) for q in [k / 32 * 2 * pi for k in range(32)]]]
            for s, z in [(1.0, 1.30), (1.13, 1.34), (1.16, 1.62), (1.12, 1.86), (1.0, 1.90), (0.9, 1.8)]
        ],
        T,
        cap=False,
        sub=1,
    )
    # 鞋底與跟
    out = lambda k: [(0.52 + cos(q) * 1.13, sin(q) * (0.46 + 0.06 * cos(q)) * k, 0) for q in [i / 40 * 2 * pi for i in range(40)]]
    loft([[(x, y, z) for x, y, _ in out(s)] for s, z in [(0.9, -0.74), (1.0, -0.84), (1.05, -0.96), (1.05, -1.06), (1, -1.10)]], D)
    loft([[(-0.18 + cos(q) * 0.42, sin(q) * 0.43, z) for q in [i / 32 * 2 * pi for i in range(32)]] for z in (-1.06, -1.32)], D, bevel=0.02)
    for z, x in [(0.95, 0.01), (0.42, 0.03)]:
        loft(
            [
                [(x + cos(q) * (0.53 if z > 0.9 else 0.50), sin(q) * (0.49 if z > 0.9 else 0.45), z + d + 0.04 * cos(q)) for q in [i / 40 * 2 * pi for i in range(40)]]
                for d in (-0.09, -0.08, 0.08, 0.09)
            ],
            D,
            cap=False,
        )
        q = 0.75
        bpy.ops.mesh.primitive_torus_add(
            major_radius=0.12, minor_radius=0.025, location=(x + 0.18, -0.50 if z > 0.9 else -0.46, z), rotation=(pi / 2, 0, 0), major_segments=4
        )
        o = bpy.context.object
        o.data.materials.append(g)
    for i in range(5):
        t = i / 4
        x = 0.40 + 0.30 * t
        z = 0.10 - 0.24 * t
        tube([(x + 0.02, -0.24, z - 0.06), (x + 0.10, 0, z + 0.08), (x + 0.02, 0.24, z - 0.06)], 0.025, T)


def bag():
    L = leather((0.24, 0.12, 0.05))
    g = brass()
    R = []
    for r, z in [
        (0.05, -1.2),
        (0.65, -1.16),
        (1.02, -0.8),
        (1.1, -0.3),
        (0.95, 0.2),
        (0.62, 0.55),
        (0.36, 0.75),
        (0.34, 0.85),
        (0.5, 1.05),
        (0.72, 1.28),
        (0.66, 1.30),
        (0.3, 1.0),
    ]:
        R.append(
            [
                (
                    (r + 0.06 * r * sin(a * 7 + z) + 0.05 * r * sin(a * 13) * (1 if z > 0.3 else 0.15)) * cos(a),
                    (r + 0.06 * r * sin(a * 7 + z) + 0.05 * r * sin(a * 13) * (1 if z > 0.3 else 0.15)) * 0.8 * sin(a),
                    z,
                )
                for a in [k / 72 * 2 * pi for k in range(72)]
            ]
        )
    loft(R, L, sub=1)
    for z in (0.76, 0.84):
        o = torus(0.40, 0.035, (0, 0, z), g)
        o.scale = (1, 0.82, 1)
    tube([(0.1, -0.34, 0.78), (0.18, -0.55, 0.55), (0.14, -0.8, 0.2)], 0.03, g)
    tube([(-0.05, -0.34, 0.78), (-0.12, -0.58, 0.5), (-0.10, -0.84, 0.0)], 0.03, g)
    ball(0.09, (0.14, -0.82, 0.15), g)
    ball(0.09, (-0.1, -0.87, -0.05), g)


def saya():
    L = mat('lac', (0.035, 0.008, 0.018), 0.18, 0, 0.05, 8, 0.3, coat=0.8)
    g = brass()
    cx = lambda t: -0.62 * t * t + 0.10 * t
    loft(
        [[(cx(t) + cos(a) * 0.24 * (1 - 0.15 * t), sin(a) * 0.13, t * 3.4) for a in [k / 32 * 2 * pi for k in range(32)]] for t in [i / 24 for i in range(25)]],
        L,
        auto=40,
    )
    for t in (0, 0.98):
        loft(
            [[(cx(t) + cos(a) * 0.26 * (1 - 0.15 * t), sin(a) * 0.15, t * 3.4 + d) for a in [k / 32 * 2 * pi for k in range(32)]] for d in (-0.06, -0.05, 0.12, 0.13)],
            g,
            auto=40,
        )
    red = leather((0.42, 0.02, 0.03))
    for i in range(7):
        z = 0.55 + i * 0.07
        t = z / 3.4
        tube([(cx(t) + cos(a) * 0.255, sin(a) * 0.15, z) for a in [k / 40 * 2 * pi for k in range(41)]], 0.04, red)
    tube([(0.25, -0.1, 0.7), (0.45, -0.2, 0.45), (0.42, -0.2, 0.05)], 0.045, red)


def eye():
    m = bpy.data.materials.new('eye')
    m.use_nodes = True
    N = m.node_tree
    b = N.nodes.get('Principled BSDF')
    b.inputs['Roughness'].default_value = 0.12
    b.inputs['Coat Weight'].default_value = 1
    b.inputs['Coat Roughness'].default_value = 0.02
    # 虹膜貼圖：直接算成圖片
    import numpy as np

    S = 768
    y, x = np.mgrid[0:S, 0:S] / S * 2 - 1
    r = np.hypot(x, y)
    a = np.arctan2(y, x)
    rng = np.random.default_rng(3)
    f = sum(rng.random() * np.sin(a * k + rng.random() * 6.28 + np.sin(r * 9) * 0.6) for k in range(18, 150, 5))
    f = f / np.abs(f).max()
    ir = r / 0.60
    c = np.ones((S, S, 4))
    ve = np.zeros((S, S))
    for _ in range(26):
        q = rng.random() * 6.28
        ph = rng.random() * 6
        ve = np.maximum(ve, np.exp(-(((np.angle(np.exp(1j * (a - q - 0.13 * np.sin(r * 13 + ph))))) / 0.010) ** 2)) * np.clip((r - 0.63) * 2.6, 0, 1))
    sc = np.stack([0.86 - 0.10 * r - 0.10 * ve, 0.74 - 0.26 * r - 0.55 * ve, 0.68 - 0.26 * r - 0.5 * ve], -1)
    k = np.clip(ir, 0, 1)[..., None]
    col = np.where(
        k < 0.5,
        np.array([1, 0.62, 0.10]) * (1 - k * 2) + np.array([0.95, 0.12, 0.03]) * k * 2,
        np.array([0.95, 0.12, 0.03]) * (2 - 2 * k) + np.array([0.20, 0.0, 0.012]) * (2 * k - 1),
    )
    col = np.clip(col * (1 + 0.75 * f[..., None]), 0, 1)
    pu = np.clip((np.hypot(x / 0.10, y / 0.47) - 1) * 8, 0, 1)[..., None]
    col = col * pu
    w = np.clip((r - 0.60) / 0.035, 0, 1)[..., None]
    c[..., :3] = np.clip(col * (1 - w) + sc * w, 0, 1)
    im = bpy.data.images.new('iris', S, S, float_buffer=True)
    im.colorspace_settings.name = 'Linear Rec.709'
    im.pixels.foreach_set(c.astype('f').ravel())
    tc = N.nodes.new('ShaderNodeTexCoord')
    mp = N.nodes.new('ShaderNodeSeparateXYZ')
    cm = N.nodes.new('ShaderNodeCombineXYZ')
    N.links.new(tc.outputs['Object'], mp.inputs[0])
    for i, s in ((0, 0), (2, 1)):
        q = N.nodes.new('ShaderNodeMath')
        q.operation = 'MULTIPLY_ADD'
        q.inputs[1].default_value = 0.5
        q.inputs[2].default_value = 0.5
        N.links.new(mp.outputs[i], q.inputs[0])
        N.links.new(q.outputs[0], cm.inputs[s])
    t = N.nodes.new('ShaderNodeTexImage')
    t.image = im
    t.extension = 'EXTEND'
    N.links.new(cm.outputs[0], t.inputs[0])
    N.links.new(t.outputs[0], b.inputs['Base Color'])
    N.links.new(t.outputs[0], b.inputs['Emission Color'])
    b.inputs['Emission Strength'].default_value = 0.35
    ball(1, (0, 0, 0), m, seg=128)
    # 眼瞼：把球殼切成上下兩片
    sk = mat('skin', (0.055, 0.022, 0.026), 0.5, 0, 1.0, 9, 0.5)
    for up in (1, -1):
        v = []
        f = []
        A = 70
        B = 26
        for i in range(B + 1):
            for j in range(A + 1):
                p = j / A * pi
                g = (0.60 if up > 0 else 0.50) * sin(p) ** 0.9
                e = g + (1.9 - g) * (i / B) ** 1.0
                R = 1.06 + 0.13 * math.exp(-(((i - 2.2) / 2.2) ** 2)) + 0.05 * sin(i * 1.7 + p * 2) * (i > 4) + 0.02 * sin(p * 31 + i)
                # p 決定左右，e 是仰角
                x = -cos(p)
                h = sin(p)
                v.append((R * 1.03 * x, -R * h * cos(e), up * R * h * sin(e) * 1.0 + 0))
        for i in range(B):
            for j in range(A):
                q = i * (A + 1) + j
                f.append((q, q + 1, q + A + 2, q + A + 1))
        o = mesh(v, f, sk, sub=1)
        q = o.modifiers.new('s', 'SOLIDIFY')
        q.thickness = 0.08


def moon():
    import numpy as np

    m = mat('moon', (0.80, 0.80, 0.78), 0.9, 0, 0.4, 7, 0.22)
    o = ball(1, (0, 0, 0), m, seg=256)
    rng = random.Random(5)
    me = o.data
    cr = []
    for _ in range(260):
        d = Vector((rng.uniform(-1, 1), -abs(rng.uniform(0, 1)), rng.uniform(-1, 1))).normalized()
        cr.append((d, 0.02 + 0.15 * rng.random() ** 4))
    P = np.zeros(len(me.vertices) * 3, 'f')
    me.vertices.foreach_get('co', P)
    P = P.reshape(-1, 3)
    h = np.zeros(len(P))
    for d, r in cr:
        k = np.arccos(np.clip(P @ np.array(d), -1, 1)) / r
        h += np.where(k < 1, -(1 - k**2) * 0.30 * r, 0) + np.exp(-(((k - 1.05) / 0.16) ** 2)) * 0.10 * r
    P *= (1 + h)[:, None]
    me.vertices.foreach_set('co', P.astype('f').ravel())
    me.update()


def bust():
    g = brass()
    for x, y, s in [(0.62, 0.55, 0.80), (-0.38, 0, 1.0)]:
        ball(0.46 * s, (x, y, 0.78 * s - 0.1), g)
        lathe([(0.02, 0.30), (0.20, 0.27), (0.5, 0.12), (0.76, -0.2), (0.86, -0.7), (0.88, -1.0), (0.84, -1.06)], g, at=(x, y, -0.02)).scale = (s, s, s)


def figure(limbs, head):
    """做動作的人，側面朝右，給 pics.js 的 shine() 畫成發光的人影，所以只有白色、不分衣服。
    limbs 是軀幹、腿、手，每條是 [(x, y, z, 粗細), …] 的折線，用黏土球融成一體；head 是頭"""
    mb = bpy.data.metaballs.new('fig')
    mb.resolution = mb.render_resolution = 0.025
    mb.threshold = 0.25
    o = bpy.data.objects.new('fig', mb)
    bpy.context.scene.collection.objects.link(o)
    pts = [head]
    for limb in limbs:
        for a, b in zip(limb, limb[1:]):
            pts += [tuple(a[k] + (b[k] - a[k]) * i / 10 for k in range(4)) for i in range(11)]
    for x, y, z, r in pts:
        e = mb.elements.new()
        e.co = (x, y, z)
        e.radius = r * 1.5
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    me.materials.clear()
    me.materials.append(mat('body', (0.8, 0.8, 0.8), 0.6, 0, 0, 9, 0))
    bpy.context.scene.collection.objects.link(bpy.data.objects.new('body', me))
    for q in me.polygons:
        q.use_smooth = True


def leap():
    """跳躍：一腳收起、一腳往後蹬，一手往上伸"""
    figure(
        [
            [(0.22, 0, 1.00, 0.24), (0.10, 0, 0.62, 0.19), (0.00, 0, 0.24, 0.19)],
            [(0.06, -0.16, 0.20, 0.18), (0.76, -0.20, 0.44, 0.14), (0.66, -0.20, -0.26, 0.10), (0.94, -0.20, -0.32, 0.085)],
            [(-0.04, 0.16, 0.16, 0.18), (-0.50, 0.18, -0.46, 0.13), (-1.14, 0.18, -0.82, 0.10), (-1.30, 0.18, -1.04, 0.085)],
            [(0.32, -0.20, 1.12, 0.11), (0.90, -0.24, 1.12, 0.09), (1.14, -0.24, 1.70, 0.085)],
            [(0.12, 0.20, 1.12, 0.11), (-0.44, 0.24, 0.86, 0.09), (-0.90, 0.24, 1.22, 0.085)],
        ],
        (0.42, 0, 1.66, 0.27),
    )


def tumble():
    """翻滾：前滾翻，背弓著、兩腳還在空中。膝蓋和手臂都和身體留縫，縮小後才看得出是人"""
    figure(
        [
            [(0.30, 0, -0.62, 0.22), (-0.10, 0, -0.52, 0.20), (-0.44, 0, -0.18, 0.19), (-0.48, 0, 0.26, 0.20)],
            [(-0.46, -0.18, 0.30, 0.18), (0.20, -0.20, 0.66, 0.14), (-0.10, -0.20, 1.24, 0.10), (0.16, -0.20, 1.40, 0.085)],
            [(-0.46, 0.18, 0.30, 0.18), (0.44, 0.20, 0.32, 0.13), (0.78, 0.20, 0.92, 0.10), (1.06, 0.20, 0.90, 0.085)],
            [(0.30, -0.20, -0.56, 0.11), (0.80, -0.24, -0.34, 0.09), (1.14, -0.24, -0.86, 0.085)],
        ],
        (0.62, 0, -0.98, 0.27),
    )


def ring(core=False):
    g = brass()
    w = 0.17 if core else 0.13
    lathe([(1 - w, 0.05), (1 - w * 0.8, -0.07), (1 - w * 0.55, -0.03), (1 - w * 0.3, -0.12), (1 - w * 0.02, -0.10), (1, -0.02), (1, 0.05)], g, axis='y', n=128, cap=False)
    gem = mat('gem', (0.35, 0.06, 0.9) if core else (0.45, 0.02, 0.03), 0.05, 0, coat=1, emit=(0.4, 0.1, 1) if core else (0.3, 0, 0.01))
    for a in (90, 0, 180):
        c = (cos(rad(a)) * (1 - w * 0.45), -0.12, sin(rad(a)) * (1 - w * 0.45))
        s = 0.14 if core else 0.095
        for r, h, m in [(s, 0.0, g), (s * 0.62, -0.06, gem)]:
            v = [(c[0] + r * cos(k * pi / 2), c[1] + h, c[2] + r * sin(k * pi / 2)) for k in range(4)] + [
                (c[0] + r * 0.55 * cos(k * pi / 2), c[1] + h - 0.05, c[2] + r * 0.55 * sin(k * pi / 2)) for k in range(4)
            ]
            mesh(v, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)], m, smooth=False)


def cyl(R0, m, at=(0, 0), n=32, **k):
    """沿 z 排的橢圓截面：[(寬, 厚, z), …]"""
    return loft([[(at[0] + cos(a) * w, at[1] + sin(a) * d, z) for a in [q / n * 2 * pi for q in range(n)]] for w, d, z in R0], m, **k)


def blade(L, w0, th0, m, z0=0, tip0=0.84, full=0.72, taper=0.25):
    """雙刃直劍：中間一道血槽，前端收尖"""
    R = []
    for i in range(41):
        t = i / 40
        tip = max(0, (t - tip0) / (1 - tip0))
        w = max(0.004, w0 * (1 - taper * t) * math.sqrt(max(0, 1 - tip**1.6)))
        th = th0 * (1 - 0.3 * t) * (1 - 0.6 * tip)
        fu = th0 * 0.6 * min(1, max(0, (full - t) / 0.2))
        g = w * 0.28
        z = z0 + t * L
        R.append(
            [
                (-w, 0, z),
                (-g * 1.3, -th, z),
                (-g, -th + fu, z),
                (g, -th + fu, z),
                (g * 1.3, -th, z),
                (w, 0, z),
                (g * 1.3, th, z),
                (g, th - fu, z),
                (-g, th - fu, z),
                (-g * 1.3, th, z),
            ]
        )
    return loft(R, m, smooth=False)


def guard(w, h, d, m, up=0.0, flare=0.4, z0=0):
    R = []
    for i in range(-20, 21):
        t = i / 20
        R.append(
            [(t * w, cos(a) * d * (1 + flare * 0.4 * abs(t)), z0 + up * t * t + sin(a) * h * (1 + flare * abs(t) ** 3)) for a in [k / 20 * 2 * pi for k in range(20)]]
        )
    return loft(R, m, auto=40)


wood = lambda c=(0.24, 0.115, 0.05): mat('wood', c, 0.5, 0, 0.5, 5, 0.5, (6, 6, 0.5))


def rock(name, col, emit, power, rough=0.12):
    m = mat(name, col, rough, 0, 0.25, 3, 0.5, emit=emit, coat=1)
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Emission Strength'].default_value = power
    b.inputs['Transmission Weight'].default_value = 0.35
    return m


teal = lambda: rock('teal', (0.02, 0.42, 0.44), (0.02, 0.55, 0.55), 0.12)


def crystal(at, d, r, L, m, spin=0):
    """六角晶柱，沿 d 方向長出去"""
    R = [
        [(cos(k * pi / 3 + spin) * r * s * (1 + 0.12 * sin(k * 2.1)), sin(k * pi / 3 + spin) * r * s, z * L) for k in range(6)]
        for s, z in ((0.8, 0), (1, 0.25), (0.95, 0.70), (0.04, 1))
    ]
    o = loft(R, m, smooth=False, bevel=r * 0.05)
    o.matrix_world = Matrix.Translation(at) @ Vector(d).to_track_quat('Z', 'Y').to_matrix().to_4x4()
    return o


def sword():
    blade(3.0, 0.27, 0.085, steel())
    g = brass()
    L = leather((0.075, 0.03, 0.018))
    guard(0.72, 0.085, 0.10, g, up=0.10)
    cyl([(0.14, 0.12, -0.16), (0.17, 0.14, -0.05), (0.18, 0.14, 0.05), (0.10, 0.11, 0.14)], g)
    lathe([(0.095, -0.98), (0.115, -0.6), (0.10, -0.1)], L)
    wrap(-0.96, -0.16, 0.112, 0.112, 9, 0.022, leather((0.17, 0.075, 0.035)))
    lathe([(0, -1.36), (0.10, -1.35), (0.20, -1.26), (0.225, -1.17), (0.20, -1.07), (0.11, -0.99), (0.11, -0.95)], g)
    ball(0.10, (0, -0.19, -1.17), mat('gem', (0.45, 0.02, 0.03), 0.08, coat=1), (1, 0.5, 1))


def dagger():
    blade(1.75, 0.27, 0.10, steel(), tip0=0.60, full=0.60, taper=0.15)
    I = dark()
    L = leather((0.075, 0.03, 0.018))
    guard(0.56, 0.085, 0.12, I, up=0.06, flare=0.7)
    lathe([(0.105, -0.78), (0.135, -0.45), (0.11, -0.05)], L)
    wrap(-0.76, -0.10, 0.13, 0.13, 7, 0.024, leather((0.26, 0.12, 0.05)))
    lathe([(0, -1.10), (0.12, -1.09), (0.20, -1.0), (0.21, -0.93), (0.13, -0.80), (0.12, -0.75)], I)
    torus(0.205, 0.022, (0, 0, -0.96), brass())


def spear():
    S = steel()
    I = dark()
    R = []
    for i in range(41):  # 槍頭：葉形，中脊隆起
        t = i / 40
        w = 0.33 * max(0.012, sin(pi * min(1, 0.18 + t * 0.82) ** 1.35))
        th = 0.095 * (1 - 0.75 * t)
        z = 1.35 + t * 1.35
        R.append([(-w, 0, z), (-w * 0.15, -th, z), (w * 0.15, -th, z), (w, 0, z), (w * 0.15, th, z), (-w * 0.15, th, z)])
    loft(R, S, smooth=False)
    lathe([(0.13, 0.80), (0.155, 0.86), (0.12, 0.95), (0.095, 1.30), (0.075, 1.5)], I)
    torus(0.135, 0.028, (0, 0, 0.86), brass())
    lathe([(0.095, -2.1), (0.10, -0.6), (0.095, 0.82)], wood())
    lathe([(0, -2.42), (0.05, -2.38), (0.12, -2.12), (0.12, -1.95)], I)
    wrap(-0.75, 0.0, 0.105, 0.105, 9, 0.024, leather((0.10, 0.045, 0.022)))
    red = mat('hair', (0.42, 0.02, 0.03), 0.75, 0, 0.6, 60, 0.4, (1, 1, 0.1))
    rng = random.Random(2)  # 紅纓
    for i in range(150):
        a = rng.random() * 2 * pi
        l = 0.38 + 0.22 * rng.random()
        q = 0.16 + 0.14 * rng.random()
        tube([(cos(a) * (0.12 + q * u**0.6), sin(a) * (0.12 + q * u**0.6), 0.80 - l * u * u - 0.06 * u) for u in [k / 7 for k in range(8)]], 0.011, red)


def staff():
    W = wood((0.17, 0.08, 0.035))
    g = brass()
    R = []
    for i in range(61):
        t = i / 60
        z = -2.3 + 3.35 * t
        r = 0.115 + 0.02 * sin(t * 23) + 0.018 * sin(t * 41 + 1) + 0.03 * t
        R.append([(cos(a) * r * (1 + 0.09 * sin(3 * a + t * 9)) + 0.05 * sin(t * 5), sin(a) * r + 0.03 * sin(t * 7), z) for a in [k / 28 * 2 * pi for k in range(28)]])
    loft(R, W)
    wrap(-0.7, 0.1, 0.16, 0.155, 8, 0.026, leather((0.06, 0.025, 0.015)))
    lathe([(0, -2.5), (0.13, -2.45), (0.165, -2.3), (0.16, -2.12), (0.13, -2.08)], g)
    lathe([(0.15, 0.86), (0.24, 0.92), (0.26, 1.02), (0.20, 1.12), (0.22, 1.18), (0.0, 1.2)], g)
    for i in range(4):  # 四根爪子抓住水晶
        a = i * pi / 2 + 0.5
        tube([(cos(a) * r, sin(a) * r, z) for r, z in [(0.18, 1.05), (0.36, 1.16), (0.46, 1.36), (0.46, 1.58), (0.38, 1.76), (0.27, 1.88)]], 0.05, g)
        ball(0.062, (cos(a) * 0.27, sin(a) * 0.27, 1.88), g, seg=16)
    m = rock('blue', (0.02, 0.20, 0.85), (0.03, 0.25, 1), 0.55, 0.06)
    R = [[(cos(k * pi / 3) * r, sin(k * pi / 3) * r, z) for k in range(6)] for r, z in ((0.02, 1.10), (0.31, 1.42), (0.33, 1.62), (0.02, 2.22))]
    loft(R, m, smooth=False, bevel=0.012)


def hammer():  # 長柄戰錘：錘面朝 -x，錘背是往下彎的尖嘴，頂端一根四稜刺，柄頭釘著鐵條
    W = wood((0.16, 0.075, 0.032))
    I = mat('iron2', (0.34, 0.36, 0.40), 0.36, 1, 0.30, 12, 0.30)
    S = steel()
    B = brass()
    box = lambda c, r, n=4, tw=pi / 4: [(c[0] + cos(k * 2 * pi / n + tw) * r, c[1] + sin(k * 2 * pi / n + tw) * r, c[2]) for k in range(n)]
    loft([box((0, 0, z), r, 8, pi / 8) for z, r in ((-2.5, 0.125), (0.4, 0.125), (1.6, 0.135))], W, auto=30, bevel=0.01)
    wrap(-1.75, -0.55, 0.142, 0.142, 13, 0.026, leather((0.10, 0.04, 0.02)))
    lathe([(0, -3.02), (0.05, -2.86), (0.10, -2.72), (0.17, -2.66), (0.165, -2.45), (0.14, -2.41)], I)
    for sx, sy in ((1, 0), (-1, 0), (0, 1), (0, -1)):  # 四面的鐵條與鉚釘
        w, d = (0.02, 0.055) if sx else (0.055, 0.02)
        cx, cy = sx * 0.145, sy * 0.145
        loft([[(cx + a * w, cy + b * d, z) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for z in (0.35, 1.6)], I, smooth=False, bevel=0.008)
        for z in (0.5, 0.85, 1.2):
            ball(0.036, (cx * 1.16, cy * 1.16, z), B, seg=16)
    loft([box((0, 0, z), r) for z, r in ((1.50, 0.27), (1.56, 0.32), (2.10, 0.32), (2.18, 0.24))], I, smooth=False, bevel=0.02)
    # 錘面：頸子收細，再往外張開，正面刻成四顆方釘
    q = lambda x, r: [(x, cos(k * pi / 4 + pi / 8) * r, 1.83 + sin(k * pi / 4 + pi / 8) * r) for k in range(8)]
    loft([q(-0.18, 0.24), q(-0.34, 0.20), q(-0.46, 0.22), q(-0.62, 0.37), q(-0.98, 0.40), q(-1.02, 0.37)], I, smooth=False, bevel=0.016)
    for y in (-0.14, 0.14):
        for z in (-0.14, 0.14):
            loft([[(x, y + a * r, 1.83 + z + b * r) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for x, r in ((-1.0, 0.125), (-1.12, 0.035))], S, smooth=False, bevel=0.008)
    R = []  # 尖嘴
    for i in range(15):
        t = i / 14
        r = 0.21 * (1 - t) ** 0.8 + 0.006
        R.append([(0.18 + 1.18 * t, cos(k * pi / 2) * r * 0.75, 1.86 - 0.34 * t * t + sin(k * pi / 2) * r) for k in range(4)])
    loft(R, S, smooth=False, bevel=0.006)
    loft([box((0, 0, z), r, 4, 0) for z, r in ((2.14, 0.13), (2.26, 0.15), (3.05, 0.008))], S, smooth=False, bevel=0.006)


def bell():  # 戰錘「震腦」用的銅鐘
    g = mat('bronze', (0.42, 0.24, 0.09), 0.36, 1, 0.35, 10, 0.35)
    lathe([(0.0, 1.08), (0.30, 1.06), (0.52, 0.92), (0.62, 0.62), (0.68, 0.1), (0.80, -0.42), (1.02, -0.82), (1.16, -0.98), (1.14, -1.06), (0.98, -1.02), (0.80, -0.7), (0.6, 0.0)], g, cap=False)
    for r, z in ((0.665, 0.46), (0.70, 0.02), (0.80, -0.40), (1.10, -0.92)):
        torus(r, 0.028, (0, 0, z), g)
    torus(0.24, 0.085, (0, 0, 1.24), dark(), rot=(pi / 2, 0, 0))
    ball(0.21, (0, 0, -1.10), dark())


def anvil():  # 戰錘「鐵砧」用的鐵砧
    I = mat('cast', (0.20, 0.21, 0.24), 0.40, 1, 0.45, 9, 0.35)
    slab = lambda R: loft([[(cx + a * w, b * d, z) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for cx, w, d, z in R], I, smooth=False, bevel=0.03)
    slab([(0, 0.95, 0.62, -1.0), (0, 0.95, 0.62, -0.80), (0, 0.62, 0.42, -0.62), (0, 0.46, 0.32, -0.30), (0, 0.50, 0.34, -0.05), (0.05, 0.85, 0.42, 0.18), (0.05, 0.95, 0.44, 0.62)])
    loft([[(x, cos(k * pi / 12) * r * 1.1, 0.62 - r * 0.9 + sin(k * pi / 12) * r * 0.9) for k in range(24)] for x, r in ((-0.86, 0.36), (-1.2, 0.30), (-1.6, 0.18), (-1.95, 0.03))], I)


def relic():  # 魔導具：黃銅渾天儀架著一塊紫魔石
    g = brass()
    S = steel()
    I = dark()
    H = [(r, h) for r, h in [(1.42, -0.11), (1.66, -0.11), (1.70, -0.05), (1.70, 0.05), (1.66, 0.11), (1.42, 0.11), (1.38, 0.05), (1.38, -0.05), (1.42, -0.11)]]
    lathe(H, g, axis='y', cap=False)  # 外圈：正面的刻度環
    for i in range(36):
        a = i * pi / 18
        l = 0.13 if i % 3 == 0 else 0.07
        tube([(cos(a) * r, -0.115, sin(a) * r) for r in (1.64, 1.64 - l)], 0.014, I)
    torus(1.18, 0.075, (0, 0, 0), S, rot=(rad(68), 0, rad(24)))
    torus(0.98, 0.065, (0, 0, 0), g, rot=(rad(14), rad(20), 0))
    for s in (-1, 1):  # 兩邊的轉軸
        ball(0.15, (s * 1.54, 0, 0), g)
        tube([(s * 1.45, 0, 0), (s * 1.16, 0, 0)], 0.05, I)
    lathe([(0, -2.28), (0.05, -2.20), (0.13, -1.98), (0.08, -1.84), (0.17, -1.76), (0.17, -1.66)], g)
    lathe([(0.17, 1.66), (0.17, 1.76), (0.08, 1.84), (0.10, 1.95), (0, 2.02)], g)
    m = rock('violet', (0.26, 0.06, 0.80), (0.42, 0.14, 1), 0.65, 0.06)
    R = [[(cos(k * pi / 3 + 0.3) * r, sin(k * pi / 3 + 0.3) * r, z) for k in range(6)] for r, z in ((0.02, -0.98), (0.44, -0.30), (0.46, 0.22), (0.02, 0.92))]
    loft(R, m, smooth=False, bevel=0.014)


def bow():
    W = wood((0.27, 0.12, 0.045))
    pts = []  # 弓臂在 xz 平面，弦在左側
    for i in range(81):
        u = i / 40 - 1
        q = abs(u)
        pts.append((0.80 - 1.28 * q**1.9 + 0.42 * max(0, q - 0.80) ** 1.2 * 2.2, 1.95 * (u - 0.10 * u * q), q))
    R = []
    for i, (x, z, q) in enumerate(pts):
        a = pts[max(0, i - 1)]
        b = pts[min(80, i + 1)]
        dx, dz = b[0] - a[0], b[1] - a[1]
        l = math.hypot(dx, dz)
        nx, nz = dz / l, -dx / l
        h = 0.115 * (1 - 0.5 * q) + 0.02
        d = 0.17 * (1 - 0.45 * q)
        R.append([(x + nx * cos(k) * h, sin(k) * d, z + nz * cos(k) * h) for k in [j / 20 * 2 * pi for j in range(20)]])
    loft(R, W)
    L = leather((0.07, 0.03, 0.018))
    mid = [p for p in pts if p[2] < 0.17]
    loft([[(x + cos(k) * 0.155, sin(k) * 0.20, z) for k in [j / 28 * 2 * pi for j in range(28)]] for x, z, _ in mid], L)
    for i in range(7):
        z = -0.27 + i * 0.09
        torus(0.165, 0.017, (0.795, 0, z), leather((0.24, 0.11, 0.05))).scale = (1, 1.25, 1)
    g = brass()
    for s in (0, 80):
        x, z, _ = pts[s]
        ball(0.095, (x, 0, z), mat('horn', (0.62, 0.52, 0.36), 0.35), (1, 1, 1.3))
    for s in (12, 68):
        x, z, _ = pts[s]
        ball(0.125, (x, 0, z), g, (1.1, 1.1, 0.45))
    a, b = pts[2], pts[78]
    tube([(a[0], 0, a[1]), (b[0], 0, b[1])], 0.022, mat('string', (0.80, 0.74, 0.60), 0.7))


def arrow():
    lathe([(0.052, -1.9), (0.056, 0), (0.052, 1.55)], wood((0.38, 0.22, 0.10)))
    S = steel()
    R = []
    for z, w, t in ((1.42, 0.06, 0.06), (1.50, 0.30, 0.03), (1.56, 0.27, 0.055), (2.15, 0.004, 0.01)):
        R.append([(-w, 0, z), (0, -t, z), (w, 0, z), (0, t, z)])
    loft(R, S, smooth=False)
    lathe([(0.06, 1.2), (0.085, 1.28), (0.075, 1.5)], dark())
    wrap(1.02, 1.2, 0.062, 0.062, 5, 0.014, leather((0.35, 0.03, 0.03)))
    red = mat('fea', (0.45, 0.03, 0.035), 0.8, 0, 0.9, 40, 0.35, (0.3, 1, 3))
    wh = mat('feb', (0.80, 0.76, 0.68), 0.8, 0, 0.9, 40, 0.2, (0.3, 1, 3))
    for k, m in ((0, red), (1, wh), (2, red)):
        a = k * 2 * pi / 3 + 0.5
        n = 26
        for i in range(n):  # 一根一根的羽枝
            t = i / n
            h = 0.34 * min(1, (1 - t) * 3.2) ** 0.7 * (0.80 + 0.2 * t if t < 0.9 else 0.9)
            z = -1.78 + t * 1.0
            r = 0.05
            v = [
                (cos(a) * r, sin(a) * r, z),
                (cos(a) * (r + h), sin(a) * (r + h), z - 0.20),
                (cos(a) * (r + h), sin(a) * (r + h), z - 0.165),
                (cos(a) * r, sin(a) * r, z + 0.046),
            ]
            o = mesh(v, [(0, 1, 2, 3)], m, smooth=False)
            q = o.modifiers.new('s', 'SOLIDIFY')
            q.thickness = 0.014
    lathe([(0, -1.98), (0.06, -1.97), (0.066, -1.86), (0.055, -1.8)], mat('nock', (0.62, 0.52, 0.36), 0.35))


def fist():
    """鋼手甲握拳：指節朝上，手背朝鏡頭"""
    S = steel()
    I = dark()
    g = brass()
    L = leather((0.10, 0.045, 0.022))
    D = leather((0.05, 0.025, 0.018))
    box = _box
    box((0, 0.08, 0.15), (0.74, 0.50, 0.72), D, 0.2)
    cyl([(0.60, 0.46, -0.62), (0.66, 0.50, -0.85), (0.80, 0.62, -1.45), (0.86, 0.68, -1.62), (0.84, 0.66, -1.66)], S, cap=False, auto=40)
    cyl([(0.87, 0.69, -1.52), (0.91, 0.73, -1.58), (0.90, 0.72, -1.68), (0.82, 0.64, -1.70)], g, auto=40)
    cyl([(0.64, 0.50, -0.76), (0.68, 0.54, -0.72), (0.68, 0.54, -0.56), (0.63, 0.49, -0.52)], L)
    for i, (z, w) in enumerate(((-0.42, 0.66), (-0.16, 0.72), (0.12, 0.76))):  # 手背的疊片
        cyl([(w, 0.56, z - 0.19), (w + 0.05, 0.60, z - 0.14), (w + 0.03, 0.59, z + 0.10), (w - 0.02, 0.54, z + 0.18)], S if i % 2 == 0 else I, auto=40)
    ball(0.17, (0, -0.60, -0.04), g, (1, 0.5, 1))
    torus(0.17, 0.03, (0, -0.60, -0.04), I, (pi / 2, 0, 0))
    for i in range(4):
        x = -0.57 + i * 0.38
        k = (0.94, 1.04, 1.0, 0.88)[i]
        box((x, -0.40, 0.60 * k), (0.175, 0.26, 0.20), S, 0.08, -0.5)
        box((x, -0.08, 0.86 * k), (0.172, 0.28, 0.17), S, 0.08, -0.1)
        box((x, 0.34, 0.72 * k), (0.168, 0.20, 0.26), I, 0.08, 0.3)
    for x, z, a, s in ((0.82, -0.02, 0.35, 0.20), (0.88, 0.32, -0.1, 0.17), (0.74, 0.60, -0.75, 0.14)):
        box((x, -0.18, z), (s * 0.85, s * 1.15, 0.20), S, 0.07, 0, a)


def _box(c, s, m, b=0.05, r=0, ry=0):
    v = [(x * s[0], y * s[1], z * s[2]) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    o = mesh(v, [(0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)], m)
    q = o.modifiers.new('b', 'BEVEL')
    q.width = b
    q.segments = 5
    q.limit_method = 'NONE'
    o.matrix_world = Matrix.Translation(c) @ Matrix.Rotation(r, 4, 'X') @ Matrix.Rotation(ry, 4, 'Y')
    return o


def core():
    m = rock('red', (0.42, 0.004, 0.014), (0.9, 0.01, 0.03), 0.10, 0.08)
    rng = random.Random(4)
    for x, y, dx, dy, r, L in (
        (0, 0, 0.05, -0.05, 0.40, 2.5),
        (0.42, 0.1, 0.62, 0.0, 0.30, 1.9),
        (-0.42, 0.05, -0.58, -0.05, 0.29, 1.75),
        (0.18, -0.35, 0.30, -0.40, 0.23, 1.25),
        (-0.22, -0.35, -0.25, -0.45, 0.20, 1.0),
        (0.62, -0.15, 1.15, -0.25, 0.17, 1.0),
        (-0.62, -0.1, -1.2, -0.2, 0.16, 0.95),
    ):
        crystal((x, y, -0.9), (dx, dy, 1), r, L, m, rng.random())
    rk = mat('rock', (0.075, 0.055, 0.055), 0.85, 0, 1, 6, 0.5)
    for i in range(16):
        a = i * 2.4
        q = 0.75 * math.sqrt(i / 16)
        _box((cos(a) * q * 1.25, sin(a) * q * 0.8, -0.98 + 0.1 * rng.random()), (0.26, 0.24, 0.17), rk, 0.09, rng.random() * 3, rng.random() * 3)


def salve():
    C = mat('clay', (0.33, 0.13, 0.06), 0.45, 0, 0.35, 7, 0.35, (1, 1, 4), coat=0.35)
    lathe(
        [
            (0, -1),
            (0.80, -1),
            (0.92, -0.93),
            (1.08, -0.5),
            (1.10, -0.05),
            (0.98, 0.32),
            (0.80, 0.50),
            (0.79, 0.58),
            (0.92, 0.66),
            (0.95, 0.74),
            (0.90, 0.80),
            (0.80, 0.78),
            (0.76, 0.62),
            (0.74, 0.55),
        ],
        C,
        cap=False,
    )
    O = mat('oint', (0.16, 0.42, 0.10), 0.28, 0, 0.35, 3, 0.25, coat=0.6, sss=0.3)
    R = []
    for i in range(26):  # 挖過的藥膏，中間捲起一個尖
        r = 0.78 * (1 - i / 25)
        R.append([(cos(a) * r + 0.05 * (1 - r), sin(a) * r, 0.66 + 0.20 * (1 - r / 0.78) ** 1.5 + 0.045 * sin(r * 17 - a)) for a in [k / 64 * 2 * pi for k in range(64)]])
    loft(R, O)
    rope = mat('rope', (0.52, 0.38, 0.20), 0.9, 0, 1, 40, 0.3)
    for z in (0.40, 0.47, 0.54):
        torus(0.90 if z < 0.45 else 0.85, 0.045, (0, 0, z), rope)
    tube([(0.25, -0.84, 0.46), (0.38, -1.0, 0.25), (0.30, -1.10, -0.05), (0.36, -1.12, -0.2)], 0.04, rope)
    tube([(0.2, -0.86, 0.46), (0.10, -1.02, 0.2), (0.12, -1.12, -0.12)], 0.04, rope)
    ball(0.09, (0.22, -0.90, 0.46), rope)
    lathe([(0.0, 0), (0.30, 0), (0.30, 0.025), (0.0, 0.03)], mat('wax', (0.75, 0.66, 0.46), 0.6), axis='y', at=(-0.30, -1.10, -0.32)).matrix_world = Matrix.Rotation(
        -0.22, 4, 'Z'
    )


def horn(at, sz, turn, r0, root, s=1, bend=0, m=None):
    """一根彎牙：根部深色、往尖端變白，帶縱向裂紋"""
    m = bpy.data.materials.get('ivory') or grad('ivory', root)
    R = []
    N = 48
    for i in range(N + 1):
        t = i / N
        a = pi * (1.08 - turn * t)
        c = (at[0] + sz[0] * cos(a), at[2] + sz[1] * sin(a))
        r = max(0.008, r0 * (1 - t**1.5) ** 0.8 * (1 + 0.10 * max(0, 1 - t * 9)))
        R.append([(c[0] + cos(k) * r * cos(a), at[1] + sin(k) * r * 0.85 + bend * t * t, c[1] + cos(k) * r * sin(a)) for k in [j / 30 * 2 * pi for j in range(30)]])
    o = loft(R, m)
    at_ = o.data.color_attributes.new('t', 'FLOAT_COLOR', 'POINT')
    for i, q in enumerate(at_.data):
        t = (i // 30) / N
        q.color = (t, t, t, 1)
    return o


def grad(name, root):
    m = mat(name, (0.72, 0.62, 0.44), 0.30, 0, 0.35, 7, 0.16, (1, 1, 1), coat=0.3)
    N = m.node_tree
    b = N.nodes['Principled BSDF']
    src = b.inputs['Base Color'].links[0].from_socket
    a = N.nodes.new('ShaderNodeVertexColor')
    a.layer_name = 't'
    r = N.nodes.new('ShaderNodeValToRGB')
    e = r.color_ramp.elements
    e[0].color = (*root, 1)
    e[1].color = (1, 1, 1, 1)
    e[0].position = 0.03
    e[1].position = 0.42
    x = N.nodes.new('ShaderNodeMix')
    x.data_type = 'RGBA'
    x.blend_type = 'MULTIPLY'
    x.inputs[0].default_value = 1
    N.links.new(a.outputs[0], r.inputs[0])
    N.links.new(src, x.inputs[6])
    N.links.new(r.outputs[0], x.inputs[7])
    N.links.new(x.outputs[2], b.inputs['Base Color'])
    return m


def tusk():
    horn((0, 0, 0), (1.3, 1.5), 0.80, 0.40, (0.22, 0.05, 0.03))
    T = teal()
    rng = random.Random(3)
    fl = mat('gum', (0.20, 0.035, 0.03), 0.45, 0, 1, 8, 0.5, coat=0.4)
    ball(0.47, (-1.27, 0, -0.32), fl, (1, 0.92, 0.62))
    for i in range(7):
        t = 0.30 + 0.045 * i
        a = pi * (1.08 - 0.80 * t)
        crystal(
            (1.3 * cos(a) + 0.2 * rng.uniform(-1, 1), -0.28, 1.5 * sin(a) + 0.2 * rng.uniform(-1, 1)),
            (rng.uniform(-0.6, 0.6), -1, rng.uniform(-0.2, 0.9)),
            0.05 + 0.04 * rng.random(),
            0.24,
            T,
            rng.random(),
        )


def claw():
    for x, y, s in ((-0.95, 0.35, 0.92), (0, 0, 1), (0.95, -0.30, 0.90)):
        horn((x + 0.4, y, 0), (1.0 * s, 1.55 * s), 0.66, 0.31 * s, (0.03, 0.018, 0.014))
    F = mat('pad', (0.03, 0.018, 0.014), 0.7, 0, 1, 10, 0.6)
    for x, y, s in ((-0.95, 0.35, 0.92), (0, 0, 1), (0.95, -0.30, 0.90)):
        ball(0.40 * s, (x + 0.4 - 0.97 * s, y, -0.42 * s), F, (1, 0.95, 0.72))
    T = teal()
    crystal((-0.40, -0.32, 0.25), (-0.2, -1, 0.6), 0.07, 0.3, T)
    crystal((0.62, -0.58, 0.05), (0.1, -1, 0.7), 0.06, 0.26, T)


def furmat(name, stops, axis='x', rough=0.5):
    """毛的顏色：依位置漸層。axis x＝離背脊多遠，z＝高度"""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    N = m.node_tree
    b = N.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value = rough
    b.inputs['Specular IOR Level'].default_value = 0.35
    tc = N.nodes.new('ShaderNodeTexCoord')
    sp = N.nodes.new('ShaderNodeSeparateXYZ')
    no = N.nodes.new('ShaderNodeTexNoise')
    no.inputs['Scale'].default_value = 5
    ab = N.nodes.new('ShaderNodeMath')
    ab.operation = 'ABSOLUTE' if axis == 'x' else 'ADD'
    ab.inputs[1].default_value = 0
    ad = N.nodes.new('ShaderNodeMath')
    ad.operation = 'MULTIPLY_ADD'
    ad.inputs[1].default_value = 0.5
    r = N.nodes.new('ShaderNodeValToRGB')
    e = r.color_ramp.elements
    e[0].position = stops[0][0]
    e[0].color = (*stops[0][1], 1)
    e[1].position = stops[-1][0]
    e[1].color = (*stops[-1][1], 1)
    for p, c in stops[1:-1]:
        e.new(p).color = (*c, 1)
    L = N.links.new
    L(tc.outputs['Object'], sp.inputs[0])
    L(tc.outputs['Object'], no.inputs['Vector'])
    L(sp.outputs[0 if axis == 'x' else 2], ab.inputs[0])
    L(no.outputs[0], ad.inputs[0])
    L(ab.outputs[0], ad.inputs[2])
    L(ad.outputs[0], r.inputs[0])
    L(r.outputs[0], b.inputs['Base Color'])
    return m


def fur(o, m, n, length, lay=(0, 0, -1), rad_=0.010, seed=1, kids=14, rand=0.35):
    o.data.materials.append(m)
    o.modifiers.new('fur', 'PARTICLE_SYSTEM')
    ps = o.particle_systems[-1]
    p = ps.settings
    ps.seed = seed
    p.type = 'HAIR'
    p.count = n
    p.hair_length = length
    p.hair_step = 5
    p.render_step = 4
    p.material = len(o.data.materials)
    p.normal_factor = 0.010
    p.object_align_factor = tuple(0.02 * v for v in lay)
    p.brownian_factor = 0.004
    p.factor_random = 0.004 * rand * 3
    p.child_type = 'INTERPOLATED'
    p.rendered_child_count = p.child_percent = kids
    p.clump_factor = 0.45
    p.roughness_2 = 0.05 * length / 0.3
    p.roughness_endpoint = 0.03
    p.child_length = 1
    p.root_radius = rad_ / 0.01
    p.tip_radius = 0.1
    p.radius_scale = 0.01
    return o


def skin(edge):
    return mat('raw', edge, 0.7, 0, 0.6, 9, 0.35)


def pelt_mesh(m, big=1):
    """攤開的獸皮：身體、四條腿、脖子。先算高度場，正的地方才有皮"""
    n = 110
    seg = lambda px, pz, ax, az, bx, bz: (lambda t: math.hypot(px - ax - (bx - ax) * t, pz - az - (bz - az) * t))(
        max(0, min(1, ((px - ax) * (bx - ax) + (pz - az) * (bz - az)) / ((bx - ax) ** 2 + (bz - az) ** 2)))
    )

    def f(x, z):
        x = abs(x)
        w = 0.03 * sin(x * 17 + z * 11) + 0.025 * sin(z * 23 - x * 7)
        return (
            max(
                1 - math.hypot(x / (0.86 - 0.10 * cos(z * 2.4)), z / 1.32),
                (0.27 - seg(x, z, 0.5, 0.85, 1.30, 1.12)) * 2,
                (0.29 - seg(x, z, 0.5, -0.95, 1.22, -1.42)) * 2,
                (0.30 - seg(x, z, 0, 1.1, 0, 1.62)) * 2,
                (0.09 - seg(x, z, 0, -1.2, 0.0, -1.75)) * 2,
            )
            + w
        )

    v = []
    ix = {}
    fs = []
    g = lambda i, j: (-1.7 + 3.4 * i / n, -1.95 + 3.9 * j / n)
    for i in range(n + 1):
        for j in range(n + 1):
            x, z = g(i, j)
            if f(x, z) > -0.05:
                for _ in range(4):  # 邊緣的點推到輪廓線上，邊才不會是鋸齒
                    q = f(x, z)
                    if q >= 0:
                        break
                    gx = (f(x + 0.004, z) - q) / 0.004
                    gz = (f(x, z + 0.004) - q) / 0.004
                    l = max(0.2, gx * gx + gz * gz)
                    x -= q * gx / l
                    z -= q * gz / l
                ix[i, j] = len(v)
                v.append((x, 0.16 * x * x + 0.05 * sin(z * 3 + x * 2) - 0.05 * sin(x * 5), z))
    for i in range(n):
        for j in range(n):
            q = [ix.get(k) for k in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
            if None not in q:
                fs.append(q)
    me = bpy.data.meshes.new('m')
    me.from_pydata(v, [], fs)
    me.validate()
    o = bpy.data.objects.new('o', me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = True
    if sum(p.normal.y for p in me.polygons) > 0:
        me.flip_normals()
    return o


def backing(edge):
    o = pelt_mesh(skin(edge))
    o.location = (0, 0.05, 0)
    o.scale = (1.05, 1, 1.04)
    q = o.modifiers.new('s', 'SOLIDIFY')
    q.thickness = 0.05


def pelt():
    backing((0.50, 0.38, 0.28))
    fur(
        pelt_mesh(skin((0.10, 0.10, 0.11))),
        furmat('wolf', [(0.22, (0.045, 0.05, 0.06)), (0.55, (0.20, 0.21, 0.235)), (1.0, (0.40, 0.40, 0.40)), (1, (0.62, 0.60, 0.56))]),
        2600,
        0.24,
    )


def bearskin():
    backing((0.45, 0.29, 0.19))
    fur(pelt_mesh(skin((0.05, 0.03, 0.02))), furmat('bear', [(0.22, (0.018, 0.010, 0.007)), (0.6, (0.075, 0.036, 0.018)), (1, (0.17, 0.088, 0.045))]), 2800, 0.27)
    T = teal()
    rng = random.Random(8)
    for i in range(13):
        z = 1.05 - i * 0.17
        crystal(
            (rng.uniform(-0.16, 0.16), -0.06, z),
            (rng.uniform(-0.5, 0.5), -1, 0.55 + rng.uniform(-0.2, 0.4)),
            0.075 + 0.05 * rng.random(),
            0.42 + 0.26 * rng.random(),
            T,
            rng.random(),
        )


def hide():
    backing((0.62, 0.42, 0.26))
    fur(
        pelt_mesh(skin((0.17, 0.085, 0.045))),
        furmat('boar', [(0.2, (0.022, 0.013, 0.009)), (0.42, (0.10, 0.045, 0.022)), (1, (0.27, 0.14, 0.065))], rough=0.4),
        1500,
        0.17,
        kids=9,
    )


def fang():
    """狼的耳朵和尾巴尖"""
    F = furmat('ear', [(0, (0.17, 0.18, 0.20)), (0.75, (0.20, 0.21, 0.235)), (1, (0.03, 0.03, 0.035))], 'z')
    v = []
    f = []
    A = 24
    B = 26
    pk = mat('inner', (0.42, 0.20, 0.17), 0.6, 0, 0.3, 8, 0.2, sss=0.2)
    for i in range(B + 1):
        t = i / B
        w = 0.62 * (1 - t) ** 0.62 * (1 - 0.25 * max(0, 0.3 - t)) + 0.01
        for j in range(A + 1):
            u = j / A * 2 - 1
            v.append((-0.80 + w * u, 0.30 * (1 - u * u) * (1 - t) + 0.02, -0.75 + 1.55 * t))
    for i in range(B):
        for j in range(A):
            q = i * (A + 1) + j
            f.append((q, q + 1, q + A + 2, q + A + 1))
    o = mesh(v, f, pk)
    q = o.modifiers.new('s', 'SOLIDIFY')
    q.thickness = 0.03
    b = mesh([(x, y + 0.06, z) for x, y, z in v], f, mat('eb', (0.12, 0.12, 0.135), 0.8))
    if sum(p.normal.y for p in b.data.polygons) < 0:
        b.data.flip_normals()
    fur(b, F, 1500, 0.15, (0, 0, 1), kids=12)
    rim = []  # 耳緣的毛往內蓋住粉紅色
    for s in (0, 1):
        pts = [v[i * (A + 1) + (A if s else 0)] for i in range(B + 1)]
        c = mesh(
            [(x + (-1 if s else 1) * d, y - 0.03 - 0.02 * e, z) for x, y, z in pts for d, e in ((-0.03, 0), (0.09, 1))],
            [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(B)],
            mat('er', (0.12, 0.12, 0.135), 0.8),
        )
        if sum(p.normal.y for p in c.data.polygons) > 0:
            c.data.flip_normals()
        fur(c, F, 420, 0.17, (-0.8 if s else 0.8, 0, 0.8), kids=12)
    prof = [(0.02, -1.05), (0.20, -0.95), (0.33, -0.55), (0.36, -0.1), (0.30, 0.35), (0.17, 0.75), (0.02, 1.0)]
    t = lathe([(r, z) for r, z in prof], mat('tb', (0.14, 0.14, 0.15), 0.8), at=(0.75, 0, 0), auto=180)
    fur(
        t,
        furmat('tail', [(0, (0.09, 0.095, 0.11)), (0.55, (0.22, 0.23, 0.25)), (0.80, (0.80, 0.77, 0.71)), (1, (0.85, 0.82, 0.76))], 'z'),
        2300,
        0.30,
        (0, 0, 1.3),
        kids=14,
    )
    tube([(0.75 + 0.0 * k, -0.0, -1.05 - 0.12 * k) for k in (0, 1)], 0.10, mat('bone', (0.62, 0.40, 0.32), 0.5))


def wing():
    """蝙蝠翼：前臂、三根指骨、半透明的膜"""
    M = mat('memb', (0.13, 0.035, 0.045), 0.42, 0, 0.9, 7, 0.55, (1, 1, 1), coat=0.25, sss=0.15)
    B = mat('arm', (0.16, 0.075, 0.07), 0.6, 0, 0.8, 14, 0.4)
    N = M.node_tree
    root = (-1.25, 0.70)
    wrist = (-0.35, 1.35)
    tips = [(1.75, 0.55), (1.30, -0.62), (0.35, -1.25), (-0.85, -1.15)]
    col = []
    fing = lambda T, u: (
        wrist[0] + (T[0] - wrist[0]) * u + 0.16 * sin(pi * u) * (1 if T[0] > 0 else 0.3),
        wrist[1] + (T[1] - wrist[1]) * u + 0.20 * sin(pi * u) * (T[0] > -0.5),
    )
    arm = lambda u: (root[0] + (wrist[0] - root[0]) * u, root[1] + (wrist[1] - root[1]) * u)

    def sheet(a, b, sag):
        v = []
        f = []
        U = 30
        V = 22
        for i in range(U + 1):
            u = i / U
            p, q = a(u), b(u)
            for j in range(V + 1):
                w = j / V
                k = sag * sin(pi * w) * u**3
                v.append(
                    (
                        p[0] + (q[0] - p[0]) * w - k * 0.55 * (p[0] * 0.5 + q[0] * 0.5 - wrist[0]) * 0.8,
                        0.13 * sin(pi * w) * (0.3 + u) + 0.012 * sin(w * 30 + u * 8),
                        p[1] + (q[1] - p[1]) * w + k,
                    )
                )
        for i in range(U):
            for j in range(V):
                s = i * (V + 1) + j
                f.append((s, s + 1, s + V + 2, s + V + 1))
        o = mesh(v, f, M)
        q = o.modifiers.new('s', 'SOLIDIFY')
        q.thickness = 0.02

    for i in range(3):
        sheet(lambda u, T=tips[i]: fing(T, u), lambda u, T=tips[i + 1]: fing(T, u), 0.30)
    sheet(lambda u: fing(tips[3], u), lambda u: (wrist[0] + (root[0] - 0.25 - wrist[0]) * u, wrist[1] + (root[1] - 0.75 - wrist[1]) * u), 0.16)
    for T in tips:
        tube([(fing(T, k / 16)[0], -0.05, fing(T, k / 16)[1]) for k in range(17)], 0.038, B)
        ball(0.05, (T[0], -0.05, T[1]), B, seg=16)
    R = []
    for i in range(25):
        t = i / 24
        x, z = arm(t)
        r = 0.10 + 0.07 * (1 - t) ** 2 + 0.05 * max(0, 1 - abs(t - 1) * 7) + 0.03 * sin(t * 9)
        R.append([(x + cos(a) * r * -0.6, -0.05 + sin(a) * r, z + cos(a) * r * 0.8) for a in [k / 20 * 2 * pi for k in range(20)]])
    loft(R, B)
    ball(0.15, (wrist[0], -0.05, wrist[1]), B)
    ball(0.19, (root[0] - 0.02, -0.05, root[1] - 0.02), mat('raw', (0.30, 0.05, 0.04), 0.4, 0, 1, 9, 0.5, coat=0.4), (1, 0.9, 0.9))
    c = loft(
        [
            [
                (wrist[0] + 0.10 * t - 0.05 + cos(a) * 0.065 * (1 - t) ** 0.8 + 0.10 * t * t, -0.10 + sin(a) * 0.06 * (1 - t) ** 0.8, wrist[1] + 0.08 + 0.42 * t)
                for a in [k / 16 * 2 * pi for k in range(16)]
            ]
            for t in [i / 12 for i in range(13)]
        ],
        mat('cl', (0.60, 0.50, 0.36), 0.3),
    )
    T = teal()
    rng = random.Random(6)
    for _ in range(9):
        x = rng.uniform(-0.4, 0.9)
        crystal(
            (x, 0.02, 0.55 - 0.5 * x * rng.random() - 0.7 * rng.random()),
            (rng.uniform(-0.6, 0.6), -1, rng.uniform(-0.2, 0.6)),
            0.035 + 0.025 * rng.random(),
            0.16,
            T,
            rng.random(),
        )

# ---------- 護具：沒有人穿著的上半身，正面朝 -y ----------
BODY = [(-1.22, 0.74, 0.46), (-0.85, 0.66, 0.42), (-0.50, 0.61, 0.38), (-0.15, 0.68, 0.43), (0.20, 0.80, 0.50), (0.50, 0.86, 0.50), (0.78, 0.84, 0.42), (0.96, 0.66, 0.34), (1.08, 0.40, 0.27), (1.16, 0.30, 0.25)]


def body(z, a, out=0.0):
    """軀幹表面上的一點：高度 z、繞一圈的角度 a（-90 度是正前方），往外推 out"""
    i = max(j for j in range(len(BODY) - 1) if BODY[j][0] <= max(z, BODY[0][0]))
    q = min(1, max(0, (z - BODY[i][0]) / (BODY[i + 1][0] - BODY[i][0])))
    q = q * q * (3 - 2 * q)
    w, d = [BODY[i][k] + (BODY[i + 1][k] - BODY[i][k]) * q + out for k in (1, 2)]
    e = lambda v: math.copysign(abs(v) ** 0.85, v)
    return (e(cos(a)) * w, e(sin(a)) * d, z)


def torso(m, z0, z1, out=0.0, n=40, flare=0.0, **k):
    zs = [z0 + (z1 - z0) * i / n for i in range(n + 1)]
    return loft([[body(z, j / 72 * 2 * pi, out + flare * max(0, (-0.5 - z)) ** 1.5) for j in range(72)] for z in zs], m, cap=False, **k)


def sleeve(m, s, l, r=0.33, drop=1.05, out=0.0):
    """袖子：從肩膀往外下方，s 是左右，l 是長度"""
    R = []
    for i in range(-5, 13):
        t = i / 12
        c = (s * (0.66 + l * t * 0.62), 0.02, 0.70 - l * t * drop * 0.78 - 0.55 * min(0, t) ** 2)
        q = r * (1 - 0.18 * max(0, t)) + out
        R.append([(c[0] + s * cos(a) * q * 0.78, c[1] + sin(a) * q, c[2] + cos(a) * q * 0.62) for a in [k / 36 * 2 * pi for k in range(36)]])
    loft(R, m, cap=False)
    return R


def lining(col=(0.012, 0.010, 0.010)):
    torso(mat('in', col, 0.9), -1.18, 1.10, -0.05)


def strap(z0, z1, a0, a1, w, out, m):
    """貼著身體的一條帶子，從 (z0, a0) 到 (z1, a1)"""
    R = []
    for i in range(41):
        t = i / 40
        z, a = z0 + (z1 - z0) * t, a0 + (a1 - a0) * t
        R.append([body(z + w, a, out), body(z + w * 0.8, a, out + 0.035), body(z - w * 0.8, a, out + 0.035), body(z - w, a, out)])
    loft(R, m, smooth=False, bevel=0.008)


def rivet(z, a, out, m, r=0.032):
    ball(r, body(z, a, out), m, (1, 0.7, 1), 16)


def cloth():  # 冒險者服：麻布衣，領口綁繩，腰上一條皮帶
    M = mat('linen', (0.34, 0.27, 0.17), 0.95, 0, 0.8, 9, 0.35, (5, 5, 1.2))
    D = mat('blue', (0.045, 0.075, 0.15), 0.95, 0, 0.8, 9, 0.35, (5, 5, 1.2))
    lining()
    o = torso(M, -1.2, 1.12, 0.0, 60, 0.35)
    for v in o.data.vertices:      # 布的皺褶：腰上面和下襬比較多
        z, a = v.co.z, math.atan2(v.co.y, v.co.x)
        k = 0.016 + 0.05 * max(0, -0.45 - z) + 0.018 * math.exp(-((z + 0.25) ** 2) * 14)
        q = 1 + k * sin(a * 11 + 3 * sin(z * 4)) + 0.010 * sin(z * 17 + a * 5)
        v.co.x *= q
        v.co.y *= q
    for s in (-1, 1):
        R = sleeve(M, s, 0.72, 0.34)
        tube(R[-1] + [R[-1][0]], 0.035, D)
    for s in (-1, 1):
        tube([body(1.12 - 0.62 * t, -pi / 2 + s * 0.42 * (1 - t) ** 0.8, 0.02) for t in [i / 24 for i in range(25)]], 0.045, D)
    v = [body(1.14 - 0.62 * t, -pi / 2 + q * 0.40 * (1 - t) ** 0.8, 0.008) for t in [i / 16 for i in range(17)] for q in (-1, 0, 1)]
    mesh(v, [(i * 3 + j, i * 3 + j + 1, i * 3 + j + 4, i * 3 + j + 3) for i in range(16) for j in range(2)], mat('gap', (0.02, 0.015, 0.012), 0.9))
    C = leather((0.30, 0.16, 0.07))
    for i in range(4):
        z = 0.98 - i * 0.12
        g = 0.42 * (1 - (1.12 - z) / 0.62) ** 0.8 if z > 0.5 else 0
        tube([body(z, -pi / 2 - g, 0.05), body(z - 0.05, -pi / 2, 0.06), body(z - 0.10, -pi / 2 + g * 0.8, 0.05)], 0.018, C)
    L = leather((0.20, 0.09, 0.035))
    strap(-0.50, -0.50, 0, 2 * pi, 0.095, 0.045, L)
    B = brass()
    for x in (-0.13, 0.13):
        tube([(x, -0.50, -0.63), (x, -0.50, -0.37)], 0.026, B)
    for z in (-0.63, -0.37):
        tube([(-0.13, -0.50, z), (0.13, -0.50, z)], 0.026, B)


def harness():  # 皮甲：煮硬的厚皮，肩、肘、胸口補鐵片
    M = mat('boil', (0.17, 0.075, 0.030), 0.42, 0, 0.9, 12, 0.5, coat=0.25)
    E = leather((0.055, 0.028, 0.016))
    I = dark()
    S = steel()
    lining()
    torso(M, -0.55, 1.06, 0.03)
    for i in range(3):      # 腰下面三層皮片
        z = -0.48 - i * 0.24
        torso(M, z - 0.30, z, 0.055 + 0.03 * (3 - i), 6, 0.25)
        for j in range(15):
            rivet(z - 0.05, -pi + j / 14 * pi, 0.075 + 0.03 * (3 - i), S, 0.026)
    strap(1.06, 1.06, 0, 2 * pi, 0.05, 0.045, E)
    for s in (-1, 1):
        for i in range(3):      # 肩膀一片疊一片
            R = []
            for t in [k / 10 for k in range(11)]:
                c = (s * (0.60 + 0.055 * i), 0.0, 0.80 - 0.17 * i)
                q = 0.38 + 0.015 * i
                R.append([(c[0] + s * sin(t * 1.95) * q * 0.95, c[1] + cos(b) * q * (0.86 + 0.14 * t) * 1.02, c[2] + cos(t * 1.95) * q * 0.62 * (0.55 + 0.45 * sin(b))) for b in [j / 24 * pi for j in range(25)]])
            v = [p for r in R for p in r]
            mesh(v, [(a * 25 + b, a * 25 + b + 1, a * 25 + b + 26, a * 25 + b + 25) for a in range(10) for b in range(24)], I if i == 0 else M, sub=1)
        strap(0.98, 0.05, -pi / 2 + s * 0.62, -pi / 2 + s * 0.50, 0.0, 0.05, E)
        tube([body(1.0 - 1.25 * t, -pi / 2 + s * (0.70 - 0.05 * t), 0.075) for t in [i / 24 for i in range(25)]], 0.030, E)
    v = []      # 胸口的鐵片
    for i in range(13):
        t = i / 12
        for j in range(13):
            u = j / 12 * 2 - 1
            v.append(body(0.68 - 0.52 * t, -pi / 2 + u * (0.46 - 0.18 * t * t), 0.10 - 0.02 * u * u))
    mesh(v, [(a * 13 + b, a * 13 + b + 1, a * 13 + b + 14, a * 13 + b + 13) for a in range(12) for b in range(12)], I)
    for z, u in [(0.63, 0.40), (0.63, -0.40), (0.22, 0.24), (0.22, -0.24), (0.42, 0.37), (0.42, -0.37)]:
        rivet(z, -pi / 2 + u, 0.11, S, 0.035)
    strap(-0.42, -0.42, 0, 2 * pi, 0.10, 0.15, E)
    B = brass()
    for x in (-0.14, 0.14):
        tube([(x, -0.62, -0.55), (x, -0.62, -0.29)], 0.028, B)
    for z in (-0.55, -0.29):
        tube([(-0.14, -0.62, z), (0.14, -0.62, z)], 0.028, B)


def links(f, nu, nv, r, m):
    """在表面 f(u, v) 上鋪滿鐵環，一排一排交錯，兩排往相反方向斜"""
    V, F = [], []
    A, C = 12, 6
    for j in range(nv):
        for i in range(nu):
            u, w = (i + 0.5 * (j % 2)) / nu, (j + 0.5) / nv
            p = Vector(f(u, w))
            du = (Vector(f(u + 0.004, w)) - Vector(f(u - 0.004, w))).normalized()
            dv = (Vector(f(u, min(1, w + 0.004))) - Vector(f(u, max(0, w - 0.004)))).normalized()
            n = du.cross(dv).normalized()
            x = (du + n * (0.42 if j % 2 else -0.42)).normalized()
            y = dv
            k = x.cross(y).normalized()
            b = len(V)
            for a in range(A):
                q = a / A * 2 * pi
                o = x * cos(q) + y * sin(q)
                for c in range(C):
                    h = c / C * 2 * pi
                    V.append(tuple(p + o * (r + cos(h) * r * 0.21) + k * sin(h) * r * 0.21))
            for a in range(A):
                for c in range(C):
                    F.append((b + a * C + c, b + (a + 1) % A * C + c, b + (a + 1) % A * C + (c + 1) % C, b + a * C + (c + 1) % C))
    me = bpy.data.meshes.new('links')
    me.from_pydata(V, [], F)
    me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = True
    o = bpy.data.objects.new('links', me)
    bpy.context.scene.collection.objects.link(o)


def hauberk():  # 鎖子甲：鐵環一個扣一個，領口、袖口、下襬有皮邊
    S = mat('ring', (0.62, 0.64, 0.68), 0.34, 1, 0.1, 30, 0.35)
    lining((0.02, 0.016, 0.013))
    torso(mat('pad', (0.035, 0.026, 0.020), 0.95), -1.2, 1.08, 0.0)
    fl = lambda z: 0.035 + 0.30 * max(0, -0.5 - z) ** 1.5
    links(lambda u, v: body(-1.24 + 2.32 * v, pi + u * pi, fl(-1.24 + 2.32 * v)), 34, 58, 0.040, S)
    for s in (-1, 1):
        R = sleeve(mat('pad2', (0.035, 0.026, 0.020), 0.95), s, 0.80, 0.33)

        def arm(u, v, s=s):
            t = v * 1.36 - 0.36
            q = 0.33 * (1 - 0.18 * max(0, t)) + 0.03
            a = -pi / 2 + (u - 0.5) * 1.9 * pi
            return (s * (0.66 + 0.80 * t * 0.62) + s * cos(a) * q * 0.78, 0.02 + sin(a) * q, 0.70 - 0.80 * t * 1.05 * 0.78 - 0.55 * min(0, t) ** 2 + cos(a) * q * 0.62)

        links(arm, 30, 23, 0.040, S)
        tube(R[-1] + [R[-1][0]], 0.045, leather((0.13, 0.06, 0.028)))
    L = leather((0.13, 0.06, 0.028))
    tube([body(1.10, a / 48 * 2 * pi, 0.03) for a in range(49)], 0.050, L)
    strap(-0.50, -0.50, 0, 2 * pi, 0.075, 0.07, L)
    B = brass()
    for x in (-0.11, 0.11):
        tube([(x, -0.53, -0.61), (x, -0.53, -0.39)], 0.024, B)
    for z in (-0.61, -0.39):
        tube([(-0.11, -0.53, z), (0.11, -0.53, z)], 0.024, B)


def cuirass():  # 鐵甲：胸甲中間有稜，肩甲一片疊一片，腰下面是裙甲
    S = mat('plate', (0.58, 0.61, 0.67), 0.24, 1, 0.12, 5, 0.18)
    E = mat('edge', (0.30, 0.31, 0.35), 0.34, 1, 0.2, 14, 0.3)
    B = brass()
    lining()
    R = []
    for i in range(41):
        z = -0.50 + 1.46 * i / 40
        r = []
        for j in range(72):
            a = j / 72 * 2 * pi
            x, y, _ = body(z, a, 0.05)
            f = max(0, -sin(a)) ** 6
            bulge = 0.16 * math.exp(-((z - 0.10) ** 2) * 5)
            r.append((x, y - f * bulge - 0.07 * math.exp(-(x / 0.05) ** 2) * max(0, -sin(a)) * min(1, (z + 0.55) * 2), z))
        R.append(r)
    loft(R, S, cap=False)
    for q, m in ((0, E), (-1, E)):
        tube(R[q] + [R[q][0]], 0.040, m)
    for s in (-1, 1):      # 胸甲兩側的壓槽
        for k in (0.0, 0.11):
            q = []
            for i in range(25):
                t = i / 24
                z, a = 0.74 - 0.62 * t - k, -pi / 2 + s * (0.22 + 0.72 * t ** 1.6)
                x, y, _ = body(z, a, 0.055)
                q.append((x, y - max(0, -sin(a)) ** 6 * 0.16 * math.exp(-((z - 0.10) ** 2) * 5), z))
            tube(q, 0.013, E)
    for i in range(4):      # 裙甲
        z = -0.46 - i * 0.18
        torso(S, z - 0.23, z, 0.075 + 0.025 * i, 5, 0.42)
        c = [body(z - 0.23, j / 72 * 2 * pi, 0.080 + 0.025 * i + 0.42 * max(0, -0.5 - z + 0.23) ** 1.5) for j in range(73)]
        tube(c, 0.018, E)
        for u in (-0.95, -0.35, 0.35, 0.95):
            rivet(z - 0.10, -pi / 2 + u, 0.10 + 0.025 * i + 0.42 * max(0, -0.4 - z) ** 1.5, B, 0.030)
    lathe([(0.60, 0.86), (0.46, 0.98), (0.33, 1.06), (0.30, 1.14), (0.33, 1.20)], S)      # 護喉
    torus(0.33, 0.028, (0, 0, 1.20), E)
    for s in (-1, 1):
        for i in range(4):
            g = []
            c = (s * (0.60 + 0.045 * i), 0.0, 0.84 - 0.17 * i)
            q = 0.45 - 0.012 * i
            for t in [k / 12 for k in range(13)]:
                g.append([(c[0] + s * sin(t * 2.0) * q * 0.92, cos(b) * q * (0.80 + 0.20 * t), c[2] + cos(t * 2.0) * q * 0.66 * (0.50 + 0.50 * sin(b))) for b in [j / 28 * pi for j in range(29)]])
            v = [p for r in g for p in r]
            mesh(v, [(a * 29 + b, a * 29 + b + 1, a * 29 + b + 30, a * 29 + b + 29) for a in range(12) for b in range(28)], S, sub=1)
            tube([(p[0], p[1], p[2]) for p in g[-1]], 0.022, E)
            ball(0.034, (c[0] + s * q * 0.74, -q * 0.62, c[2] + 0.02), B, (1, 0.7, 1), 16)


FAT = {'spear': 1.35, 'staff': 1.25, 'arrow': 1.4, 'hammer': 1.25}  # 截面加粗，縮成按鍵大小才看得清楚
JOB = {
    'sword': (sword, (16, 0, 0)),
    'dagger': (dagger, (16, 0, 0)),
    'spear': (spear, (12, 0, 0)),
    'staff': (staff, (12, 0, 0)),
    'hammer': (hammer, (12, 0, 0)),
    'bell': (bell, (16, 0, 0)),
    'anvil': (anvil, (20, 0, 28)),
    'relic': (relic, (10, 0, -14)),
    'cloth': (cloth, (8, 0, -18)),
    'leather': (harness, (8, 0, -18)),
    'mail': (hauberk, (8, 0, -18)),
    'plate': (cuirass, (8, 0, -18)),
    'arrow': (arrow, (12, 0, 0)),
    'bow': (bow, (8, 0, 0)),
    'fist': (fist, (14, 0, -26)),
    'core': (core, (12, 0, 0)),
    'salve': (salve, (24, 0, 12)),
    'tusk': (tusk, (4, 0, -14)),
    'claw': (claw, (10, 0, -22)),
    'fang': (fang, (0, 0, 0)),
    'wing': (wing, (0, 0, 0)),
    'pelt': (pelt, (0, 0, -10)),
    'bearskin': (bearskin, (0, 0, -10)),
    'hide': (hide, (0, 0, -10)),
    'greatsword': (greatsword, (22, 0, -43)),
    'dao': (dao, (14, 0, -43)),
    'shield': (shield, (-8, 0, 24)),
    'bandage': (bandage, (18, 0, 38)),
    'boot': (boot, (12, 0, -32)),
    'bag': (bag, (12, 0, 0)),
    'h_saya': (saya, (14, 0, -43)),
    'eye': (eye, (0, 0, 0)),
    'moon': (moon, (0, 0, 0)),
    'bust': (bust, (6, 0, 0)),
    'leap': (leap, (4, 0, -16)),
    'tumble': (tumble, (4, 0, -16)),
    'ring': (ring, (0, 0, 0)),
    'ringc': (lambda: ring(True), (0, 0, 0)),
}
os.makedirs(OUT, exist_ok=True)
for n in sys.argv[1].split(',') if len(sys.argv) > 1 else JOB:
    s, cam = reset()
    fn, r = JOB[n]
    fn()
    bpy.context.view_layer.update()
    objs = [o for o in s.objects if o.type in ('MESH', 'CURVE')]
    if n == 'bow':
        M = Matrix.Rotation(rad(43), 4, 'Y') @ Matrix.Rotation(rad(-8), 4, 'X') @ Matrix.Rotation(rad(-14), 4, 'Z')
    elif n in ('greatsword', 'dao', 'h_saya', 'sword', 'dagger', 'spear', 'staff', 'arrow', 'hammer'):
        M = Matrix.Rotation(rad(43), 4, 'Y') @ Matrix.Rotation(rad(-r[0]), 4, 'X') @ Matrix.Rotation(rad(-24), 4, 'Z')
    elif n == 'bandage':
        M = Matrix.Rotation(rad(20), 4, 'X') @ Matrix.Rotation(rad(-38), 4, 'Z')
    else:
        M = Matrix.Rotation(rad(r[0]), 4, 'X') @ Matrix.Rotation(rad(r[2]), 4, 'Z')
    q = FAT.get(n)
    M = M @ Matrix.Diagonal((q, q, 0.85, 1)) if q else M
    for o in objs:
        o.matrix_world = M @ o.matrix_world
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    lo = [9, 9]
    hi = [-9, -9]
    for o in objs:
        e = o.evaluated_get(dg)
        me = e.to_mesh()
        for v in me.vertices:
            p = o.matrix_world @ v.co
            lo = [min(lo[0], p.x), min(lo[1], p.z)]
            hi = [max(hi[0], p.x), max(hi[1], p.z)]
        e.to_mesh_clear()
    cam.location = ((lo[0] + hi[0]) / 2, -20, (lo[1] + hi[1]) / 2)
    cam.data.ortho_scale = max(hi[0] - lo[0], hi[1] - lo[1]) * 1.02
    s.render.filepath = os.path.join(OUT, n + '.png')
    bpy.ops.render.render(write_still=True)
