class_name Flare
extends MeshInstance3D
## 命中、火花、火焰、震波與焦痕，邊緣都是柔的。全部併成一個網格，手機上只多一次繪製。
## 形狀在這裡排，圖案由 flare.gdshader 即時算；UV2.y 的整數是哪一種（編號見著色器），小數是亂數種子。
## 刀光（Trail）、月牙與月亮（ArtFx.pm）也用同一個著色器。

const SILVER := Color(0.80, 0.86, 0.95)      ## 刀與次元斬的銀白
const MAXQ := 180
const MAXS := 140
const N := 6                                 ## 貼地的面片一邊切幾格
static var mat: ShaderMaterial
var fx: Fx
var V := PackedVector3Array()
var C := PackedColorArray()
var U := PackedVector2Array()
var W := PackedVector2Array()
var I := PackedInt32Array()
var _am := ArrayMesh.new()
var _s: Array = []        ## 火花 [p, v, 壽命, t, 粗, 色, 重力]
var _q: Array = []        ## 會長大的面片
var _g: Array = []        ## 貼地的：震波、焦痕
var _now: Array = []      ## 這一格才畫的（火球本體）

static func make() -> ShaderMaterial:
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/flare.gdshader")
		mat.render_priority = 12
		mat.set_shader_parameter("grain", BrushMesh.grain())
	return mat

func _init(f: Fx) -> void:
	fx = f
	mesh = _am
	material_override = make()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 100, 800))

func quad(p: Vector3, x: Vector3, y: Vector3, k: float, t: float, c: Color) -> void:
	var n := V.size()
	for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
		V.append(p + x * q[0] + y * q[1])
		U.append(Vector2(q[0] * 0.5 + 0.5, q[1] * 0.5 + 0.5))
		C.append(c)
		W.append(Vector2(t, k + 0.03))
	I.append_array(PackedInt32Array([n, n + 1, n + 2, n, n + 2, n + 3]))

func seed_() -> float:
	return randf() * 0.9 + 0.02

func spark(p: Vector3, v: Vector3, life: float, w: float, c: Color, gr: float = -14.0) -> void:
	if _s.size() < MAXS:
		_s.append([p, v, life, 0.0, w, c, gr, Land.height(p.x, p.z) + 0.03])      # 地面高度只查這一次，火花飛不遠

func puff(p: Vector3, v: Vector3, r0: float, r1: float, life: float, wait: float = 0.0, hot: float = 1.0, k: int = 4, c: Color = Color.WHITE) -> void:
	if _q.size() >= MAXQ:
		return
	_q.append({"p": p, "v": v, "r0": r0, "r1": r1, "T": life, "t": -wait, "k": k + seed_(), "h": hot, "c": c, "a": randf() * TAU if k in [3, 4, 11] else 0.0})

func impact(p: Vector3, heavy: bool, slash: bool, cool: bool, el: String) -> void:
	var c := Color(1.0, 0.55, 0.22)
	if el == "moon" or slash and el == "" and not cool:
		c = Reap.GLOW
	elif cool or el == "steel":
		c = SILVER
	elif ArtFx.EL.has(el):
		c = ArtFx.EL[el][0]
	var z := fx.cam_basis.z
	# 往鏡頭拉近、等比縮小：看起來在原處，但不會被主角擋住
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam != null else p + z * 6.0
	var far := eye.distance_to(p)
	var near := maxf(2.2, far - 2.6)
	p = eye + (p - eye) * near / far
	var m := (1.45 if heavy else 1.05) * near / far
	puff(p, Vector3.ZERO, 0.55 * m, 1.05 * m, 0.16, 0.0, 1.0, 3, c)
	puff(p, Vector3.ZERO, 0.9 * m, 1.3 * m, 0.22, 0.0, 1.0, 2, Color(c, 0.75))
	var a := randf_range(0.35, 0.8) * (1.0 if randf() < 0.5 else -1.0)
	var along := fx.cam_basis * Vector3(cos(a), sin(a), 0)
	if slash:
		for j in (2 if heavy else 1):
			_q.append({"p": p + z * 0.05 + fx.cam_basis.y * j * 0.16, "v": Vector3.ZERO, "r0": 1.05 * m, "r1": 1.45 * m, "T": 0.17, "t": -0.03 * j, "k": 6.0, "h": 1.0, "c": c, "a": a})
	for i in (22 if heavy else 13):
		var side := 1.0 if randf() < 0.75 else -1.0
		var v := along * randf_range(2.5, 9.5) * side + fx.cam_basis * Vector3(randf_range(-2, 2), randf_range(-1.2, 3.2), randf_range(-0.5, 1.5))
		spark(p, v * m, randf_range(0.16, 0.42), randf_range(0.018, 0.034) * m, c.lerp(Color(0.92, 0.98, 1.0) if c.b > c.r else Color(1.0, 0.86, 0.5), randf() * 0.6))

## 打在肉上：順著 v 的一道短切痕與往那邊飛的火星，光團很小，不蓋住被打的姿勢（Feel 用）
func bite(p: Vector3, v: Vector3, k: float, slash: bool, cool: bool, el: String) -> void:
	var c := Color(1.0, 0.72, 0.42)
	if slash and el in ["", "moon"] and not cool:
		c = Reap.GLOW
	elif cool or el == "steel":
		c = SILVER
	elif ArtFx.EL.has(el):
		c = ArtFx.EL[el][0]
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		p += (cam.global_position - p).normalized() * minf(2.0, cam.global_position.distance_to(p) * 0.4)
	var b := fx.cam_basis
	var u := Vector2(v.dot(b.x), v.dot(b.y))
	var a := u.angle() if u.length() > 0.01 else randf() * TAU
	var along := b * Vector3(cos(a), sin(a), 0)
	var m := lerpf(0.75, 1.25, clampf(k - 0.7, 0.0, 1.5) / 1.5)
	if not slash:      # 鈍器與拳頭沒有切痕，靠一團白光和一圈往外擴的氣
		m *= 1.5
		puff(p, Vector3.ZERO, 0.35 * m, 0.95 * m, 0.13, 0.0, 1.0, 2, Color(1.0, 0.9, 0.75, 0.8))
	puff(p, Vector3.ZERO, 0.42 * m, 0.62 * m, 0.09, 0.0, 1.0, 3, Color(1.0, 0.97, 0.9))
	puff(p, Vector3.ZERO, 0.62 * m, 0.4 * m, 0.13, 0.0, 1.0, 11, Color(1.0, 0.97, 0.88))      # 實心的星芒，一眼看到打在哪裡
	if slash:
		_q.append({"p": p, "v": along * 2.0, "r0": 0.55 * m, "r1": 0.85 * m, "T": 0.12, "t": 0.0, "k": 6.0, "h": 1.0, "c": c, "a": a})
		if k > 1.6:
			_q.append({"p": p + b.y * 0.14, "v": along * 2.0, "r0": 0.45 * m, "r1": 0.72 * m, "T": 0.14, "t": -0.02, "k": 6.0, "h": 1.0, "c": c, "a": a + 0.16})
	for i in int(5 + 5 * k):
		spark(p, along * randf_range(3.0, 9.0) + b * Vector3(randf_range(-1.6, 1.6), randf_range(-0.8, 2.6), 0.4), randf_range(0.12, 0.3), randf_range(0.02, 0.034) * m, c.lerp(Color(1.0, 0.95, 0.85), randf() * 0.7))

## 飛行中的火球：頭是一團火，後面拖著愈來愈散的火舌
func fireball(o: Dictionary, r: float) -> void:
	var f: Vector3 = o.v.normalized()
	_now.append([o.p, r * 7.0, 2.0, 0.0, Color(1.0, 0.42, 0.10, 0.60), 0.0])
	_now.append([o.p, r * 2.5, 4.0 + fposmod(o.t * 1.7, 0.9), 0.0, Color(1.35, 1, 1, 1), o.t * 5.0])
	_now.append([o.p + f * r * 0.3, r * 1.9, 2.0, 0.0, Color(1.0, 0.88, 0.55, 1.0), 0.0])
	for i in 2:
		puff(o.p - f * randf_range(0.1, 0.5) + Vector3(randf_range(-r, r), randf_range(-r, r), randf_range(-r, r)) * 0.6, f * 3.0 + Vector3(0, 0.7, 0), r * randf_range(1.5, 2.0), r * randf_range(0.7, 1.6), randf_range(0.18, 0.30), 0.0, 1.15)
	spark(o.p, -f * randf_range(0, 3) + Vector3(randf_range(-2, 2), randf_range(-0.5, 2.5), randf_range(-2, 2)), randf_range(0.25, 0.6), 0.016, Color(1.0, 0.55, 0.15), -3.0)
	var h := Land.height(o.p.x, o.p.z)
	_g.append({"p": Vector3(o.p.x, h, o.p.z), "r": 2.0, "T": 0.001, "t": 0.0, "k": 2.0, "c": Color(1.0, 0.45, 0.12, 0.42)})

func explode(p: Vector3, r: float) -> void:
	var z := fx.cam_basis.z
	puff(p + z * 0.5, Vector3.ZERO, r * 0.6, r * 1.0, 0.12, 0.0, 1.0, 3, Color(1.0, 0.72, 0.35))
	puff(p + z * 0.3, Vector3.ZERO, r * 1.0, r * 1.3, 0.32, 0.0, 1.0, 2, Color(1.0, 0.48, 0.14, 0.75))
	for i in 6:
		var a := i * TAU / 6.0 + randf() * 0.5
		var d := Vector3(cos(a), randf_range(0.1, 0.9), sin(a))
		puff(p + d * r * 0.14, d * r * randf_range(0.8, 1.4) + Vector3(0, 0.8, 0), r * 0.20, r * randf_range(0.36, 0.46), randf_range(0.42, 0.75), randf() * 0.05, 1.12)
	for i in 2:
		puff(p + Vector3(0, 0.2, 0), Vector3(randf_range(-0.4, 0.4), 2.2 + i * 0.6, randf_range(-0.4, 0.4)), r * 0.25, r * 0.46, 0.8 + i * 0.25, 0.03 * i, 0.9)
	for i in 34:
		var a := randf() * TAU
		var s := randf_range(3.0, 10.0)
		spark(p, Vector3(cos(a) * s, randf_range(1.0, 8.0), sin(a) * s), randf_range(0.3, 0.8), randf_range(0.016, 0.034), Color(1.0, randf_range(0.42, 0.72), 0.16), -12.0)
	var b := Vector3(p.x, Land.height(p.x, p.z), p.z)
	_g.append({"p": b, "r": r * 0.62, "T": 3.0, "t": 0.0, "k": 7.0 + seed_(), "c": Color.WHITE})
	_g.append({"p": b, "r": r * 1.5, "T": 0.34, "t": 0.0, "k": 5.0, "c": Color(1.0, 0.55, 0.20, 0.95)})
	_g.append({"p": b, "r": r * 1.15, "T": 0.45, "t": 0.0, "k": 2.0, "c": Color(1.0, 0.45, 0.12, 0.8)})

func _ground(o: Dictionary, u: float) -> void:
	var n := V.size()
	if int(o.k) == 5:      # 震波：內外兩圈。地面高度只查圓心與最外圈，中間用比例推
		if not o.has("y"):
			o.y = Land.height(o.p.x, o.p.z)
			o.rim = []
			for i in 32:
				var a := i * TAU / 32.0
				o.rim.append(Land.height(o.p.x + cos(a) * o.r, o.p.z + sin(a) * o.r))
		var r: float = 0.15 + 0.85 * (1.0 - pow(1.0 - u, 2.5))
		for i in 33:
			var a := i * TAU / 32.0
			for j in 2:
				var k := r * (0.62 + 0.38 * j)
				V.append(Vector3(o.p.x + cos(a) * k * o.r, lerpf(o.y, o.rim[i % 32], k) + 0.10 + 0.10 * j, o.p.z + sin(a) * k * o.r))
				U.append(Vector2(i / 32.0, j))
				C.append(o.c)
				W.append(Vector2(u, 5.03))
			if i > 0:
				var m := n + i * 2
				I.append_array(PackedInt32Array([m - 2, m - 1, m + 1, m - 2, m + 1, m]))
		return
	if not o.has("at"):
		o.n = 2 if o.T < 0.01 else N      # 只亮一格的光不用切那麼細
		o.at = PackedVector3Array()
		for j in o.n + 1:
			for i in o.n + 1:
				var q := Vector3(o.p.x + (2.0 * i / o.n - 1.0) * o.r, 0, o.p.z + (2.0 * j / o.n - 1.0) * o.r)
				q.y = Land.height(q.x, q.z) + (0.05 if o.k >= 7.0 else 0.08)
				o.at.append(q)
	var c: Color = o.c
	if int(o.k) == 2:
		c.a *= 1.0 - u
	V.append_array(o.at)
	for j in o.n + 1:
		for i in o.n + 1:
			U.append(Vector2(float(i) / o.n, float(j) / o.n))
			C.append(c)
			W.append(Vector2(u, o.k + 0.03))
			if i < o.n and j < o.n:
				var m: int = n + j * (o.n + 1) + i
				I.append_array(PackedInt32Array([m, m + 1, m + o.n + 2, m, m + o.n + 2, m + o.n + 1]))

## 換場或回標題時全部擦掉，不然最後一格會一直留在畫面上
func clear() -> void:
	for l in [_s, _q, _g, _now]:
		l.clear()
	_am.clear_surfaces()

func step(dt: float) -> void:
	V.clear(); C.clear(); U.clear(); W.clear(); I.clear()
	for o in _g:
		_ground(o, clampf(o.t / o.T, 0.0, 1.0))
		o.t += maxf(dt, 0.0001)
	_g = _g.filter(func(o): return o.t < o.T)
	var X := fx.cam_basis.x
	var Y := fx.cam_basis.y
	var fire := _q.duplicate()
	fire.sort_custom(func(a, b): return int(a.k) == 4 and int(b.k) != 4 if (int(a.k) == 4) != (int(b.k) == 4) else a.t / a.T > b.t / b.T)      # 煙先畫、火蓋上去、閃光最後
	for o in fire:
		o.t += dt
		if o.t < 0.0 or o.t >= o.T:
			continue
		var u: float = o.t / o.T
		o.p += o.v * dt
		o.v *= exp(-2.6 * dt)
		var r := lerpf(o.r0, o.r1, 1.0 - pow(1.0 - u, 2.2))
		var x := X * cos(o.a) + Y * sin(o.a)
		var y := Y * cos(o.a) - X * sin(o.a)
		var c: Color = o.c
		var k := int(o.k)
		if k == 4:
			c = Color(o.h, 1, 1, 1)
		elif k == 2:
			c.a *= pow(1.0 - u, 1.5)
		quad(o.p, x * r, y * (r * 0.085 if k == 6 else r), o.k, u, c)
	_q = _q.filter(func(o): return o.t < o.T)
	for o in _now:
		quad(o[0], (X * cos(o[5]) + Y * sin(o[5])) * o[1], (Y * cos(o[5]) - X * sin(o[5])) * o[1], o[2], o[3], o[4])
	_now.clear()
	for o in _s:
		o[3] += dt
		o[1].y += o[6] * dt
		o[1] *= exp(-1.8 * dt)
		o[0] += o[1] * dt
		if o[0].y < o[7]:
			o[0].y = o[7]
			o[1] = Vector3(o[1].x * 0.5, -o[1].y * 0.35, o[1].z * 0.5)
		var u: float = o[3] / o[2]
		var cold: bool = o[5].b > o[5].r
		if u >= 1.0:
			continue
		var d: Vector3 = o[1] * 0.022
		if d.length() < 0.05:
			d = d.normalized() * 0.05
		var sd: Vector3 = d.cross(fx.cam_basis.z).normalized() * o[4] * (1.0 - u * 0.6)
		quad(o[0] - d, d, sd, 1.0, u, Color(o[5], 1.0 - u * u) if cold else Color(o[5].r, o[5].g * (1.0 - 0.5 * u), o[5].b * (1.0 - u), 1.0 - u * u))
	_s = _s.filter(func(o): return o[3] < o[2])
	_am.clear_surfaces()
	if I.is_empty():
		return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V
	a[Mesh.ARRAY_COLOR] = C
	a[Mesh.ARRAY_TEX_UV] = U
	a[Mesh.ARRAY_TEX_UV2] = W
	a[Mesh.ARRAY_INDEX] = I
	_am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

## 貼地往外推的震波
func ring(p: Vector3, r: float, c: Color) -> void:
	if Vector3(c.r, c.g, c.b).is_equal_approx(ArtFx.vec(ArtFx.EL.moon[0])):      # 震波的顏色傳進來時已經調淡，月色的換回本來的藍
		c = Reap.GLOW
	_g.append({"p": p, "r": r * 1.1, "T": 0.36, "t": 0.0, "k": 5.0, "c": Color(c, 0.9)})
	for i in int(4 + r * 2.0):
		var a := randf() * TAU
		spark(p + Vector3(0, 0.15, 0), Vector3(cos(a), randf_range(0.2, 0.7), sin(a)) * r * randf_range(1.2, 2.6), randf_range(0.2, 0.45), 0.02, c)

static var _ids := 0.0

## 一片月牙：從 a0 畫到 a1（-1 到 1 是整片），兩頭收尖。lift 是內緣往兩側張開多少，從正後方看才有厚度
static func blade(m: BrushMesh, c: Vector3, f: Vector3, s: Vector3, u: Vector3, r: float, w: float, lift: float, span: float, col: Color, a: float, a0: float = -1.0, a1: float = 1.0, n: int = 16, id: float = 0.0) -> void:
	var o := c - f * r * 0.75
	for side in ([1.0, -1.0] if lift > 0.0 else [0.0]):
		for i in n + 1:
			var x := lerpf(a0, a1, float(i) / n)
			var d := f * cos(x * span) + s * sin(x * span)
			var k := pow(maxf(0.0, cos(x * PI / 2.0)), 0.7)
			var end := minf(1.0, minf(i, n - i) / (n * 0.22))
			m.rung(o + d * (r - w * k) + u * lift * k * side, o + d * r, x * span * r + id * 7.3 + side * 3.1, Vector2(minf(k * 1.5, end), 8.03), Color(col, a), i > 0)

## 飛行的月牙：刃、後面拖的風、地上的反光
static func flying(m: BrushMesh, fx: Fx, o: Dictionary, h: Dictionary, a: float, dt: float) -> void:
	var f := Vector3(o.d.x, 0, o.d.y)
	var side := Vector3(-o.d.y, 0, o.d.x)
	var s := side.rotated(f, h.get("roll", 0.0))
	var u := s.cross(f)
	if u.y < 0.0:
		u = -u
	var big: bool = h.size >= 3.0
	var tip: float = absf(s.y) * h.size * 0.62 - 0.5
	var c: Vector3 = o.p + Vector3(0, maxf(0.12 * h.size - 0.2, tip) if big else clampf(tip, 0.0, 0.7), 0)
	var grow := smoothstep(0.0, 0.10, o.t)
	var r: float = h.size * (0.72 + 0.28 * grow)
	var t := (f + u * 0.38 * u.y).normalized()
	var un := s.cross(t)
	if not o.has("id"):
		_ids += 1.0
		o.id = _ids
	var col: Color = ArtFx.tone(ArtFx.el(h)[0])
	if o.has("dim"):
		col = col.darkened(0.35)
	var n := 20 if big else 14
	var ctr := c - t * r * 0.75
	var long: float = r * (0.75 if big else 0.8) * smoothstep(0.02, 0.22, o.t)
	if not o.has("dim"):
		for i in n + 1:      # 拖在後面的風
			var x := lerpf(-1.0, 1.0, float(i) / n)
			var k := pow(maxf(0.0, cos(x * PI / 2.0)), 0.6)
			var q := ctr + (t * cos(x * 1.2) + s * sin(x * 1.2)) * r * 0.93
			m.rung(q, q - f * long * (0.45 + 0.55 * k) - u * 0.10 * r * k, x * r + o.id * 3.7, Vector2(k, 9.03), Color(col, 0.85 * a), i > 0)
	blade(m, c, t, s, un, r, r * (0.46 if big else 0.42), r * 0.10 + 0.03, 1.24, col, a, -1.0, 1.0, n, o.id)
	if big and not o.has("dim"):      # 貼著地面被照亮的一道。地面高度四節查一次，中間用比例推
		var ys := []
		for i in n + 1:
			var x := lerpf(-1.0, 1.0, float(i) / n)
			var k := pow(maxf(0.0, cos(x * PI / 2.0)), 0.6)
			var q := ctr + (t * cos(x * 1.2) + s * sin(x * 1.2)) * r * 0.95
			var b := q - f * r * 0.55
			ys.append([q, b, x, k])
		for i in range(0, n + 1, 4):
			for j in 2:
				ys[i][j].y = Land.height(ys[i][j].x, ys[i][j].z) + 0.08
		for i in n + 1:
			var y: Array = ys[i]
			var lo := i - i % 4
			if i > lo:
				for j in 2:
					y[j].y = lerpf(ys[lo][j].y, ys[lo + 4][j].y, (i - lo) / 4.0)
			m.rung(y[0], y[1], y[2] * r * 0.7 + 5.0, Vector2(y[3], 9.03), Color(col, 0.8 * a), i > 0)
	if randf() < dt * (50.0 if big else 22.0):
		var x := randf_range(-0.9, 0.9)
		fx.flare.spark(ctr + (t * cos(x * 1.2) + s * sin(x * 1.2)) * r, f * h.v * randf_range(0.15, 0.5) + Vector3(randf_range(-1, 1), randf_range(0.3, 2.5), randf_range(-1, 1)), randf_range(0.25, 0.5), 0.02, col.lightened(randf() * 0.6), -5.0)

static func moon(m: BrushMesh, c: Vector3, x: Vector3, r: float, col: Color, a: float) -> void:
	x *= r / 0.64
	var y := Vector3.UP * r / 0.64
	var n := m.V.size()
	for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
		m.V.append(c + x * q[0] + y * q[1])
		m.U.append(Vector2(q[0] * 0.5 + 0.5, q[1] * 0.5 + 0.5))
		m.W.append(Vector2(0.0, 10.03))
		m.C.append(Color(col, a))
	m.I.append_array(PackedInt32Array([n, n + 1, n + 2, n, n + 2, n + 3]))
