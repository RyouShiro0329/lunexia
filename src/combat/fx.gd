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

func clear() -> void:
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
		add(pos, Vector3(dir.x * randf_range(1, 4) + randf_range(-1.5, 1.5), randf_range(1, 4.5), dir.y * randf_range(1, 4) + randf_range(-1.5, 1.5)), randf_range(0.07, 0.16), randf_range(0.4, 0.8), BLOOD, -15.0, 0.0, 0.0, false)
	for i in 2:
		var x := pos.x + dir.x * randf_range(0.2, 1.4) + randf_range(-0.5, 0.5)
		var z := pos.z + dir.y * randf_range(0.2, 1.4) + randf_range(-0.5, 0.5)
		decal(Vector3(x, Forest.height(x, z) + 0.04, z), randf_range(0.3, 0.7), Color(0.4, 0.07, 0.06))

func dust(x: float, z: float, n: int, s: float, col: Color = DUST) -> void:
	var y := Forest.height(x, z)
	for i in n:
		var a := randf() * TAU
		var r := randf_range(0.5, 2.2)
		add(Vector3(x, y + 0.15, z), Vector3(cos(a) * r, randf_range(0.3, 1.2), sin(a) * r), s * randf_range(0.6, 1.1), randf_range(0.35, 0.8), Color(col, 0.7), 0.0, 2.5, 1.3)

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
