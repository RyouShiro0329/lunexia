"""招式圖示用的道具模型：石頭、冰、火藥瓶、獸夾、頭骨、胸甲這些。由 pics_real.py 讀進來，登記方式相同。
堆模型的工具（mat、loft、lathe、ball…）都在 pics_real.py，讀進來時由 use() 交給這裡。"""

import bpy, math, random
from mathutils import Vector, Matrix, noise
from math import sin, cos, pi, radians as rad


def use(tools):
    for k, v in tools.items():
        if callable(v) and k not in globals():
            globals()[k] = v


# ---------- 材質 ----------
STONE = lambda c=(0.20, 0.165, 0.13): mat('stone', c, 0.85, 0, 1, 5, 0.55)
ICE = lambda: rock('ice', (0.30, 0.66, 0.95), (0.15, 0.50, 0.95), 0.22, 0.06)
ROPE = lambda: mat('rope', (0.52, 0.38, 0.20), 0.9, 0, 1, 40, 0.3)
GLASS = lambda c, e=0.0: rock('glass', c, c, e, 0.04)
CLOTH = lambda c: mat('cloth', c, 0.85, 0, 0.6, 60, 0.18)
BONE = lambda: mat('bone', (0.70, 0.60, 0.44), 0.55, 0, 0.7, 6, 0.28)
VOID = lambda: mat('void', (0.004, 0.003, 0.004), 1, 0, 0)


def lump(r, at, m, sc=(1, 1, 1), seed=0, rough=0.34, cuts=4):
    """一塊有稜有角的石頭：球面照雜訊凹凸，再切出平面"""
    bpy.ops.mesh.primitive_ico_sphere_add(radius=1, location=at, subdivisions=cuts)
    o = bpy.context.object
    rng = random.Random(seed)
    cut = [(Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized(), rng.uniform(0.62, 0.86)) for _ in range(16)]
    for v in o.data.vertices:
        p = v.co.normalized()
        d = 1.0
        for n, h in cut:
            q = p.dot(n)
            if q > 0:
                d = min(d, h / q)
        d += rough * 0.22 * noise.noise(p * 3.1 + Vector((seed, 0, 0))) + rough * 0.08 * noise.noise(p * 9 + Vector((0, seed, 0)))
        v.co = Vector((p.x * sc[0], p.y * sc[1], p.z * sc[2])) * d * r
    o.data.materials.append(m)
    o.data.set_sharp_from_angle(angle=rad(24))
    return o


def spike(at, d, r, L, m, seed=0):
    """一根粗糙的尖石筍"""
    rng = random.Random(seed)
    k = [rng.uniform(0.75, 1.2) for _ in range(9)]
    R = []
    for i in range(13):
        t = i / 12
        w = r * (1 - t) ** 0.8 + 0.006
        R.append([(cos(a / 9 * 2 * pi) * w * k[a] * (1 + 0.12 * sin(i * 2.3 + a)), sin(a / 9 * 2 * pi) * w * k[a], t * L) for a in range(9)])
    o = loft(R, m, smooth=False, bevel=0.02)
    o.matrix_world = Matrix.Translation(at) @ Vector(d).to_track_quat('Z', 'Y').to_matrix().to_4x4()
    return o


# ---------- 石、冰 ----------
def stone():
    lump(1.2, (0, 0, 0), STONE(), (1.1, 1, 0.9), 5)


def spikes():
    m = STONE()
    for i, (x, y, dx, r, L) in enumerate([(0, 0, 0.02, 0.42, 2.7), (0.55, 0.1, 0.35, 0.34, 2.0), (-0.55, 0.1, -0.32, 0.36, 2.15), (0.95, -0.1, 0.7, 0.26, 1.35), (-0.98, -0.1, -0.7, 0.25, 1.25), (0.28, -0.4, 0.2, 0.24, 1.2), (-0.30, -0.4, -0.18, 0.22, 1.0)]):
        spike((x, y, -1), (dx, -0.08, 1), r, L, m, i)
    for i in range(12):
        a = i * 2.4
        lump(0.26, (cos(a) * 1.15, sin(a) * 0.5 - 0.2, -1.0), m, seed=i, cuts=3)


def slab():
    """土壁：一排從地裡頂起來的厚石板"""
    m = STONE((0.24, 0.18, 0.12))
    for i, (x, h, w) in enumerate([(-1.15, 1.7, 0.34), (-0.48, 2.25, 0.38), (0.26, 2.45, 0.40), (0.98, 1.9, 0.36)]):
        lump(1, (x, 0.05 * (i % 2), -1 + h / 2), m, (w * 1.35, 0.42, h * 0.66), 11 + i)
    for i in range(14):
        lump(0.24, (-1.5 + i * 0.23, -0.45 - 0.1 * (i % 3), -1.05), m, seed=i + 30, cuts=3)


def ice():
    m = ICE()
    rng = random.Random(8)
    for x, y, dx, r, L in [(0, 0, 0.03, 0.40, 2.7), (0.5, 0.1, 0.42, 0.30, 2.05), (-0.5, 0.1, -0.40, 0.31, 2.1), (0.85, -0.1, 0.85, 0.22, 1.5), (-0.85, -0.1, -0.85, 0.21, 1.45), (0.22, -0.35, 0.25, 0.22, 1.3), (-0.25, -0.35, -0.2, 0.20, 1.1)]:
        crystal((x, y, -0.95), (dx, -0.1, 1), r, L, m, rng.random())


def gem():
    m = rock('violet', (0.26, 0.06, 0.80), (0.42, 0.14, 1), 0.55, 0.05)
    R = [[(cos(k * pi / 4 + 0.2) * r, sin(k * pi / 4 + 0.2) * r, z) for k in range(8)] for r, z in ((0.02, -1.35), (0.86, 0.18), (0.92, 0.36), (0.52, 0.80))]
    loft(R, m, smooth=False, bevel=0.02)


def prism():
    m = GLASS((0.62, 0.72, 0.95), 0.10)
    loft([[(cos(k * 2 * pi / 3 + pi / 2) * 1.2, y, sin(k * 2 * pi / 3 + pi / 2) * 1.2) for k in range(3)] for y in (-0.5, 0.5)], m, smooth=False, bevel=0.04)


# ---------- 器物 ----------
def trap():
    """捕獸夾：張開的兩排鐵齒"""
    I = mat('iron', (0.30, 0.27, 0.25), 0.45, 1, 0.5, 12, 0.45)
    S = steel()
    for s in (-1, 1):
        P = [(cos(a) * 1.45, s * 0.10 + s * sin(a) * 1.0, 0.10 + sin(a) * 0.55) for a in [i / 40 * pi for i in range(41)]]
        tube(P, 0.085, I)
        for i in range(3, 38, 4):
            x, y, z = P[i]
            q = lathe([(0.10, 0), (0.09, 0.12), (0.004, 0.42)], S, n=5)
            q.matrix_world = Matrix.Translation((x, y, z)) @ Vector((-x * 0.25, -s * 0.8, 0.9)).to_track_quat('Z', 'Y').to_matrix().to_4x4()
    lathe([(0, 0.02), (0.42, 0.02), (0.46, 0.06), (0.42, 0.12), (0, 0.14)], brass())
    tube([(-1.75, 0, 0), (1.75, 0, 0)], 0.10, I)
    for s in (-1, 1):
        lathe([(0.17, -0.12), (0.2, 0), (0.17, 0.22)], I, at=(s * 1.5, 0, 0))
    for i in range(4):
        torus(0.16, 0.045, (1.95 + i * 0.22, 0, 0), I, (rad(90 * (i % 2)), 0, 0))


def flask():
    """火藥瓶：圓肚陶瓶，布塞著火"""
    C = mat('clay', (0.13, 0.055, 0.03), 0.3, 0, 0.3, 7, 0.35, coat=0.7)
    lathe([(0, -1.15), (0.55, -1.12), (0.98, -0.7), (1.05, -0.2), (0.85, 0.3), (0.42, 0.62), (0.34, 0.95), (0.44, 1.02), (0.44, 1.14), (0.32, 1.16)], C)
    for z, r in ((-0.05, 1.07), (0.03, 1.05), (0.72, 0.42), (0.79, 0.40)):
        torus(r, 0.05, (0, 0, z), ROPE())
    lathe([(0.26, 1.1), (0.30, 1.3), (0.22, 1.42), (0.30, 1.62), (0.08, 1.8)], CLOTH((0.62, 0.50, 0.34)))


def vial():
    """紅藥水"""
    G = GLASS((0.75, 0.02, 0.05), 0.16)
    lathe([(0, -1.2), (0.6, -1.17), (1.0, -0.75), (1.04, -0.3), (0.8, 0.15), (0.36, 0.45), (0.33, 0.85)], G)
    g = brass()
    for z, r in ((0.45, 0.42), (0.85, 0.42), (-1.08, 0.78)):
        torus(r, 0.075, (0, 0, z), g)
    lathe([(0.30, 0.84), (0.34, 1.1), (0.30, 1.22), (0, 1.24)], mat('cork', (0.42, 0.25, 0.12), 0.9, 0, 1, 18, 0.4))


def skull():
    B = BONE()
    K = VOID()
    mb = bpy.data.metaballs.new('sk')
    mb.resolution = mb.render_resolution = 0.035
    mb.threshold = 0.3
    o = bpy.data.objects.new('sk', mb)
    bpy.context.scene.collection.objects.link(o)
    for x, y, z, r in [(0, 0.2, 0.42, 1.35), (0, 0.5, 0.35, 1.25), (0.42, -0.35, 0.30, 0.55), (-0.42, -0.35, 0.30, 0.55), (0.5, -0.28, -0.22, 0.42), (-0.5, -0.28, -0.22, 0.42), (0, -0.42, -0.45, 0.62), (0.24, -0.4, -0.6, 0.4), (-0.24, -0.4, -0.6, 0.4), (0, -0.62, 0.02, 0.22)]:
        e = mb.elements.new()
        e.co = (x, y, z)
        e.radius = r
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    me.materials.clear()
    me.materials.append(B)
    s = bpy.data.objects.new('skull', me)
    bpy.context.scene.collection.objects.link(s)
    for q in me.polygons:
        q.use_smooth = True

    def cut(c, sc):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=1, location=c, segments=32, ring_count=16)
        q = bpy.context.object
        q.scale = sc
        q.data.materials.append(K)
        b = s.modifiers.new('c', 'BOOLEAN')
        b.operation = 'DIFFERENCE'
        b.object = q
        return q

    H = [cut((sx * 0.37, -0.86, 0.10), (0.27, 0.52, 0.25)) for sx in (-1, 1)] + [cut((0, -0.95, -0.28), (0.11, 0.4, 0.17))]
    bpy.context.view_layer.update()
    m2 = bpy.data.meshes.new_from_object(s.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    s.modifiers.clear()
    s.data = m2
    for q in H:
        bpy.data.objects.remove(q)
    for sx in (-1, 1):
        ball(0.24, (sx * 0.37, -0.50, 0.10), K)
    for i in range(6):
        x = -0.35 + i * 0.14
        _box((x, -0.82 + abs(x) * 0.35, -0.84), (0.062, 0.06, 0.13), B, 0.03)
        _box((x * 0.95, -0.76 + abs(x) * 0.35, -1.13), (0.058, 0.06, 0.11), B, 0.03)
    tube([(-0.62, 0.1, -0.55), (-0.60, -0.15, -1.15), (-0.34, -0.55, -1.36), (0, -0.68, -1.40), (0.34, -0.55, -1.36), (0.60, -0.15, -1.15), (0.62, 0.1, -0.55)], 0.145, B)


def cuirass():
    """胸甲：鋼板、黃銅邊、皮帶"""
    S = steel()
    g = brass()
    R = []
    for i in range(29):
        t = i / 28
        z = -1.35 + 2.5 * t
        w = 0.80 + 0.36 * math.sin(min(1, t * 1.25) * pi / 2) - 0.45 * max(0, t - 0.78) / 0.22
        d = 0.52 + 0.24 * math.sin(min(1, t * 1.15) * pi) ** 0.8
        q = []
        for k in range(64):
            a = k / 64 * 2 * pi
            y = sin(a) * d
            ridge = 0.13 * max(0, -sin(a)) ** 14 * (1 - t * 0.4)
            pec = 0.09 * math.exp(-(((abs(cos(a)) - 0.42) / 0.26) ** 2)) * math.exp(-(((t - 0.68) / 0.2) ** 2)) * (sin(a) < 0)
            q.append((cos(a) * w, y - ridge - pec, z))
        R.append(q)
    loft(R, S, auto=50)
    lathe([(0.60, 0), (0.68, 0.08), (0.62, 0.18), (0.50, 0.12)], g, at=(0, 0.02, 1.08))
    for z, w, d in ((-1.33, 0.86, 0.60), (-0.72, 1.02, 0.80)):
        tube([(cos(k / 60 * 2 * pi) * w, sin(k / 60 * 2 * pi) * d, z) for k in range(61)], 0.06 if z < -1 else 0.035, g)
    for s in (-1, 1):
        for i, (r, zz) in enumerate(((0.52, 0.86), (0.50, 0.62), (0.46, 0.38))):
            ball(r, (s * (1.10 + 0.07 * i), 0, zz - 0.12), S, (0.92, 0.95, 0.62))
            torus(r * 0.93, 0.03, (s * (1.10 + 0.07 * i), 0, zz - 0.16), g)
    for a in range(-3, 4):
        _box((a * 0.27, -0.60 + abs(a) * 0.09, -1.58), (0.125, 0.05, 0.26), S, 0.03)
        ball(0.045, (a * 0.27, -0.67 + abs(a) * 0.09, -1.45), g, seg=12)


def helm():
    """鐵盔：有面甲，中間一道稜"""
    S = steel()
    g = brass()
    R = []
    for i in range(33):
        t = i / 32
        z = -1.2 + 2.45 * t
        r = 0.86 if t < 0.45 else 0.86 * math.sqrt(max(0.0004, 1 - ((t - 0.45) / 0.55) ** 2.1))
        r *= 0.92 + 0.08 * min(1, t * 4)
        R.append([(cos(a) * r * 0.92, sin(a) * r - 0.20 * r * max(0, -sin(a)) ** 5, z) for a in [k / 64 * 2 * pi for k in range(64)]])
    loft(R, S, auto=40)
    for s in (-1, 1):
        o = _box((0, 0, 0), (0.25, 0.10, 0.06), VOID(), 0.03)
        o.matrix_world = Matrix.Translation((s * 0.36, -0.86, 0.02)) @ Matrix.Rotation(s * 0.42, 4, 'Z') @ Matrix.Rotation(s * 0.10, 4, 'Y')
        for r in range(4):
            for c in range(2):
                ball(0.04, (s * (0.22 + c * 0.17), -0.99 + c * 0.05, -0.32 - r * 0.17), VOID(), seg=12)
    tube([(0, -1.06, -1.15), (0, -1.08, -0.4), (0, -1.07, 0.1), (0, -0.95, 0.55), (0, -0.62, 1.0), (0, 0, 1.28), (0, 0.5, 1.1)], 0.055, g)
    tube([(cos(k / 60 * 2 * pi) * 0.80, sin(k / 60 * 2 * pi) * 0.90 - 0.03, 0.20) for k in range(61)], 0.045, g)
    tube([(cos(k / 60 * 2 * pi) * 0.78, sin(k / 60 * 2 * pi) * 0.88, -1.2) for k in range(61)], 0.07, g)


def hourglass():
    W = wood((0.20, 0.085, 0.035))
    g = brass()
    G = GLASS((0.70, 0.80, 0.90), 0.03)
    G.node_tree.nodes['Principled BSDF'].inputs['Transmission Weight'].default_value = 0.9
    lathe([(0.78, -1.05), (0.80, -0.8), (0.55, -0.35), (0.10, 0), (0.55, 0.35), (0.80, 0.8), (0.78, 1.05)], G)
    A = mat('sand', (0.85, 0.55, 0.20), 0.9, 0, 1, 60, 0.3, emit=(0.5, 0.28, 0.05))
    lathe([(0.72, -1.02), (0.73, -0.82), (0.55, -0.62), (0, -0.36)], A)
    lathe([(0.03, -0.4), (0.03, 0.0), (0.08, 0.02), (0.44, 0.32), (0.47, 0.42), (0, 0.38)], A)
    for s in (-1, 1):
        lathe([(0, s * 1.03), (1.0, s * 1.03), (1.05, s * 1.12), (1.0, s * 1.27), (0, s * 1.29)], W)
        torus(0.98, 0.05, (0, 0, s * 1.06), g)
    for k in range(4):
        a = k * pi / 2 + 0.6
        x, y = cos(a) * 0.90, sin(a) * 0.90
        lathe([(0.06, -1.05), (0.10, -0.6), (0.06, -0.3), (0.11, 0), (0.06, 0.3), (0.10, 0.6), (0.06, 1.05)], g, at=(x, y, 0), n=16)


def flag():
    """軍旗：紅布、金穗、長桿"""
    tube([(0, 0, -2.3), (0, 0, 2.2)], 0.075, wood())
    g = brass()
    lathe([(0.09, 2.1), (0.16, 2.2), (0.09, 2.3), (0.14, 2.42), (0.004, 2.85)], g, n=8)
    C = CLOTH((0.50, 0.025, 0.03))
    n, m = 44, 28
    v = []
    for i in range(n + 1):
        for j in range(m + 1):
            u, w = i / n, j / m
            L = 2.5 - 0.7 * (1 - abs(2 * w - 1))      # 燕尾
            v.append((0.05 + u * L, 0.22 * u * sin(u * 8 + w * 1.2), 2.0 - w * 1.9 - 0.12 * u * sin(u * 5)))
    k = m + 1
    f = [(i * k + j, i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j) for i in range(n) for j in range(m)]
    mesh(v, f, C).modifiers.new('s', 'SOLIDIFY').thickness = 0.03
    for j in (0, m):
        tube([v[i * k + j] for i in range(n + 1)], 0.035, g)
    tube([v[n * k + j] for j in range(m + 1)], 0.035, g)
    P = lambda u, w: (0.05 + u * 1.8, 0.22 * u * sin(u * 8 + w * 1.2) - 0.05, 2.0 - w * 1.9 - 0.12 * u * sin(u * 5))
    tube([P(0.48 + 0.17 * cos(a), 0.5 + 0.22 * sin(a)) for a in [i / 40 * 2 * pi for i in range(41)]], 0.045, g)
    tube([P(0.48, w) for w in (0.22, 0.78)], 0.045, g)


def book():
    """攤開的咒文書"""
    L = leather((0.10, 0.03, 0.05))
    P = mat('page', (0.78, 0.68, 0.48), 0.8, 0, 0.3, 8, 0.12)
    K = mat('ink', (0.09, 0.03, 0.02), 0.9)
    g = brass()
    for s in (-1, 1):
        o = _box((s * 0.82, 0.18, 0), (0.86, 0.05, 1.12), L, 0.04)
        o.matrix_world = Matrix.Rotation(s * 0.16, 4, 'Z') @ o.matrix_world
        top = lambda u: -0.05 - 0.30 * sin(min(1, u * 1.15) * pi) ** 0.7 * (1 - u * 0.5)
        R = [[(s * u * 1.55, y, z) for u, y in [(i / 24, top(i / 24)) for i in range(25)] + [(1, 0.12), (0, 0.12)]] for z in (-1.03, 1.03)]
        loft(R, P, auto=40)
        for r in range(8):
            z = 0.78 - r * 0.22
            e = 0.88 if r % 3 != 2 else 0.6
            tube([(s * u * 1.55, top(u) - 0.012, z) for u in [0.16 + (e - 0.16) * i / 14 for i in range(15)]], 0.022, K)
        for z in (-1, 1):
            q = lathe([(0, -0.03), (0.22, -0.03), (0.22, 0.03), (0, 0.03)], g, axis='y', at=(s * 1.60, -0.08, z * 1.02), n=4)


def tablet():
    """刻符文的石板（符文由 pics.js 畫上去）"""
    m = STONE((0.20, 0.19, 0.20))
    R = []
    for y, k in ((0.24, 0.93), (0.18, 1), (-0.18, 1), (-0.26, 0.92)):
        R.append([(cos(a) * (0.98 + 0.05 * sin(a * 5)) * k, y, (sin(a) * 1.3 if sin(a) > 0 else max(-1.25, sin(a) * 1.9)) * k) for a in [i / 40 * 2 * pi for i in range(40)]])
    loft(R, m, auto=30)
    for i in range(7):
        lump(0.27, (-0.95 + i * 0.32, -0.12, -1.28), m, seed=i + 3, cuts=3)


def charm():
    """一張符紙"""
    P = mat('paper', (0.80, 0.66, 0.36), 0.85, 0, 0.4, 14, 0.12)
    n, m = 30, 12
    v = [((j / m - 0.5) * 1.3 + 0.03 * sin(i), -0.24 * sin(i / n * 5.2) - 0.10 * (j / m - 0.5) ** 2, 1.55 - 3.1 * i / n) for i in range(n + 1) for j in range(m + 1)]
    k = m + 1
    f = [(i * k + j, i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j) for i in range(n) for j in range(m)]
    mesh(v, f, P).modifiers.new('s', 'SOLIDIFY').thickness = 0.025


def chain():
    I = mat('iron', (0.42, 0.42, 0.45), 0.35, 1, 0.4, 14, 0.35)
    for i in range(6):
        o = torus(0.34, 0.105, (0, 0, 0), I)
        o.scale = (1, 1.45, 1)
        o.matrix_world = Matrix.Rotation(rad(43), 4, 'Y') @ Matrix.Translation((0, 0, -1.9 + i * 0.76)) @ Matrix.Rotation(rad(20 + 90 * (i % 2)), 4, 'Z') @ Matrix.Rotation(rad(90), 4, 'X') @ Matrix.Diagonal((1, 1.45, 1, 1))


def stake():
    """木樁綁繩"""
    W = wood((0.30, 0.16, 0.07))
    lathe([(0.004, -1.9), (0.20, -1.2), (0.27, -0.9), (0.28, 0.9), (0.24, 1.0), (0, 1.02)], W, n=9, auto=20)
    for z in (0.25, 0.37, 0.49, 0.61):
        torus(0.31, 0.065, (0, 0, z), ROPE())
    tube([(0.3, -0.1, 0.4), (0.7, -0.15, 0.32), (1.2, -0.2, 0.42), (1.9, -0.2, 0.75)], 0.065, ROPE())


def rope():
    """一捆繩子"""
    R = ROPE()
    for i in range(7):
        t = i * 2.4
        torus(0.98 + 0.13 * cos(t), 0.12, (0.05 * cos(t), 0.20 * sin(t), 0.05 * sin(t * 2)), R, (pi / 2, 0, 0))
    for k in range(5):
        torus(0.30, 0.10, (0.75 + k * 0.05, 0, 0.62 - k * 0.12 + 0.18), R, (0.3, rad(-35), 0))
    tube([(0.9, -0.25, -0.5), (1.15, -0.3, -0.9), (1.0, -0.3, -1.3), (1.25, -0.3, -1.6)], 0.11, R)


def hand():
    """張開的皮手套，五指往前抓"""
    L = leather((0.20, 0.085, 0.035))
    D = leather((0.07, 0.03, 0.02))
    mb = bpy.data.metaballs.new('h')
    mb.resolution = mb.render_resolution = 0.03
    mb.threshold = 0.25
    o = bpy.data.objects.new('h', mb)
    bpy.context.scene.collection.objects.link(o)
    limbs = [[(-0.05, 0, -0.75, 0.50), (0, 0, -0.35, 0.50), (0, 0, 0.05, 0.52)]]
    for i, (dx, l) in enumerate(((-0.50, 1.02), (-0.17, 1.22), (0.17, 1.18), (0.50, 0.94))):
        limbs.append([(dx * 0.95, 0, 0.15, 0.19), (dx * 1.45, -0.05, 0.30 + l * 0.42, 0.175), (dx * 1.75, -0.30, 0.30 + l * 0.80, 0.155), (dx * 1.72, -0.62, 0.30 + l * 0.98, 0.13)])
    limbs.append([(-0.40, -0.05, -0.45, 0.24), (-0.92, -0.18, -0.12, 0.20), (-1.18, -0.42, 0.22, 0.17), (-1.16, -0.66, 0.42, 0.14)])
    for limb in limbs:
        for a, b in zip(limb, limb[1:]):
            for i in range(9):
                p = [a[k] + (b[k] - a[k]) * i / 8 for k in range(4)]
                e = mb.elements.new()
                e.co = p[:3]
                e.radius = p[3] * 1.5
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    me.materials.clear()
    me.materials.append(L)
    q = bpy.data.objects.new('hand', me)
    bpy.context.scene.collection.objects.link(q)
    for p in me.polygons:
        p.use_smooth = True
    cyl([(0.42, 0.34, -0.85), (0.50, 0.42, -1.05), (0.62, 0.52, -1.55), (0.60, 0.50, -1.60)], D, cap=False)
    S = steel()
    for z in (-0.92, -1.15, -1.40):
        r = 0.46 + (-0.92 - z) * 0.33
        tube([(cos(a) * r, sin(a) * r * 0.84, z) for a in [i / 40 * 2 * pi for i in range(41)]], 0.045, S)
    ball(0.13, (0, -0.42, -0.12), brass(), (1, 0.5, 1))


def target():
    """草靶"""
    cols = [(0.62, 0.02, 0.02), (0.80, 0.72, 0.56), (0.62, 0.02, 0.02), (0.80, 0.72, 0.56), (0.05, 0.10, 0.25)]
    for i, c in enumerate(cols):
        r = 0.28 + i * 0.29
        lathe([(0, -0.20 + i * 0.03), (r, -0.20 + i * 0.03), (r, 0.12)], mat('t%d' % i, c, 0.85, 0, 1, 30, 0.25), axis='y', cap=False)
    torus(1.50, 0.11, (0, 0, 0), ROPE(), (pi / 2, 0, 0))


def mirror():
    """銅鏡"""
    g = brass()
    lathe([(0, -0.02), (1.12, -0.02), (1.15, -0.05)], mat('mir', (0.92, 0.94, 0.98), 0.05, 1), axis='y')
    lathe([(1.12, -0.05), (1.18, -0.14), (1.34, -0.14), (1.42, -0.02), (1.38, 0.10), (1.10, 0.10)], g, axis='y', cap=False)
    for k in range(16):
        a = k / 16 * 2 * pi
        ball(0.07, (1.27 * cos(a), -0.14, 1.27 * sin(a)), g, seg=16)


def planet():
    m = mat('pl', (0.42, 0.24, 0.62), 0.6, 0, 0.6, 2.2, 0.7, (0.7, 0.7, 3.4))
    ball(0.95, (0, 0, 0), m)
    lathe([(1.25, -0.012), (1.90, -0.012), (1.90, 0.012), (1.25, 0.012), (1.25, -0.012)], mat('rg', (0.80, 0.60, 0.36), 0.5, 0, 0.4, 5, 0.6, emit=(0.18, 0.11, 0.05)), cap=False, n=128)


def weight():
    """壓秤的大鐵砣"""
    I = dark()
    lathe([(0, -1.1), (0.98, -1.1), (1.10, -0.98), (0.86, 0.35), (0.70, 0.50), (0.30, 0.56), (0.24, 0.72), (0, 0.74)], I)
    torus(0.36, 0.10, (0, 0, 1.02), I, (pi / 2, 0, 0))
    torus(1.02, 0.05, (0, 0, -0.62), brass())
    torus(0.90, 0.05, (0, 0, 0.12), brass())


def feather():
    W = mat('fe', (0.86, 0.88, 0.94), 0.6, 0, 0.8, 20, 0.12, (1, 1, 10), sss=0.2)
    tube([(0.35 * (t * t) - 0.1, 0, -1.7 + 3.3 * t) for t in [i / 30 for i in range(31)]], 0.03, BONE())
    rng = random.Random(2)
    for s in (-1, 1):
        for i in range(64):
            t = 0.20 + 0.78 * i / 63
            b = (0.35 * t * t - 0.1, 0, -1.7 + 3.3 * t)
            l = 0.62 * math.sin(min(1, (t - 0.16) * 1.35) * pi) ** 0.55 * rng.uniform(0.9, 1.05) + 0.05
            tube([(b[0] + s * l * u, -0.12 * u * u, b[2] + l * 0.75 * u * u + 0.18 * u) for u in (0, 0.3, 0.6, 0.85, 1)], 0.032, W)


def tower():
    """石柱（石林）"""
    m = STONE((0.23, 0.19, 0.15))
    for i, (x, y, h, r) in enumerate([(-1.05, 0.2, 2.1, 0.34), (0, 0.4, 2.9, 0.42), (1.05, 0.2, 2.2, 0.35), (-0.55, -0.3, 1.5, 0.30), (0.58, -0.3, 1.6, 0.31)]):
        spike((x, y, -1.2), (-x * 0.16, 0, 1), r * 1.25, h * 1.15, m, 20 + i)
        lump(r * 0.95, (x, y, -1.1), m, seed=40 + i, cuts=3)


def orb():
    """水球"""
    m = GLASS((0.10, 0.42, 0.85), 0.10)
    ball(1.2, (0, 0, 0), m)



def beast():
    """獸首：側臉朝左、張口露牙，圖示裡用來代表敵人"""
    m = mat('beast', (0.075, 0.034, 0.028), 0.62, 0, 1, 9, 0.5)
    g = mat('gum', (0.20, 0.018, 0.016), 0.35, 0, 0.4, 8, 0.3)
    T = BONE()
    mb = bpy.data.metaballs.new('bh')
    mb.resolution = mb.render_resolution = 0.04
    mb.threshold = 0.3
    o = bpy.data.objects.new('bh', mb)
    bpy.context.scene.collection.objects.link(o)
    L = [(0.55, 0, 0.35, 1.25), (0.95, 0, -0.10, 1.30), (1.30, 0, -0.60, 1.25), (0.15, 0, 0.42, 0.95), (-0.25, 0, 0.30, 0.74), (-0.62, 0, 0.24, 0.62), (-0.98, 0, 0.18, 0.56), (-1.24, 0, 0.20, 0.44)]
    L += [(0.35, 0, -0.55, 0.62), (0.02, 0, -0.80, 0.46), (-0.30, 0, -0.98, 0.40), (-0.60, 0, -1.10, 0.34), (0.05, -0.30, 0.66, 0.36), (-0.15, -0.28, 0.62, 0.26), (0.62, -0.42, -0.10, 0.60)]
    for x, y, z, r in L:
        e = mb.elements.new()
        e.co = (x, y, z)
        e.radius = r
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    me.materials.clear()
    me.materials.append(m)
    for q in me.polygons:
        q.use_smooth = True
    bpy.context.scene.collection.objects.link(bpy.data.objects.new('beast', me))
    ball(0.13, (-1.42, -0.02, 0.34), VOID(), (1, 1.2, 0.8))
    # 口腔與牙
    ball(0.42, (0.06, -0.02, -0.26), g, (1.1, 0.5, 0.75))
    for i, (x, z, n) in enumerate([(-1.20, 0.02, 0.44), (-0.98, -0.02, 0.22), (-0.78, 0.00, 0.20), (-0.58, 0.00, 0.24), (-0.38, 0.00, 0.20)]):
        spike((x, -0.20, z), (0.10, 0, -1), 0.085, n, T, i)
    for i, (x, z, n) in enumerate([(-0.66, -0.98, 0.42), (-0.46, -0.90, 0.20), (-0.28, -0.84, 0.18), (-0.10, -0.72, 0.18)]):
        spike((x, -0.16, z), (-0.10, 0, 1), 0.075, n, T, 9 + i)
    # 眼、耳、頸後的鬃毛
    ball(0.17, (-0.10, -0.40, 0.55), rock('beye', (1, 0.12, 0.02), (1, 0.10, 0.01), 5, 0.3), (1.3, 0.9, 0.55))
    for y, dx in ((-0.30, 0.75), (0.30, 0.55)):
        spike((0.50, y, 0.72), (dx, y * 0.4, 1), 0.33, 1.35, m, 5)
    for i in range(54):
        a = i / 53
        y = -0.62 + 1.1 * ((i * 7) % 5) / 4
        spike((0.62 + 0.75 * a - 0.35 * (i % 2), y, 0.80 - 2.0 * a), (1, y * 0.4, 0.35 - 1.25 * a), 0.24, 0.85 + 0.18 * (i % 3), m, 30 + i)


def pauldron():
    """肩甲：三片疊起來的鋼片、黃銅邊"""
    S = steel()
    g = brass()
    for i, (r, h, z, dx) in enumerate(((1.02, 0.95, 0.30, 0), (1.10, 0.80, -0.10, 0.12), (1.16, 0.70, -0.52, 0.24))):
        lathe([(sin(k / 14 * pi / 2) * r, cos(k / 14 * pi / 2) * h) for k in range(15)], S, at=(dx, 0, z))
        torus(r, 0.055, (dx, 0, z), g)
        for k in range(6):
            a = rad(195 + k * 30)
            ball(0.06, (dx + cos(a) * r * 0.99, sin(a) * r * 0.99, z + 0.17), g, seg=12)


def anvil():
    """鐵砧"""
    S = mat('anvil', (0.10, 0.10, 0.115), 0.42, 1, 0.8, 8, 0.4)
    _box((0.15, 0, 0.55), (0.95, 0.42, 0.26), S, 0.05)
    spike((-0.70, 0, 0.60), (-1, 0, 0.10), 0.36, 1.05, S, 1)
    lathe([(0.52, 0.32), (0.36, 0.05), (0.34, -0.25), (0.52, -0.55), (0.82, -0.72), (0.86, -0.98), (0.0, -0.98)], S, at=(0.15, 0, 0))


def candle():
    """蠟燭：火焰由構圖那邊畫"""
    w = mat('wax', (0.78, 0.70, 0.52), 0.5, 0, 0.4, 5, 0.12)
    g = brass()
    lathe([(0.0, 0.75), (0.34, 0.72), (0.42, 0.86), (0.44, 0.70), (0.43, -0.9), (0.0, -0.9)], w)
    for i, (a, n) in enumerate([(200, 0.7), (245, 0.45), (290, 0.95), (335, 0.55)]):
        tube([(cos(rad(a)) * 0.44, sin(rad(a)) * 0.44, 0.78 - n * k / 6) for k in range(7)], 0.07, w)
        ball(0.095, (cos(rad(a)) * 0.45, sin(rad(a)) * 0.45, 0.78 - n), w, (1, 1, 1.3), seg=16)
    tube([(0, 0, 0.7), (0.01, 0, 0.9), (0.05, 0, 1.05)], 0.035, VOID())
    lathe([(0.0, -0.95), (0.95, -0.80), (1.05, -0.66), (1.0, -0.86), (0.55, -1.08), (0.0, -1.08)], g)


def bomb():
    """煙霧彈：陶球、麻繩、引信"""
    c = mat('clay', (0.16, 0.10, 0.075), 0.8, 0, 1, 9, 0.35)
    ball(1.0, (0, 0, 0), c)
    for r in ((90, 0, 0), (0, 0, 0), (0, 90, 0)):
        torus(1.01, 0.06, (0, 0, 0), ROPE(), tuple(rad(v) for v in r))
    lathe([(0.0, 1.2), (0.26, 1.18), (0.30, 0.90)], c)
    tube([(0, 0, 1.1), (0.04, 0, 1.4), (0.22, 0, 1.62), (0.45, 0, 1.68)], 0.055, ROPE())


JOB = {
    'beast': (beast, (4, 0, 14)),
    'pauldron': (pauldron, (8, 0, -24)),
    'anvil': (anvil, (14, 0, 16)),
    'candle': (candle, (12, 0, 0)),
    'bomb': (bomb, (14, 0, 20)),
    'stone': (stone, (8, 0, 20)),
    'spikes': (spikes, (14, 0, 0)),
    'slab': (slab, (12, 0, 18)),
    'ice': (ice, (12, 0, 0)),
    'gem': (gem, (14, 0, 0)),
    'prism': (prism, (14, 0, 28)),
    'trap': (trap, (58, 0, 14)),
    'flask': (flask, (12, 0, 0)),
    'vial': (vial, (12, 0, 0)),
    'skull': (skull, (2, 0, 24)),
    'cuirass': (cuirass, (6, 0, 18)),
    'helm': (helm, (4, 0, 26)),
    'hourglass': (hourglass, (10, 0, 0)),
    'flag': (flag, (4, 0, 0)),
    'book': (book, (-34, 0, 0)),
    'tablet': (tablet, (4, 0, 14)),
    'charm': (charm, (6, 0, 16)),
    'chain': (chain, (0, 0, 0)),
    'stake': (stake, (10, 0, 0)),
    'rope': (rope, (12, 0, 18)),
    'hand': (hand, (4, 0, -10)),
    'target': (target, (6, 0, 22)),
    'mirror': (mirror, (4, 0, 16)),
    'planet': (planet, (24, 0, 0)),
    'weight': (weight, (16, 0, 0)),
    'feather': (feather, (0, 0, 0)),
    'tower': (tower, (12, 0, 0)),
    'orb': (orb, (0, 0, 0)),
}
