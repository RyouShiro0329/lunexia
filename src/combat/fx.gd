class_name Fx
extends Node3D
## 粒子與地面血跡。用網點鏤空，不用半透明。

const MAXP := 400
const MAXD := 160
const BLOOD := Color(0.56, 0.09, 0.07)
const DUST := Color(0.5, 0.42, 0.3)
const LEAF := Color(0.3, 0.46, 0.26)
const SMOKE := Color(0.78, 0.76, 0.7)
const SPARK := Color(1.0, 0.9, 0.55)

var cam_basis := Basis.IDENTITY
var _p: Array = []
var _mm := MultiMesh.new()
var _dm := MultiMesh.new()
var _dn := 0
var _bursts: Array = []
var _bi := 0
var _rings: Array = []           ## 震波圈
var _ri := 0
var _after: Array = []           ## 殘影
var _amb := 0.0
const SILVER := Vector3(0.52, 0.55, 0.61)
var _cool := 0.0
var _tone := SILVER              ## 星芒與刀痕改成什麼顏色（_cool 是 1 時）
var _torches: Array = []
var _stars := [ModelLib.tex("star0"), ModelLib.tex("star1"), ModelLib.tex("star2")]

func _init() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/particle.gdshader")
	for i in 2:
		var mm: MultiMesh = _mm if i == 0 else _dm
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		mm.mesh = q
		mm.instance_count = MAXP if i == 0 else MAXD
		mm.visible_instance_count = 0
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = mat
		n.layers = PixelView.LAYER_COLOR
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 100, 400))
		add_child(n)

	for i in 16:      # 打擊特效池：前 6 個星芒，其餘是刀痕
		var b := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2.ONE
		b.mesh = qm
		var bm := ShaderMaterial.new()
		bm.shader = preload("res://shaders/burst.gdshader")
		bm.set_shader_parameter("slash", i >= 6)
		bm.render_priority = 2 if i >= 6 else 1
		b.material_override = bm
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.visible = false
		add_child(b)
		_bursts.append({"n": b, "m": bm, "t": 9.0, "s": 1.0, "r": 0.0, "p": Vector3.ZERO})

	for i in 5:
		var m := GroundRing.new()
		add_child(m)
		_rings.append({"n": m, "t": 9.0})
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/cave_props.json"))
	for q in d.torches:
		_torches.append(Vector3(q[0], q[1], q[2]))

## 命中瞬間的星芒與刀痕
func impact(p: Vector3, heavy: bool, slash: bool, cool: bool = false, el: String = "") -> void:      ## cool：次元斬用的銀白色；el 是 moon 時用月光的藍
	_cool = 1.0 if cool or el == "moon" else 0.0
	_tone = Vector3(0.34, 0.52, 0.95) if el == "moon" else SILVER
	_bi += 1
	_fire(_bi % 6, p, 2.6 if heavy else 1.7, randf() * TAU)
	if slash:
		var a := randf_range(0.7, 1.2) * (1.0 if randf() < 0.5 else -1.0)
		for j in (3 if heavy else 2):
			_fire(6 + (_bi * 3 + j) % 10, p + cam_basis.x * (j - 0.5) * 0.35, randf_range(2.2, 2.8) * (1.25 if heavy else 1.0), a)

## 刀鐔的一點寒光
func gleam(p: Vector3) -> void:
	_cool = 1.0
	_tone = SILVER
	_bi += 1
	_fire(_bi % 6, p, 0.9, 0.4)

func _fire(i: int, p: Vector3, s: float, r: float) -> void:
	var o: Dictionary = _bursts[i]
	o.m.set_shader_parameter("cool", _cool)
	o.m.set_shader_parameter("tone", _tone)
	o.t = 0.0
	o.p = p
	o.s = s
	o.r = r

func step_bursts(dt: float) -> void:
	for i in _bursts.size():
		var o: Dictionary = _bursts[i]
		var life := 0.2 if i < 6 else 0.17
		o.t += dt
		o.n.visible = o.t < life
		if o.t >= life:
			continue
		var u: float = o.t / life
		if i < 6:
			o.m.set_shader_parameter("tex", _stars[mini(2, int(u * 3.0))])
		else:
			o.m.set_shader_parameter("u", u)
		var sz := Vector3(o.s, o.s if i < 6 else 0.34, 1.0)
		o.n.global_transform = Transform3D(cam_basis * Basis(Vector3.BACK, o.r) * Basis.from_scale(sz), o.p)

## 礦坑裡的塵土要跟著環境變暗
static func lit(col: Color, x: float, z: float) -> Color:
	if x < Cave.X0:
		return col
	var l := Cave.light(x, z)
	var w: float = l[1]
	return Color(col.r * minf(1.2, l[0].x + 1.1 * w + 0.14), col.g * minf(1.2, l[0].y + 0.7 * w + 0.12), col.b * minf(1.2, l[0].z + 0.35 * w + 0.12), col.a)

## 貼地往外擴的震波圈
func shock(p: Vector3, radius: float, col: Vector3 = Vector3(1.0, 0.93, 0.78)) -> void:
	_ri = (_ri + 1) % _rings.size()
	var r: Dictionary = _rings[_ri]
	r.t = 0.0
	r.n.show_at(Vector3(p.x, Forest.height(p.x, p.z), p.z), radius, 1, col)
	for i in int(6 + radius * 2.0):
		var a := randf() * TAU
		var s := randf_range(0.6, 1.0) * radius
		add(p + Vector3(cos(a) * 0.3, 0.15, sin(a) * 0.3), Vector3(cos(a) * s * 2.4, randf_range(0.6, 2.0), sin(a) * s * 2.4), randf_range(0.18, 0.4), randf_range(0.35, 0.7), lit(Color(DUST, 0.8), p.x, p.z), 0.0, 3.4, 1.4)

func leaf_puff(p: Vector3, n: int) -> void:
	for i in n:
		add(p + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), randf_range(-0.3, 0.3)), Vector3(randf_range(-0.8, 0.8), randf_range(-0.2, 0.9), randf_range(-0.8, 0.8)), randf_range(0.06, 0.12), randf_range(0.8, 1.4), lit(LEAF, p.x, p.z), -3.2, 1.6, 0.0, false)

func steam(p: Vector3, dir: Vector3) -> void:
	for i in 3:
		add(p, dir * randf_range(0.6, 1.6) + Vector3(randf_range(-0.3, 0.3), randf_range(0.1, 0.5), randf_range(-0.3, 0.3)), randf_range(0.10, 0.18), randf_range(0.4, 0.8), lit(Color(0.86, 0.88, 0.9, 0.5), p.x, p.z), 0.0, 2.0, 2.2)

## 魔礦結晶碎片，自己會發光
func shards(p: Vector3, n: int, col: Color) -> void:
	for i in n:
		add(p, Vector3(randf_range(-3, 3), randf_range(1.0, 5.0), randf_range(-3, 3)), randf_range(0.05, 0.13), randf_range(0.5, 1.1), col.lightened(randf() * 0.5), -13.0, 0.0, 0.0, false)

func splash(p: Vector3, n: int) -> void:
	var col := lit(Color(0.78, 0.90, 0.95, 0.9), p.x, p.z)
	for i in n:
		add(p, Vector3(randf_range(-1.2, 1.2), randf_range(1.0, 2.8), randf_range(-1.2, 1.2)), randf_range(0.05, 0.10), randf_range(0.3, 0.5), col, -12.0, 0.0, 0.0, false)

## 把角色當下的姿勢複製成一瞬間的殘影
func after_image(p, col: Color = Color(0.55, 0.75, 1.0), secs: float = 0.4) -> void:
	var holder := Node3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/after.gdshader")
	mat.set_shader_parameter("col", col)
	holder.add_child(p.body.rig.snapshot(mat))
	add_child(holder)
	_after.append({"n": holder, "m": mat, "t": 0.0, "T": secs})

## 空氣中的東西：花粉、落葉；礦坑裡是浮塵、火星、晶光
func ambient(dt: float, me) -> void:
	_amb -= dt
	if _amb > 0.0 or me == null or _p.size() > MAXP - 90:
		return
	_amb = 0.09
	var c: Vector3 = me.ground()
	for s in [Vector3(-43.4, Forest.WATER, 1.0), Vector3(224.4, Cave.pool_y, -12.6)]:      # 瀑布底的水霧
		if s.distance_squared_to(c) < 900.0:
			for i in 2:
				add(s + Vector3(randf_range(-0.7, 0.7), 0.1, randf_range(-1.7, 1.7)), Vector3(randf_range(-0.6, 0.6), randf_range(0.5, 1.5), randf_range(-0.5, 0.5)), randf_range(0.25, 0.5), randf_range(0.8, 1.6), lit(Color(0.88, 0.95, 0.98, 0.45), s.x, s.z), 0.0, 1.2, 1.4)
	var a := randf() * TAU
	var r := sqrt(randf()) * 13.0
	var q := c + Vector3(cos(a) * r, randf_range(0.3, 4.0), sin(a) * r)
	if c.x > Cave.X0:
		if Cave.wall(q.x, q.z) > 0.2:
			var l := Cave.light(q.x, q.z)
			var cool: Vector3 = l[0]
			if cool.z > 0.22:
				add(q, Vector3(randf_range(-0.12, 0.12), randf_range(0.05, 0.3), randf_range(-0.12, 0.12)), randf_range(0.025, 0.06), randf_range(2.0, 4.0), Color(0.45, 0.92, 1.0, 0.9), 0.0, 0.2, -0.3)
			else:
				add(q, Vector3(randf_range(-0.2, 0.2), randf_range(-0.15, 0.1), randf_range(-0.2, 0.2)), randf_range(0.02, 0.045), randf_range(2.0, 4.0), lit(Color(0.85, 0.78, 0.66, 0.7), q.x, q.z), 0.0, 0.2)
		for t in _torches:
			if t.distance_squared_to(c) < 260.0 and randf() < 0.30:
				add(t + Vector3(randf_range(-0.08, 0.08), 0.2, randf_range(-0.08, 0.08)), Vector3(randf_range(-0.3, 0.3), randf_range(0.8, 1.9), randf_range(-0.3, 0.3)), randf_range(0.025, 0.05), randf_range(0.6, 1.3), Color(1.0, randf_range(0.5, 0.8), 0.25, 1.0), 0.0, 0.8, -0.5)
	else:
		if randf() < 0.75:
			add(q, Vector3(randf_range(0.1, 0.6), randf_range(-0.1, 0.25), randf_range(0.0, 0.4)), randf_range(0.02, 0.045), randf_range(2.5, 5.0), Color(1.0, 0.97, 0.78, 0.85), 0.0, 0.1)
		else:
			q.y = c.y + randf_range(3.0, 6.0)
			add(q, Vector3(randf_range(0.3, 1.0), randf_range(-0.5, -0.2), randf_range(0.1, 0.7)), randf_range(0.07, 0.12), randf_range(3.0, 5.0), LEAF.lightened(randf() * 0.25), -0.5, 0.5, 0.0, false)

func clear() -> void:
	for o in _after:
		o.n.queue_free()
	_after.clear()
	_p.clear()
	_dn = 0
	_mm.visible_instance_count = 0
	_dm.visible_instance_count = 0

func add(pos: Vector3, vel: Vector3, size: float, life: float, col: Color, grav: float = 0.0, drag: float = 0.0, grow: float = 0.0, fade: bool = true) -> void:
	if _p.size() >= MAXP:
		_p.pop_front()
	_p.append({"p": pos, "v": vel, "s": size, "life": life, "t": 0.0, "c": col, "g": grav, "d": drag, "gr": grow, "f": fade})

func decal(pos: Vector3, size: float, col: Color) -> void:
	var i := _dn % MAXD
	_dn += 1
	var b := Basis(Vector3.RIGHT, -PI / 2) * Basis(Vector3.FORWARD, randf() * TAU)
	_dm.set_instance_transform(i, Transform3D(b.scaled(Vector3(size, 1, size)), pos))
	_dm.set_instance_color(i, col)
	_dm.visible_instance_count = min(_dn, MAXD)

func blood(pos: Vector3, n: int, dir: Vector2) -> void:
	for i in n:
		add(pos, Vector3(dir.x * randf_range(1, 4) + randf_range(-1.5, 1.5), randf_range(1, 4.5), dir.y * randf_range(1, 4) + randf_range(-1.5, 1.5)), randf_range(0.07, 0.16), randf_range(0.4, 0.8), lit(BLOOD, pos.x, pos.z), -15.0, 0.0, 0.0, false)
	for i in 2:
		var x := pos.x + dir.x * randf_range(0.2, 1.4) + randf_range(-0.5, 0.5)
		var z := pos.z + dir.y * randf_range(0.2, 1.4) + randf_range(-0.5, 0.5)
		decal(Vector3(x, Forest.height(x, z) + 0.04, z), randf_range(0.3, 0.7), lit(Color(0.4, 0.07, 0.06), x, z))

func dust(x: float, z: float, n: int, s: float, col: Color = DUST) -> void:
	var y := Forest.height(x, z)
	for i in n:
		var a := randf() * TAU
		var r := randf_range(0.5, 2.2)
		add(Vector3(x, y + 0.15, z), Vector3(cos(a) * r, randf_range(0.3, 1.2), sin(a) * r), s * randf_range(0.6, 1.1), randf_range(0.35, 0.8), lit(Color(col, 0.7), x, z), 0.0, 2.5, 1.3)

func leaves(x: float, z: float, n: int) -> void:
	var y := Forest.height(x, z)
	for i in n:
		add(Vector3(x + randf_range(-1.2, 1.2), y + randf_range(2, 6), z + randf_range(-1.2, 1.2)), Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)), randf_range(0.08, 0.15), randf_range(1, 2), LEAF, -3.0, 1.0, 0.0, false)

func smoke(pos: Vector3, dir: Vector3, n: int) -> void:
	for i in n:
		add(pos + dir * randf_range(0.0, 0.6), dir * randf_range(0.5, 3.0) + Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 1.0), randf_range(-0.6, 0.6)), randf_range(0.25, 0.5), randf_range(0.8, 1.8), Color(SMOKE, 0.85), 0.0, 1.5, 1.6)

func sparks(pos: Vector3, n: int) -> void:
	for i in n:
		add(pos, Vector3(randf_range(-4, 4), randf_range(0, 5), randf_range(-4, 4)), randf_range(0.05, 0.09), randf_range(0.15, 0.35), SPARK, -12.0, 0.0, 0.0, false)

func step(dt: float) -> void:
	step_bursts(dt)
	for r in _rings:
		r.t += dt
		var u: float = r.t / 0.42
		r.n.visible = u < 1.0
		if u < 1.0:
			r.n.progress(1.0 - pow(1.0 - u, 2.0))
	for i in range(_after.size() - 1, -1, -1):
		var o: Dictionary = _after[i]
		o.t += dt
		o.m.set_shader_parameter("k", o.t / o.T)
		if o.t > o.T:
			o.n.queue_free()
			_after.remove_at(i)
	var j := 0
	for o in _p:
		o.t += dt
		if o.t >= o.life:
			continue
		var u: float = o.t / o.life
		o.v.y += o.g * dt
		o.v *= exp(-o.d * dt)
		o.p += o.v * dt
		if o.g < 0.0:
			var h := Forest.height(o.p.x, o.p.z)
			if o.p.y < h:
				o.p.y = h + 0.02
				o.v = Vector3(o.v.x * 0.6, -o.v.y * 0.35, o.v.z * 0.6)
		var s: float = o.s * (1.0 + o.gr * u)
		_mm.set_instance_transform(j, Transform3D(cam_basis.scaled(Vector3(s, s, s)), o.p))
		var c: Color = o.c
		if o.f:
			c.a *= 1.0 - u * u
		_mm.set_instance_color(j, c)
		_p[j] = o
		j += 1
	_p.resize(j)
	_mm.visible_instance_count = j
