class_name Cage
extends RefCounted
## 月環的試作（三種打法給主人挑，挑定後刪掉其他兩種）：
##   petal  圍石：腳邊一整圈地往上翻，把圈子裡的敵人關住，再往內倒下來 {n 幾塊, a 內緣, b 外緣, hold 立多久, 命中欄位是翻起來那一下, drop 倒下來那一下}
##   trace  劍尖走過的溝會發光 {T 最多記幾秒, stay 不炸的話留幾秒}
##   burst  整條溝從劍這頭一路炸回去 {v 多快, w 多寬, 命中欄位, ring 圍成一圈時裡面一起炸的欄位}
##   noose  收環：一圈光往外張開，再一把往內收 {r 多遠, to 收到多近, wait 幾秒後收, T 收多久, 命中欄位}

const GRAV := 15.0

static var _made := {}

var fx: ArtFx
var petals: Array = []
var traces: Array = []
var nooses: Array = []

func _init(f: ArtFx) -> void:
	fx = f

func clear() -> void:
	for o in petals:
		for q in o.l:
			q.n.queue_free()
	petals.clear()
	traces.clear()
	nooses.clear()

func add(o: Dictionary) -> void:
	match o.k:
		"petal": _rise(o)
		"trace":
			o.merge({"pts": [], "at": -1, "met": [], "gone": -1.0}, true)
			traces.append(o)
		"burst":
			for i in range(traces.size() - 1, -1, -1):
				if traces[i].by == o.by and traces[i].at < 0:
					_light(traces[i], o)
					break
		"noose":
			o.merge({"done": false, "gone": 0.0, "feet": {}}, true)
			nooses.append(o)

func step(dt: float) -> void:
	if not (petals.is_empty() and traces.is_empty() and nooses.is_empty()):
		fx.world.punch = minf(fx.world.punch, 0.15)
	for p in [[petals, _petal], [traces, _trace], [nooses, _noose]]:
		for i in range(p[0].size() - 1, -1, -1):
			if not p[1].call(p[0][i], dt):
				p[0].remove_at(i)
	if not (petals.is_empty() and traces.is_empty() and nooses.is_empty()):      # 這一格剛打中的也要壓下來
		fx.world.punch = minf(fx.world.punch, 0.15)

# ---------- 圍石 ----------
func _rise(o: Dictionary) -> void:
	var h: Dictionary = o.h
	o.merge({"l": [], "a": 0.0, "w": 0.0, "phase": 0, "rest": 0.0, "in": []}, true)
	var kind := "dirt" if o.p.x > Cave.X0 or fx.world.forest.on_path(o.p.x, o.p.y, 1.5) else "grass"
	var k: float = (h.b - h.a) / Slab.LONG
	var cr: Array = []
	for i in h.n:
		var a: float = o.yaw + (i + 0.5) * TAU / h.n
		var d := Vector2(sin(a), cos(a))
		var p0 := Forest.ground(o.p.x + d.x * h.a, o.p.y + d.y * h.a)
		var p1 := Forest.ground(o.p.x + d.x * h.b, o.p.y + d.y * h.b)
		if absf(p1.y - o.y) > 1.1 or fx.world.forest.blocked(o.p + d * h.b, p1.y + 0.5):
			continue
		var ax := (p0 - p1).normalized()
		var side := Vector3.UP.cross(ax).normalized()
		var n := Node3D.new()
		var mats := ModelLib.make_mats()
		for j in 2:
			var x := MeshInstance3D.new()
			x.mesh = _whole(kind)
			x.material_override = mats[j]
			if j == 1:
				x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(x)
		n.visible = false
		fx.add_child(n)
		o.l.append({"n": n, "mats": mats, "o": p1, "d": d, "base": Basis(side, ax.cross(side), ax), "k": k * randf_range(0.92, 1.08), "lean": randf_range(-0.08, 0.10), "wait": 0.010 * i, "ph": randf() * TAU})
		cr.append([Vector3(o.p.x + d.x * 0.3, p0.y + 0.05, o.p.y + d.y * 0.3), p0 + Vector3(0, 0.05, 0), 0.10, 0.0])
		for j in 12:
			var q := p0.lerp(p1, randf()) + side * randf_range(-0.8, 0.8)
			fx.rubble._clod(q, Vector3(-d.x * randf_range(0.0, 2.6), randf_range(3.0, 7.0), -d.y * randf_range(0.0, 2.6)), randf_range(0.07, 0.18))
		fx.world.fx.dust(p0.x, p0.z, 2, 0.5)
	fx.rubble._crack(cr)
	petals.append(o)
	for e in fx.rubble._near(o, h.b - 0.1):
		var v: Vector2 = e.pos - o.p
		var d: Vector2 = v.normalized() if v.length() > 0.05 else o.d
		fx.rubble._hit(o, e, h.merged({"gash": Vector3(0, 1, 0)}), -d, false)
		if not e.boss and not e.ghost:      # 站在上面的往圈子裡滑
			o.in.append(e)
			fx.rubble.pulls.append({"e": e, "v": -d * maxf(0.0, v.length() - 1.45), "t": 0.0, "T": 0.24})
	o.by.snd("crash", 0.50, 3.0)
	o.by.snd("stomp", 0.46, 3.0)
	o.by.quake(1.0)
	fx.gust(o.p, o.d, 1.4)

func _petal(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	o.t += dt
	if o.phase == 0:
		var u := clampf(o.t / 0.20, 0.0, 1.0)
		o.a = 1.40 * (1.0 - pow(1.0 - u, 2.4)) + 0.16 * sin(PI * clampf(o.t / 0.34, 0.0, 1.0))
		for e in o.in:      # 關住了，出不去
			var v: Vector2 = e.pos - o.p
			if o.t > 0.26 and e.alive() and v.length() > h.a + 0.35:
				fx._drag(e, o.p + v.normalized() * (h.a + 0.35))
		if o.t > h.hold:
			o.phase = 1
			o.w = -1.2
			o.by.snd("swing", 0.32, 4.0)
	elif o.phase == 1:
		for i in 2:
			o.w -= (2.0 + GRAV * cos(o.a)) * dt * 0.5
			o.a += o.w * dt * 0.5
		if o.a <= 0.0:
			o.a = 0.0
			o.phase = 2
			_slam(o)
	else:
		o.rest += dt
	for q in o.l:
		var a: float = maxf(0.0, o.a + (q.lean * minf(1.0, o.a) + 0.014 * sin(o.t * 50.0 + q.ph)) * float(o.phase == 0))
		q.n.visible = a > 0.02 or o.phase == 2
		var b: Basis = Basis(q.base.x, -a) * q.base * Basis.from_scale(Vector3.ONE * q.k)
		q.n.transform = Transform3D(b, q.o + Vector3(0, 0.05 - 0.7 * maxf(0.0, o.rest - 0.5), 0))
		fx.world.light_actor([q.mats[0]], Vector2(q.o.x, q.o.z))
	# 石板底下透出來的月光：立著的時候一直亮，倒下來就熄掉
	var on: float = minf(1.0, o.t / 0.15) if o.phase < 2 else 1.0 - clampf(o.rest / 0.3, 0.0, 1.0)
	if on > 0.0:
		for i in 49:
			var a: float = i * TAU / 48.0
			var d := Vector3(sin(a), 0, cos(a))
			var p0: Vector3 = Vector3(o.p.x, 0, o.p.y) + d * (h.a - 0.2)
			var p1: Vector3 = Vector3(o.p.x, 0, o.p.y) + d * (h.a + 0.35)
			p0.y = Forest.height(p0.x, p0.z) + 0.07
			p1.y = Forest.height(p1.x, p1.z) + 0.10
			fx.sm.rung(p0, p1, a * 1.3 + o.t * 0.6, Vector2(0.06, 1.2), Color(Reap.GLOW, on * 0.8), i > 0)
	return o.phase < 2 or o.rest < 1.2

func _slam(o: Dictionary) -> void:
	var h: Dictionary = o.h
	var by = o.by
	o.hit = 0
	for e in fx.rubble._near(o, h.b + 0.2):
		var v: Vector2 = e.pos - o.p
		fx.rubble._hit(o, e, h.drop.merged({"gash": Vector3(0, -1, 0)}), -v.normalized() if v.length() > 0.05 else o.d, false)
	by.snd("crash", 0.40, 5.0)
	by.snd("thud", 0.40, 5.0)
	by.snd("stomp", 0.42, 4.0)
	by.quake(1.4)
	fx.gust(o.p, o.d, 1.6)
	if not by.remote:
		fx.rush = maxf(fx.rush, 0.6)
	for q in o.l:
		var c: Vector2 = o.p + q.d * (h.a + h.b) * 0.5
		fx.rubble._break(by, o.p + q.d * (h.a + 0.2), 1.0, 0, 0.0, false)
		for j in 14:
			var s := Vector2.from_angle(randf() * TAU)
			var x: Vector2 = c + s * randf_range(0.3, 1.2)
			fx.rubble._clod(Forest.ground(x.x, x.y), Vector3(s.x * 2.6 - q.d.x * 1.5, randf_range(2.4, 6.6), s.y * 2.6 - q.d.y * 1.5), randf_range(0.07, 0.20))
		fx.world.fx.dust(c.x, c.y, 3, 0.7)
	fx.rubble.l.append(o.merged({"k": "boom", "h": {"r": h.a + 0.3, "blaze": 4.2, "el": "moon"}, "done": true, "gone": 0.0, "t": 0.0}, true))      # 月光從中間的縫裡擠出來，直直往上衝
	if o.hit > 0:
		ArtEvents.run(by, "flash", {"hold": 0.12})

static func _whole(kind: String) -> ArrayMesh:
	if _made.has(kind):
		return _made[kind]
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var o := PackedFloat32Array()
	for q in Slab._pieces(kind):
		var a: Array = q[0].surface_get_arrays(0)
		for p in a[Mesh.ARRAY_VERTEX]:
			v.append(p + q[1])
		n.append_array(a[Mesh.ARRAY_NORMAL])
		c.append_array(a[Mesh.ARRAY_COLOR])
		o.append_array(a[Mesh.ARRAY_CUSTOM0])
	all[Mesh.ARRAY_VERTEX] = v
	all[Mesh.ARRAY_NORMAL] = n
	all[Mesh.ARRAY_COLOR] = c
	all[Mesh.ARRAY_CUSTOM0] = o
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_made[kind] = m
	return m

# ---------- 拖月 ----------
func _light(o: Dictionary, b: Dictionary) -> void:
	o.at = 0
	o.go = 0.0
	o.h = o.h.merged(b.h, true)
	o.c = b.c
	var l: Array = o.pts
	if not b.h.has("ring") or l.size() < 12:
		return
	var best := 1e9      # 頭尾接得起來就算圍成一圈：從頭找離劍尖最近的那一點
	var cut := -1
	for i in l.size() - 10:
		var d: float = l[i].distance_to(l[-1])
		if d < best:
			best = d
			cut = i
	if best > 1.3:
		return
	var poly := PackedVector2Array()
	var c := Vector2.ZERO
	for i in range(cut, l.size()):
		poly.append(Vector2(l[i].x, l[i].z))
		c += poly[-1]
	c /= poly.size()
	var r := 0.0
	for q in poly:
		r += q.distance_to(c) / poly.size()
	if r < 0.9:
		return
	o.ring = {"c": c, "r": r}

func _trace(o: Dictionary, dt: float) -> bool:
	var by = o.by
	var h: Dictionary = o.h
	o.t += dt
	if not fx.world.players.has(by):
		return false
	var l: Array = o.pts
	if o.at < 0:
		if o.t < h.T:
			var x: Vector3 = by.blade() * Vector3(0, 0, Rubble.TIP)
			var g := Forest.ground(x.x, x.z)
			if x.y < g.y + 0.50 and (l.is_empty() or l[-1].distance_to(g) > 0.14):
				l.append(g)
		elif o.t > h.T + h.get("stay", 0.6):
			return false
		_ribbon(o, 0, 1.0 - clampf((o.t - h.T) / h.get("stay", 0.6), 0.0, 1.0))
		return true
	o.go += dt      # 從劍這頭一路炸回起點
	var gap := 0.14
	var step := maxi(1, roundi(0.75 / gap))
	while (o.at + 1) * step < l.size() and o.go * h.v >= o.at * step * gap:
		var i: int = l.size() - 1 - o.at * step
		_pop(o, l[i], (l[maxi(0, i - 3)] - l[i]))
		o.at += 1
	var end: float = l.size() * gap / h.v
	_ribbon(o, int(o.go * h.v / gap), 1.0)
	for j in o.at:      # 光從溝裡衝上來
		var i: int = l.size() - 1 - j * step
		var t: float = o.go - j * step * gap / h.v
		if t > 0.60 or i < 1:
			continue
		for s in range(i, maxi(0, i - step) - 1, -1):
			var k := float(i - s) / step
			fx.bm.rung(l[s] - Vector3(0, 0.15, 0), l[s] + Vector3(0, h.get("tall", 2.6) * (0.8 + 0.3 * sin(s * 1.7)), 0), s * 0.35, Vector2(maxf(0.0, t - k * 0.02), 0.46), Color(Reap.GLOW, 1.0), s < i)
	if o.has("ring") and o.go > end and not o.get("rung", false):
		o.rung = true
		fx.rubble.add(by, o.c, h.ring.merged({"k": "boom", "r": o.ring.r * 1.05}), {"p": o.ring.c, "y": Forest.height(o.ring.c.x, o.ring.c.y)})
		fx.rubble._break(by, o.ring.c, 2.4, 8, o.ring.r * 0.6)
		ArtEvents.run(by, "flash", {"hold": 0.12, "rush": 0.5})
	return o.go < end + 0.6

func _pop(o: Dictionary, g: Vector3, way: Vector3) -> void:
	var c := Vector2(g.x, g.z)
	var d := Vector2(way.x, way.z).normalized()
	var side := Vector2(-d.y, d.x) * (1.0 if o.at % 2 == 0 else -1.0)
	fx.rubble._break(o.by, c, 1.0, 0, 0.0, false)
	fx.spikes(o.by, {}, [[c + side * 0.30, 0.0, side]], {"show": true, "el": "earth", "T": 0.9, "size": 0.62})
	if o.at % 2 == 0:
		o.by.snd("stomp", 0.60 + 0.02 * o.at, -1.0)
		o.by.quake(0.35)
	for e in fx.world.enemies:
		if e.alive() and not o.met.has(e) and absf(e.y + e.hover - g.y) < 2.0 and e.pos.distance_to(c) - e.radius < o.h.w:
			o.met.append(e)
			fx.rubble._hit(o, e, o.h.merged({"gash": Vector3(0, 1, 0)}), (e.pos - c).normalized() * 0.2, false)

## 溝裡的月光；cut 是最後面幾點已經炸掉了
func _ribbon(o: Dictionary, cut: int, on: float) -> void:
	var l: Array = o.pts
	if on <= 0.0:
		return
	for i in l.size() - cut:
		var d: Vector3 = l[mini(i + 1, l.size() - 1)] - l[maxi(0, i - 1)]
		var s := Vector3(-d.z, 0, d.x).normalized() * 0.20
		var up := Vector3(0, 0.08, 0)
		fx.sm.rung(l[i] - s + up, l[i] + s + up, i * 0.22, Vector2(0.06, minf(1.2, 0.3 + minf(i, l.size() - cut - 1 - i) * 0.4)), Color(Reap.GLOW, on * (0.80 + 0.12 * sin(o.t * 9.0 - i * 0.4))), i > 0)

# ---------- 收環 ----------
func _noose(o: Dictionary, dt: float) -> bool:
	var h: Dictionary = o.h
	var by = o.by
	o.t += dt
	if o.done:
		o.gone += dt
	var r: float
	if o.t < h.wait:      # 貼著地張開，繃著抖
		r = h.r * (1.0 - pow(1.0 - minf(1.0, o.t / (h.wait * 0.6)), 3.0)) + 0.03 * sin(o.t * 70.0)
	else:
		var u := clampf((o.t - h.wait) / h.T, 0.0, 1.0)
		r = lerpf(h.r, h.to, u * u)
		if not o.done:
			for e in fx.rubble._near(o, h.r):
				var v: Vector2 = e.pos - o.p
				if e.boss or e.ghost or v.length() < r:
					continue
				var to: Vector2 = o.p + v.normalized() * maxf(r, h.to)
				fx._drag(e, to)
				if not o.feet.has(e):
					o.feet[e] = [Vector3.ZERO, Vector3.ZERO]
				var sd := v.normalized().orthogonal() * 0.2
				for i in 2:
					var q: Vector2 = e.pos + sd * [1.0, -1.0][i]
					fx.hurls.furrow(o.feet[e], i, Forest.ground(q.x, q.y), v.normalized(), 0.17)
			for i in 26:      # 泥土被這一圈往內推
				var d := Vector2.from_angle(randf() * TAU)
				var q: Vector2 = o.p + d * r
				fx.rubble._clod(Forest.ground(q.x, q.y), Vector3(-d.x * randf_range(1.0, 5.0), randf_range(1.6, 4.6), -d.y * randf_range(1.0, 5.0)), randf_range(0.06, 0.15))
				if i % 4 == 0:
					fx.world.fx.dust(q.x, q.y, 1, 0.5)
			if u >= 1.0:
				o.done = true
				o.hit = 0
				var was: Dictionary = o.h
				o.h = h.merged({"r": h.to + 0.6}, true)
				for e in fx.rubble._near(o, h.to + 0.6):
					var v: Vector2 = e.pos - o.p
					fx.rubble._hit(o, e, h.merged({"gash": Vector3(-v.x, 0.2, -v.y).normalized()}), -v.normalized() * 0.1, false)
				o.h = was
				fx.rubble._break(by, o.p, 1.8, 0, 0.0)
				by.snd("crash", 0.56, 3.0)
				ArtEvents.run(by, "flash", {"hold": 0.08})
	var on: float = minf(1.0, o.t / 0.08) * (1.0 - clampf(o.gone / 0.25, 0.0, 1.0))
	if on <= 0.0:
		return false
	var pull := clampf((o.t - h.wait) / h.T, 0.0, 1.0)
	for i in 65:
		var a: float = i * TAU / 64.0
		var d := Vector3(sin(a), 0, cos(a))
		var hub := Vector3(o.p.x, 0, o.p.y)
		var p0: Vector3 = hub + d * maxf(0.1, r - 0.34)
		var p1: Vector3 = hub + d * (r + 0.10 + 1.0 * pull * (1.0 - pull) * 4.0)      # 收得愈快，後面拖得愈寬
		p0.y = Forest.height(p0.x, p0.z) + 0.10 + 0.35 * pull
		p1.y = Forest.height(p1.x, p1.z) + 0.08
		fx.sm.rung(p1, p0, a * 2.0 + o.t, Vector2(0.06, 1.3), Color(Reap.GLOW, on), i > 0)
	return true
