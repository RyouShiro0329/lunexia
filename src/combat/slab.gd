class_name Slab
extends RefCounted
## 被劍掀起來、整塊翻過去的地。以遠端那條邊為軸：近的那邊先被掀起一點，拉斷之後立起來，過了頂點自己倒下去，砸在前面碎成九塊。
## 轉多快照一塊板子繞著邊轉的重力算：立起來的時候愈來愈慢，倒下去愈來愈快。
## 站在上面的敵人一起被掀到前面，再被整塊地蓋住。頭目太重掀不動：地抬到一半就在牠身上撞碎，兩下都會痛。
## 由 Rubble 的 flip 放出來：{f 近的那邊離人多遠, r 前後多長（左右差不多寬）, wait 掀幾秒才斷, 命中欄位是斷開那一下, drop 砸下去那一下的命中欄位, rift 砸下去之後再裂出去的地裂}

const CELL := 0.2
const N := 12                    ## 前後左右各幾格
const LONG := CELL * N
const PULL := 14.0               ## 重力讓它轉多快（弧度／秒平方）
const OFF := 6.2                 ## 拉斷的那一瞬間轉多快（弧度／秒）
const BEND := 0.20               ## 掀到幾弧度才斷
const STAY := 0.9                ## 碎塊留幾秒
const JAM := 0.72                ## 上面站著頭目：抬到幾弧度就撞碎
const TOP := {"grass": ["357036", "2b5f30", "42803a", "5fa045", "2a5b30", "4f8f3f"], "dirt": ["7e5e3f", "8d6c49", "6e5036", "9b7a55", "66645f"]}
const UNDER := ["5b4330", "443122", "6b5038", "4d3827", "7a6248"]

static var _made := {}           ## 地面種類 -> 九塊碎片 [網格, 中心]

var fx: ArtFx
var l: Array = []

func _init(f: ArtFx) -> void:
	fx = f

func clear() -> void:
	for o in l:
		o.n.queue_free()
	l.clear()

func add(o: Dictionary) -> void:
	var h: Dictionary = o.h
	var k: float = h.r / LONG
	var d: Vector2 = o.d
	var a := Forest.ground(o.p.x + d.x * h.f, o.p.y + d.y * h.f)
	var b := Forest.ground(o.p.x + d.x * (h.f + h.r), o.p.y + d.y * (h.f + h.r))
	var c := Forest.ground(b.x + d.x * h.r, b.z + d.y * h.r)
	var ax := (a - b).normalized()
	var side := Vector3.UP.cross(ax).normalized()
	var stop: bool = fx.world.forest.blocked(Vector2(c.x, c.z), c.y + 0.5) or absf(c.y - b.y) > 1.2
	var kind := "dirt" if b.x > Cave.X0 or fx.world.forest.on_path(b.x, b.z, 1.5) else "grass"
	var n := Node3D.new()
	var mats := ModelLib.make_mats()
	var bits: Array = []
	for q in _pieces(kind):
		var m := Node3D.new()
		for i in 2:
			var x := MeshInstance3D.new()
			x.mesh = q[0]
			x.material_override = mats[i]
			if i == 1:
				x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.add_child(x)
		n.add_child(m)
		bits.append({"n": m, "c": q[1], "v": Vector3.ZERO, "w": Vector3.UP, "s": 0.0, "at": Transform3D()})
	fx.add_child(n)
	o.merge({"n": n, "mats": mats, "bits": bits, "size": k, "o": b, "base": Basis(side, ax.cross(side), ax), "a": 0.0, "v": 0.0, "steep": absf(a.y - b.y) > 0.9,
		"end": 1.9 if stop else PI - atan2(a.y - b.y, h.r) - atan2(c.y - b.y, h.r), "no": o.by.serial, "phase": 0, "rest": 0.0, "jam": false}, true)
	l.append(o)
	_rim(o, a, b)
	_place(o)

func step(dt: float) -> void:
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		o.t += dt
		if o.phase == 0:
			_strain(o)
		elif o.phase == 1:
			_turn(o, dt)
		elif o.phase == 2:
			_scatter(o, dt)
		else:      # 掀到一半被打斷，地又落回去
			o.a = maxf(0.0, o.a - 1.6 * dt)
			_place(o)
			o.rest += dt
		if o.phase >= 2 and o.rest > (STAY + 0.6 if o.phase == 2 else 0.3):
			o.n.queue_free()
			l.remove_at(i)
			continue
		fx.world.light_actor([o.mats[0]], Vector2(o.o.x, o.o.z))

## 還連著：近的那邊被一點一點掀起來，一直在抖，土從縫裡掉下來，縫裡透出光
func _strain(o: Dictionary) -> void:
	var by = o.by
	if not fx.world.players.has(by) or by.serial != o.no or by.state != "atk":
		o.phase = 3
		return
	var s := clampf(o.t / o.h.wait, 0.0, 1.0)
	o.a = BEND * s * s + 0.014 * sin(o.t * 75.0) * s
	_place(o)
	for i in 3:
		var q := _edge(o, randf_range(-0.5, 0.5))
		fx.rubble._clod(q, Vector3(randf_range(-0.8, 0.8), randf_range(0.6, 2.2), randf_range(-0.8, 0.8)), randf_range(0.05, 0.12))
	for i in 9:
		var q := _edge(o, i / 8.0 - 0.5)
		fx.bm.rung(q - Vector3(0, 0.25, 0), q + Vector3(0, 0.25 + 0.5 * s, 0), i * 0.7, Vector2(0.12, 0.30), Color(Reap.GLOW, 0.8 * s), i > 0)
	if s >= 1.0:
		_snap(o)

## 拉斷：站在上面的全部挨一下，小型的跟著被掀過去
func _snap(o: Dictionary) -> void:
	var by = o.by
	o.phase = 1
	o.v = OFF
	o.hit = 0
	for e in _under(o, o.h.f - 0.4, o.h.f + o.h.r + 0.1):
		var far: float = (Vector2(o.o.x, o.o.z) - e.pos).dot(o.d)      # 離軸多遠，翻過去就落在另一邊多遠
		fx.rubble._hit(o, e, o.h.merged({"gash": Vector3(o.d.x * 0.3, 1, o.d.y * 0.3)}), o.d, false)
		fx.rubble._sip(by)
		if e.boss:
			o.end = JAM
			o.jam = true
		elif not e.ghost:
			fx.rubble.pulls.append({"e": e, "v": o.d * clampf(far * 2.0, 1.2, o.h.r * 1.6), "t": 0.0, "T": 0.50})
	by.snd("crash", 0.62, 2.0)
	by.snd("stomp", 0.50, 2.0)
	by.quake(0.8)
	fx.gust(o.p, o.d, 1.2)
	var c: Vector2 = o.p + o.d * (o.h.f + o.h.r * 0.5)
	for i in 34:      # 底下露出來的土：中間深、邊上碎
		var v: Vector2 = Vector2(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5)) * o.h.r
		var q: Vector2 = c + o.d * v.x + Vector2(-o.d.y, o.d.x) * v.y
		var f: float = maxf(absf(v.x), absf(v.y)) / (0.5 * o.h.r)
		var s := lerpf(1.0, 0.35, f)
		fx.world.fx.decal(Vector3(q.x, Forest.height(q.x, q.y) + 0.05, q.y), s, fx.world.fx.lit(Rubble.SOIL[1].darkened(lerpf(0.45, 0.1, f) * randf_range(0.7, 1.2)), q.x, q.y))
	for i in 40:
		var q := _edge(o, randf_range(-0.5, 0.5))
		fx.rubble._clod(q, Vector3(o.d.x * randf_range(0.5, 3.5) + randf_range(-1.2, 1.2), randf_range(3.0, 7.5), o.d.y * randf_range(0.5, 3.5) + randf_range(-1.2, 1.2)), randf_range(0.08, 0.20))
	for i in 5:
		var q := _edge(o, i / 4.0 - 0.5)
		fx.world.fx.dust(q.x, q.z, 2, 0.55)

func _turn(o: Dictionary, dt: float) -> void:
	for i in 2:      # 分兩小步算，畫面跑得慢也不會轉過頭
		o.v = maxf(1.5, o.v - PULL * cos(o.a) * dt * 0.5)
		o.a += o.v * dt * 0.5
	if o.a >= o.end:
		o.a = o.end
		_place(o)
		_crash(o)
		return
	_place(o)
	for i in 3:      # 一路掉土
		var b: Dictionary = o.bits[randi() % o.bits.size()]
		fx.rubble._clod(b.n.global_position, Vector3(randf_range(-1, 1), randf_range(-0.5, 1.5), randf_range(-1, 1)), randf_range(0.05, 0.13))

## 砸在前面：碎成一塊一塊，底下的全部挨一下
func _crash(o: Dictionary) -> void:
	var by = o.by
	o.phase = 2
	o.hit = 0
	var h: Dictionary = o.h.drop
	var c: Vector2 = Vector2(o.o.x, o.o.z) + o.d * o.h.r * (-0.4 if o.jam else 0.5)
	for e in _under(o, o.h.f - 0.4 if o.jam else o.h.f + o.h.r - 0.2, o.h.f + (o.h.r + 0.1 if o.jam else o.h.r * 2.0 + 0.3)):
		fx.rubble._hit(o, e, h.merged({"gash": Vector3(0, -1, 0)}), o.d, false)
	for b in o.bits:
		var out: Vector3 = b.n.position - Vector3(c.x, o.o.y, c.y)
		b.at = b.n.transform
		b.v = Vector3(out.x, 0, out.z).limit_length(1.0) * randf_range(0.9, 2.2) + Vector3(0, randf_range(1.0, 2.6), 0)
		b.w = Vector3(randf_range(-1, 1), randf_range(-0.3, 0.3), randf_range(-1, 1)).normalized()
		b.s = randf_range(1.2, 3.2)
	by.snd("crash", 0.44, 3.0)
	by.snd("thud", 0.42, 4.0)
	by.snd("stomp", 0.45, 3.0)
	by.quake(1.2)
	fx.gust(c, o.d, 1.4)
	if not by.remote:
		fx.rush = maxf(fx.rush, 0.5)
	for i in roundi(34.0 * o.h.r):
		var d := Vector2.from_angle(randf() * TAU)
		var q: Vector2 = c + d * o.h.r * randf_range(0.2, 0.62)
		fx.rubble._clod(Forest.ground(q.x, q.y), Vector3(d.x * 3.6, randf_range(2.0, 6.0), d.y * 3.6), randf_range(0.07, 0.19))
	for i in 18:
		var d := Vector2.from_angle(i * TAU / 18.0)
		for f in [0.55, 0.85]:
			fx.world.fx.dust(c.x + d.x * o.h.r * f, c.y + d.y * o.h.r * f, 1, 0.6)
	if o.hit > 0:
		ArtEvents.run(by, "flash", {"hold": 0.10})
	if o.h.has("rift"):
		fx.rubble.add(by, o.c, o.h.rift, {"p": Vector2(o.o.x, o.o.z) + o.d * o.h.r * (0.0 if o.jam else 0.7), "y": o.o.y, "d": o.d})

## 碎塊彈一下、滾一下，躺一會兒再沉進土裡
func _scatter(o: Dictionary, dt: float) -> void:
	o.rest += dt
	for b in o.bits:
		if b.v != Vector3.ZERO:
			b.v.y -= 15.0 * dt
			b.at.origin += b.v * dt
			b.at.basis = Basis(b.w, b.s * dt) * b.at.basis
			var y: float = Forest.height(b.at.origin.x, b.at.origin.z) + 0.10 * o.size
			if b.at.origin.y < y and b.v.y < 0.0:
				b.at.origin.y = y
				b.v = Vector3.ZERO
				fx.world.fx.dust(b.at.origin.x, b.at.origin.z, 1, 0.4)
		elif o.rest > STAY:
			b.at.origin.y -= 1.0 * dt
		b.n.transform = b.at

## 前方 a 到 b 公尺、這塊地這麼寬的範圍裡有誰
func _under(o: Dictionary, a: float, b: float) -> Array:
	return fx.rubble._near(o, b).filter(func(e):
		var v: Vector2 = e.pos - o.p
		var f := v.dot(o.d)
		return f > a - e.radius * 0.5 and f < b + e.radius * 0.5 and absf(v.cross(o.d)) < o.h.r * 0.5 + e.radius * 0.7)

## 近的那條邊上的一點，s 是左右（-0.5～0.5）
func _edge(o: Dictionary, s: float) -> Vector3:
	return o.o + Basis(o.base.x, -o.a) * (o.base * Vector3(s * o.h.r * 0.9, 0, o.h.r * 0.96))

func _place(o: Dictionary) -> void:
	var b: Basis = Basis(o.base.x, -o.a) * o.base * Basis.from_scale(Vector3.ONE * o.size)
	for q in o.bits:
		q.n.transform = Transform3D(b, o.o + b * (q.c as Vector3))
		q.n.visible = o.a > 0.03 or o.phase == 1      # 還沒掀開之前跟地面一樣平，不用畫

## 沿著邊緣裂開的縫
func _rim(o: Dictionary, a: Vector3, b: Vector3) -> void:
	var s: Vector2 = Vector2(-o.d.y, o.d.x) * o.h.r * 0.5
	var l0 := [Vector2(b.x, b.z) + s, Vector2(a.x, a.z) + s, Vector2(a.x, a.z) - s, Vector2(b.x, b.z) - s]
	var cr: Array = []
	var was := Vector3.ZERO
	for i in 3:
		for j in 6:
			var q: Vector2 = (l0[i] as Vector2).lerp(l0[i + 1], j / 5.0) + Vector2(randf_range(-0.16, 0.16), randf_range(-0.16, 0.16))
			var g := Forest.ground(q.x, q.y) + Vector3(0, 0.05, 0)
			if was != Vector3.ZERO and j > 0:
				cr.append([was, g, randf_range(0.05, 0.11), 0.55 + 0.10 * absf(i + j / 5.0 - 1.5)])      # 從劍插著的那邊往兩側裂過去
			was = g
	fx.rubble._crack(cr, false)

# ---------- 模型 ----------
## 一塊地切成九塊碎片。座標：左右 x、上 y、從軸往人的方向 z
static func _pieces(kind: String) -> Array:
	if _made.has(kind):
		return _made[kind]
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var seeds: Array = []
	for i in 9:
		seeds.append(Vector2((i % 3 + 0.5 + r.randf_range(-0.28, 0.28)) * N / 3.0, (i / 3 + 0.5 + r.randf_range(-0.28, 0.28)) * N / 3.0))
	var own := {}      # 哪一格屬於哪一塊；四個角缺一些，邊緣才不會太整齊
	for x in N:
		for z in N:
			var q := Vector2(x + 0.5, z + 0.5)
			var e := (q / N * 2.0 - Vector2.ONE).abs()
			if pow(e.x, 5.0) + pow(e.y, 5.0) + r.randf_range(-0.20, 0.20) > 1.0:
				continue
			var best := 0
			for i in 9:
				if q.distance_to(seeds[i]) < q.distance_to(seeds[best]):
					best = i
			own[Vector2i(x, z)] = best
	var up := {}
	var low := {}
	var off := {}      # 每個角都歪一點，才不會像格子布
	for x in N + 1:
		for z in N + 1:
			var e := (Vector2(x, z) / N * 2.0 - Vector2.ONE).abs()
			up[Vector2i(x, z)] = r.randf_range(0.0, 0.05)
			low[Vector2i(x, z)] = -lerpf(0.50, 0.20, maxf(e.x, e.y)) + r.randf_range(-0.11, 0.11)
			off[Vector2i(x, z)] = Vector2(r.randf_range(-0.3, 0.3), r.randf_range(-0.3, 0.3)) * CELL
	var out: Array = []
	for i in 9:
		var cells: Array = own.keys().filter(func(q): return own[q] == i)
		if cells.is_empty():
			continue
		var c := Vector3.ZERO
		for q in cells:
			c += Vector3((q.x + 0.5 - N * 0.5) * CELL, -0.16, (q.y + 0.5) * CELL)
		c /= cells.size()
		var v := PackedVector3Array()
		var nn := PackedVector3Array()
		var col := PackedColorArray()
		var o := PackedFloat32Array()
		var face := func(p: Array, n: Vector3, shade: Color) -> void:
			for j in [0, 1, 2, 0, 2, 3]:
				var w: Vector3 = p[j] - c
				v.append(w)
				nn.append(n)
				col.append(shade)
				var d := w.normalized()
				o.append_array([d.x * 0.45 + 0.5, d.y, d.z])
		for q in cells:
			var at := func(dx: int, dz: int, t: Dictionary) -> Vector3:
				var w: Vector2 = off[q + Vector2i(dx, dz)]
				return Vector3((q.x + dx - N * 0.5) * CELL + w.x, t[q + Vector2i(dx, dz)], (q.y + dz) * CELL + w.y)
			var hi := Color(TOP[kind][r.randi() % TOP[kind].size()])
			var deep: float = 0.5 + 0.5 * sin(q.x * 0.9 + 1.3) * cos(q.y * 0.75 + 0.4)      # 一片一片深淡不同，不是一格一個顏色
			var lo := Color(UNDER[0]).lerp(Color(UNDER[1]), deep).lerp(Color(UNDER[r.randi() % UNDER.size()]), 0.35)
			if r.randf() < 0.035:
				lo = Color("7a756f")      # 夾在土裡的石頭
			face.call([at.call(0, 0, up), at.call(1, 0, up), at.call(1, 1, up), at.call(0, 1, up)], Vector3.UP, hi)
			var u: Array = [at.call(0, 1, low), at.call(1, 1, low), at.call(1, 0, low), at.call(0, 0, low)]
			var un: Vector3 = (u[2] - u[0]).cross(u[3] - u[1]).normalized()
			face.call(u, un if un.y < 0.0 else -un, lo)
			for s in [[Vector2i(1, 0), [1, 1], [1, 0]], [Vector2i(-1, 0), [0, 0], [0, 1]], [Vector2i(0, 1), [0, 1], [1, 1]], [Vector2i(0, -1), [1, 0], [0, 0]]]:
				if own.get(q + s[0], -1) == i:
					continue
				var a: Vector3 = at.call(s[1][0], s[1][1], up)
				var b: Vector3 = at.call(s[2][0], s[2][1], up)
				var a2: Vector3 = at.call(s[1][0], s[1][1], low)
				var b2: Vector3 = at.call(s[2][0], s[2][1], low)
				var way := Vector3(s[0].x, 0, s[0].y)
				var am := a.lerp(a2, 0.28)
				var bm := b.lerp(b2, 0.28)
				face.call([a, b, bm, am], way, lo.lerp(hi, 0.35))
				face.call([am, bm, b2, a2], way, lo.darkened(r.randf() * 0.2))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nn
		arr[Mesh.ARRAY_COLOR] = col
		arr[Mesh.ARRAY_CUSTOM0] = o
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.append([m, c])
	_made[kind] = out
	return out
