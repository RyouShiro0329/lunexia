class_name Cave
extends Node3D
## 廢礦坑：整座洞穴由 tools/art/cave.py 離線產生（地形、光影、道具擺放），這裡負責載入、碰撞與查詢。
## 礦坑擺在 x > X0 的地方，和戶外的地圖共用同一套座標與規則。戶外最大到正負 2000 公尺，不會碰到。
## 模型、格子與道具都是照 cave.py 的座標（從 x=140 開始）烘好的，擺進遊戲時整個往東移 DX。

const DX := 2860.0
const X0 := 140.0 + DX
const START := Vector2(166.0 + DX, -44.5)
const EXIT := Vector2(165.7 + DX, -49.2)
const ARENA := Vector2(184.0 + DX, 38.0)
const SEAL := Vector2(192.6 + DX, 28.6)          ## 頭目戰開打時被結晶封住的入口
const GATE := Vector2(171.2 + DX, 9.0)           ## 打贏才開的捷徑鐵門
const CHEST := Vector2(161.0 + DX, -12.6)
const FALL := Vector2(224.5 + DX, -12.6)         ## 瀑布
const WALL := {"c": Vector2(213.5 + DX, 3.05), "n": Vector2(0, -1), "w": 3.6}

static var _wx := 0
static var _wz := 0
static var _ox := 0.0
static var _oz := 0.0
static var _q := 0.5
static var _ls := 1.0
static var _lx := 0
static var _lz := 0
static var _fy: PackedFloat32Array
static var _cy: PackedFloat32Array
static var _wd: PackedFloat32Array
static var _lm: PackedFloat32Array
static var blocks: Array = []               ## 動態障礙：{x, z, r, h, kind}
static var pool_y := -3.22

## cave.py 裡的座標換成遊戲裡的位置
static func at(x: float, z: float) -> Vector2:
	return Vector2(x + DX, z)

static func load_data() -> void:
	if _wx > 0:
		return
	var f := FileAccess.open("res://assets/data/cave.bin", FileAccess.READ)
	_wx = f.get_32()
	_wz = f.get_32()
	_ox = f.get_float() + DX
	_oz = f.get_float()
	_q = f.get_float()
	_ls = f.get_float()
	var n := _wx * _wz * 4
	_fy = f.get_buffer(n).to_float32_array()
	_cy = f.get_buffer(n).to_float32_array()
	_wd = f.get_buffer(n).to_float32_array()
	_lx = f.get_32()
	_lz = f.get_32()
	_lm = f.get_buffer(_lx * _lz * 28).to_float32_array()

static func _smp(a: PackedFloat32Array, x: float, z: float) -> float:
	var u := clampf((x - _ox) / _q, 0.0, _wx - 1.001)
	var v := clampf((z - _oz) / _q, 0.0, _wz - 1.001)
	var i := int(u)
	var k := int(v)
	u -= i
	v -= k
	var o := i * _wz + k
	return lerpf(lerpf(a[o], a[o + 1], v), lerpf(a[o + _wz], a[o + _wz + 1], v), u)

static func height(x: float, z: float) -> float:
	return _smp(_fy, x, z)

static func ceiling(x: float, z: float) -> float:
	return _smp(_cy, x, z)

static func wall(x: float, z: float) -> float:
	return _smp(_wd, x, z)

## 動態角色的光：[冷光 Vector3, 火光強度, 火光方向]
static func light(x: float, z: float) -> Array:
	var u := clampf((x - _ox) / _ls, 0.0, _lx - 1.001)
	var v := clampf((z - _oz) / _ls, 0.0, _lz - 1.001)
	var i := int(u)
	var k := int(v)
	u -= i
	v -= k
	var o := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for c in 4:
		var w := (u if c & 1 else 1.0 - u) * (v if c & 2 else 1.0 - v)
		var at := ((i + (c & 1)) * _lz + k + (c >> 1)) * 7
		for j in 7:
			o[j] += _lm[at + j] * w
	return [Vector3(o[0], o[1], o[2]), o[3], Vector3(o[4], o[5], o[6])]

static func collide(p: Vector2, r: float, y: float) -> Array:
	var hit = null
	for _i in 2:
		var w := wall(p.x, p.y)
		if w < r:
			var e := 0.35
			var g := Vector2(wall(p.x + e, p.y) - wall(p.x - e, p.y), wall(p.x, p.y + e) - wall(p.x, p.y - e))
			if g.length_squared() < 1e-8:
				break
			g = g.normalized()
			hit = {"kind": "wall", "h": 9.0, "x": p.x - g.x, "z": p.y - g.y}
			p += g * (r - w)
	for c in blocks:
		var d := Vector2(p.x - c.x, p.y - c.z)
		var m: float = r + c.r
		var l := d.length()
		if l < m and l > 1e-4 and y < height(c.x, c.z) + c.h - 0.1:
			p = Vector2(c.x, c.z) + d / l * m
			hit = c
	return [p, hit]

var _seal: Node3D
var _gate: Node3D
var _lid: Node3D
var _drop: Node3D
var _mat := ShaderMaterial.new()

## 洞壁與地面照現在的畫風。洞裡的道具由 ModelLib.restyle 換
func restyle() -> void:
	_mat.shader = SceneLook.shader("cave")
	_mat.set_shader_parameter("rock_tex", ModelLib.tex("rock"))
	_mat.set_shader_parameter("dirt_tex", ModelLib.tex("dirt"))

func _init() -> void:
	load_data()
	blocks.clear()
	restyle()
	_mat.set_shader_parameter("noise_n", ModelLib.tex("noise"))
	_mat.set_shader_parameter("noise_l", ModelLib.tex("noise"))
	_mat.render_priority = 5      # 最後畫地形，被道具擋住的地方就不用算
	var i := 0
	while ResourceLoader.exists("res://assets/models/cave_%d.res" % i):
		var m := MeshInstance3D.new()
		m.mesh = load("res://assets/models/cave_%d.res" % i)
		m.material_override = _mat
		m.position.x = DX
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		i += 1
	_build_props()
	_build_water()
	_build_rays()
	# 入口封印、鐵門、寶箱
	_seal = Node3D.new()
	add_child(_seal)
	for k in 5:
		var a := (k - 2) * 1.05
		one("crystalC" if k % 2 == 0 else "crystalB", Vector3(SEAL.x + a * 0.72, 0, SEAL.y + a * 0.72), k * 1.3, 1.25, _seal, true)
	_gate = Node3D.new()
	add_child(_gate)
	one("gate", Vector3(GATE.x, 0, GATE.y), 0.0, 1.05, _gate)
	one("chest", Vector3(CHEST.x, 0, CHEST.y), 1.35, 1.0, self)
	_lid = one("lid", Vector3(CHEST.x, 0, CHEST.y), 1.35, 1.0, self)
	_lid.position += Vector3(-0.33 * sin(1.35), 0.42, -0.33 * cos(1.35))
	blocks.append({"x": CHEST.x, "z": CHEST.y, "r": 0.5, "h": 0.6, "kind": "log"})
	set_seal(false)
	set_gate(true)

## 單獨放一個道具，光照從光格取
func one(name: String, p: Vector3, ry: float, s: float, parent: Node3D, fade: bool = false) -> Node3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = ModelLib.env(name, fade, true)
	mm.instance_count = 1
	mm.set_instance_color(0, Color.WHITE)
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	var l := light(p.x, p.z)
	mm.set_instance_custom_data(0, Color(l[0].x, l[0].y, l[0].z, l[1]))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = Vector3(p.x, height(p.x, p.z) + p.y, p.z)
	n.rotation.y = ry
	n.scale = Vector3.ONE * s
	parent.add_child(n)
	return n

## solid：連線時只做樣子，讓晚到的同伴還進得去
func set_seal(on: bool, solid: bool = true) -> void:
	_seal.visible = on
	blocks = blocks.filter(func(b): return b.kind != "seal")
	if on and solid:
		for k in 5:
			var a := (k - 2) * 1.05
			blocks.append({"x": SEAL.x + a * 0.72, "z": SEAL.y + a * 0.72, "r": 0.8, "h": 5.0, "kind": "seal"})

func set_gate(closed: bool) -> void:
	_gate.visible = closed
	blocks = blocks.filter(func(b): return b.kind != "gate")
	if closed:
		for k in 5:
			blocks.append({"x": GATE.x + (k - 2) * 0.9, "z": GATE.y, "r": 0.45, "h": 9.0, "kind": "gate"})

func open_chest(u: float) -> void:
	_lid.rotation.x = -1.9 * u

func _build_props() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/cave_props.json"))
	var solid := {"crate": [0.5, 0.75], "barrel": [0.42, 1.0], "cart": [0.95, 1.1], "crystalA": [0.55, 2.0], "crystalB": [0.5, 2.0], "crystalC": [0.7, 3.0]}
	for q in d.props:
		q[1] += DX
	for q in d.torches:
		q[0] += DX
	for q in d.props:
		if solid.has(q[0]) and q[2] < height(q[1], q[3]) + 0.4:
			blocks.append({"x": q[1], "z": q[3], "r": solid[q[0]][0] * q[5], "h": solid[q[0]][1] * q[5], "kind": "log" if solid[q[0]][1] < 1.2 else "rock"})
	var i := 0
	while ResourceLoader.exists("res://assets/models/caveprop_%d.res" % i):      # 道具已併成大塊，光也逐頂點烘好了
		var ms: ArrayMesh = load("res://assets/models/caveprop_%d.res" % i)
		var tag := ms.surface_get_name(0).split("|")
		var n := MeshInstance3D.new()
		n.mesh = ms
		n.position.x = DX
		n.material_override = ModelLib.env_mat(tag[0], tag[1] == "1", true, Vector2.ZERO, 0.0, true)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		i += 1
	# 火把與結晶的光暈
	var h: Array = []
	for q in d.torches:
		h.append([Vector3(q[0], q[1] + 0.05, q[2]), 1.25, Color(1.0, 0.52, 0.18)])
	for q in d.props:
		if q[0].begins_with("crystal"):
			h.append([Vector3(q[1], q[2] + (0.9 * q[5] if q[0] != "crystalW" else 0.0), q[3]), 1.9 * q[5], Color(0.05, 0.30, 0.36)])
	add_child(Land.halos(h))
	# 高台的藤蔓牆。擺的位置在崖面上，高度要用崖腳的地面算，不然整片會飄到高台上方擋住視線
	var foot := height(WALL.c.x, WALL.c.y - 0.8) - height(WALL.c.x, WALL.c.y + 0.35)
	one("ivycave", Vector3(WALL.c.x, foot, WALL.c.y + 0.35), 0.0, 1.0, self)

func _build_water() -> void:
	var c := at(222.0, -12.5)
	add_child(make_pool(c, 6.6, pool_y, 1.0))
	_drop = Node3D.new()
	add_child(_drop)
	for i in 3:      # 瀑布：三片錯開的水簾
		var m := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(3.4 - i * 0.8, 10.5)
		m.mesh = qm
		m.material_override = _fall_mat(1.05 + i * 0.3)
		m.position = Vector3(225.0 + DX - i * 0.22, pool_y + 5.0, -12.6 + (i - 1) * 0.25)
		m.rotation = Vector3(0, -1.40, 0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_drop.add_child(m)

static func _fall_mat(speed: float, cave: bool = true) -> ShaderMaterial:
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://shaders/fall.gdshader")
	fm.set_shader_parameter("tex", ModelLib.tex("fall"))
	fm.set_shader_parameter("noise_l", ModelLib.tex("noise"))
	fm.set_shader_parameter("speed", speed)
	fm.set_shader_parameter("tint", Vector3(0.42, 0.74, 0.84) if cave else Vector3(0.92, 0.98, 1.0))
	return fm

static func make_pool(c: Vector2, r: float, y: float, cave: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		for k in 3:
			var r0 := r * k / 3.0
			var r1 := r * (k + 1) / 3.0
			var p := [Vector3(cos(a0) * r0, 0, sin(a0) * r0), Vector3(cos(a0) * r1, 0, sin(a0) * r1), Vector3(cos(a1) * r1, 0, sin(a1) * r1), Vector3(cos(a1) * r0, 0, sin(a1) * r0)]
			for j in [0, 1, 2, 0, 2, 3]:
				var q: Vector3 = p[j]
				st.set_normal(Vector3.UP)
				st.set_color(Color(clampf((r * 0.80 - q.length()) / (r * 0.4), 0.0, 1.0), 0, 0))
				st.add_vertex(q)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = water_mat(cave)
	m.position = Vector3(c.x, y, c.y)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

static func water_mat(cave: float) -> ShaderMaterial:
	var w := ShaderMaterial.new()
	w.shader = preload("res://shaders/water.gdshader")
	w.set_shader_parameter("tex", ModelLib.tex("water"))
	w.set_shader_parameter("noise_l", ModelLib.tex("noise"))
	w.set_shader_parameter("cave", cave)
	return w

func _build_rays() -> void:
	for i in 4:
		var m := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(5.2 + i, 17.0)
		m.mesh = qm
		var rm := ShaderMaterial.new()
		rm.shader = preload("res://shaders/ray.gdshader")
		m.material_override = rm
		m.position = Vector3(ARENA.x + sin(i * 1.6) * 1.2, 8.4, ARENA.y + cos(i * 1.6) * 1.2)
		m.rotation = Vector3(0, i * PI / 4.0, 0.10 * (i - 1.5))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
