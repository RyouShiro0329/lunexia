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
var _after: Array = []           ## 殘影
var _amb := 0.0
var _torches: Array = []
var flare := Flare.new(self)     ## 命中、火花、火焰、震波

func _init() -> void:
	add_child(flare)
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

	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/cave_props.json"))
	for q in d.torches:
		_torches.append(Vector3(q[0], q[1], q[2]))

## 命中瞬間的閃光、切口與火花。cool：次元斬用的銀白色；el：招式的屬性，決定顏色
func impact(p: Vector3, heavy: bool, slash: bool, cool: bool = false, el: String = "") -> void:
	flare.impact(p, heavy, slash, cool, el)

## 刀鐔的一點寒光
func gleam(p: Vector3) -> void:
	flare.puff(p + cam_basis.z * 0.3, Vector3.ZERO, 0.5, 0.95, 0.24, 0.0, 1.0, 3, Flare.SILVER)

## 礦坑裡的塵土要跟著環境變暗
static func lit(col: Color, x: float, z: float) -> Color:
	if x < Cave.X0:
		return col
	var l := Cave.light(x, z)
	var w: float = l[1]
	return Color(col.r * minf(1.2, l[0].x + 1.1 * w + 0.14), col.g * minf(1.2, l[0].y + 0.7 * w + 0.12), col.b * minf(1.2, l[0].z + 0.35 * w + 0.12), col.a)

## 貼地往外擴的震波圈
func shock(p: Vector3, radius: float, col: Vector3 = Vector3(1.0, 0.93, 0.78)) -> void:
	flare.ring(p, radius, Color(col.x, col.y, col.z))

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
	for s in Land.cur.mists + [Vector3(224.4 + Cave.DX, Cave.pool_y, -12.6)]:      # 瀑布底的水霧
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
	flare.clear()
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
		decal(Vector3(x, Land.height(x, z) + 0.04, z), randf_range(0.3, 0.7), lit(Color(0.4, 0.07, 0.06), x, z))

## 一刀砍下去：血順著 d 噴成一道。回傳等一下要落在地上的血跡 [幾秒後, 位置, 大小]（Feel 用）
func gore(pos: Vector3, d: Vector2, k: float, dead: bool) -> Array:
	var side := Vector2(-d.y, d.x)
	var front := pos + cam_basis.z * 0.7      # 往鏡頭挪一點，不會被敵人的身體擋住
	for i in int(10 * k + (14 if dead else 6)):
		var s := randf_range(1.5, 7.0) * (0.85 + 0.25 * k)
		var v := d * s + side * randf_range(-0.34, 0.34) * s
		add(front + Vector3(0, randf_range(-0.3, 0.2), 0), Vector3(v.x, randf_range(0.4, 3.6), v.y), 0.15 if randf() < 0.3 else randf_range(0.06, 0.1), randf_range(0.4, 0.85), lit(BLOOD.lerp(Color(0.32, 0.05, 0.05), randf()), pos.x, pos.z), -17.0, 0.0, 0.0, false)
	var out := []
	for i in int(3 + 2.5 * k + (4 if dead else 0)):
		var r := randf_range(0.25, 0.8 + 0.75 * k)
		var x := pos.x + d.x * r + side.x * randf_range(-0.3, 0.3) * r
		var z := pos.z + d.y * r + side.y * randf_range(-0.3, 0.3) * r
		out.append([0.1 + r * 0.14, Vector3(x, Land.height(x, z) + 0.04, z), randf_range(0.34, 0.6) if i == 0 else randf_range(0.12, 0.32)])
	return out

func stain(p: Vector3, size: float) -> void:
	decal(p, size, lit(Color(0.4, 0.07, 0.06), p.x, p.z))

func dust(x: float, z: float, n: int, s: float, col: Color = DUST) -> void:
	var y := Land.height(x, z)
	for i in n:
		var a := randf() * TAU
		var r := randf_range(0.5, 2.2)
		add(Vector3(x, y + 0.15, z), Vector3(cos(a) * r, randf_range(0.3, 1.2), sin(a) * r), s * randf_range(0.6, 1.1), randf_range(0.35, 0.8), lit(Color(col, 0.7), x, z), 0.0, 2.5, 1.3)

func leaves(x: float, z: float, n: int) -> void:
	var y := Land.height(x, z)
	for i in n:
		add(Vector3(x + randf_range(-1.2, 1.2), y + randf_range(2, 6), z + randf_range(-1.2, 1.2)), Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)), randf_range(0.08, 0.15), randf_range(1, 2), LEAF, -3.0, 1.0, 0.0, false)

func smoke(pos: Vector3, dir: Vector3, n: int) -> void:
	for i in n:
		add(pos + dir * randf_range(0.0, 0.6), dir * randf_range(0.5, 3.0) + Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 1.0), randf_range(-0.6, 0.6)), randf_range(0.25, 0.5), randf_range(0.8, 1.8), Color(SMOKE, 0.85), 0.0, 1.5, 1.6)

func sparks(pos: Vector3, n: int) -> void:
	for i in n:
		add(pos, Vector3(randf_range(-4, 4), randf_range(0, 5), randf_range(-4, 4)), randf_range(0.05, 0.09), randf_range(0.15, 0.35), SPARK, -12.0, 0.0, 0.0, false)

func step(dt: float) -> void:
	flare.step(dt)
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
			var h := Land.height(o.p.x, o.p.z)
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
