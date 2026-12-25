class_name ModelLib
## 模型與材質的統一入口。資源由 tools/art 的腳本產生。

const CHAR := preload("res://shaders/char.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")
const ENV := [preload("res://shaders/env.gdshader"), preload("res://shaders/env_fade.gdshader"), preload("res://shaders/env_cut.gdshader"), preload("res://shaders/env_cut_fade.gdshader")]
const CUT := ["tree", "flame", "fartree", "tuft", "tuft2", "flower", "fern", "bush", "vine", "ivy", "hangvine", "roots", "rootgrass", "shroom", "fall"]
const WIND := {"tree": 0.09, "tuft": 0.09, "tuft2": 0.12, "flower": 0.1, "fern": 0.06, "bush": 0.05, "ivy": 0.10, "hangvine": 0.10, "roots": 0.05, "rootgrass": 0.05}
const EMIT := {"crystal": 0.85, "shroom": 0.65, "fall": 0.45}
static var _piv: Dictionary = {}
static var _bend: Dictionary = {}
static var _rig: Dictionary = {}
static var _env: Dictionary = {}
static var _white: Array = []

static func forget() -> void:
	_env.clear()

static func tex(name: String) -> Texture2D:
	var r := Look.tex(name)
	return r if r != null else load("res://assets/tex/%s.res" % name)

static func _load_piv() -> void:
	if _piv.is_empty():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/pivots.json"))
		_piv = d.piv
		_bend = d.bend
		_rig = d.rig

static func pivot(name: String) -> Vector3:
	_load_piv()
	var r := Look.rig(name.left(2))
	if not r.is_empty() and r.piv.has(name.substr(2)):
		var q: Array = r.piv[name.substr(2)]
		return Vector3(q[0], q[1], q[2]) / r.k
	var p: Array = _piv.get(name, [0, 0, 0])
	return Vector3(p[0], p[1], p[2])

static func has_part(name: String) -> bool:
	_load_piv()
	return _piv.has(name)

static func mesh(name: String) -> Mesh:
	return load("res://assets/models/%s.res" % name)

## 併成一隻的零件順序
static func rig_parts(pre: String) -> Array:
	_load_piv()
	return _rig[pre]

## 彎曲零件（披風、頭髮、尾巴）的長度
static func bend_len(name: String) -> float:
	_load_piv()
	return _bend.get(name, 0.5)

## 角色用：[本體材質, 外框材質]。flag=1 是敵人的紅框
static func make_mats(flag: float = 0.0, near_fade: float = 0.0) -> Array:
	var a := ShaderMaterial.new()
	a.shader = CHAR
	var b := ShaderMaterial.new()
	b.shader = OUTLINE
	b.set_shader_parameter("flag", flag)
	if near_fade > 0.0:
		a.set_shader_parameter("near_fade", near_fade)
		b.set_shader_parameter("near_fade", near_fade)
	return [a, b]

static func make_bend_mats(length: float, near_fade: float = 0.0) -> Array:
	var m := make_mats(0.0, near_fade)
	for x in m:
		x.set_shader_parameter("bend", length)
		for i in range(1, 4):
			x.set_shader_parameter("b%d" % i, Vector3(0, -length * i / 3.0, 0))
	return m

## 在 parent 底下放一個方塊零件：本體加外框（同一個網格，外框著色器把它往外推）
static func add_part(parent: Node3D, name: String, mats: Array, outline: bool = true) -> void:
	var m: Mesh = Look.mesh(name)
	var c := MeshInstance3D.new()
	if m != null:
		outline = false
		c.material_override = mats[0] if mats[0].shader.resource_path.contains("real") else Look.skin("katana" if name == "dao" else "hero", false)
	else:
		m = load("res://assets/models/%s.res" % name)
		c.material_override = mats[0]
	c.mesh = m
	parent.add_child(c)
	if not outline and Look.level > 1:
		parent.add_child(Node3D.new())      # 別處會以第 1 個子節點當外框來開關
	if outline:
		var o := MeshInstance3D.new()
		o.mesh = m
		o.material_override = mats[1]
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(o)

## 場景模型，每個貼圖面都配好材質。baked＝礦坑道具（光從 INSTANCE_CUSTOM 來）
static func env(name: String, fade: bool = false, baked: bool = false, lod: Vector2 = Vector2.ZERO, shrink: float = 0.0) -> ArrayMesh:
	var m: ArrayMesh = load("res://assets/models/env_%s.res" % name)
	if baked:
		m = m.duplicate()
	for i in m.get_surface_count():
		m.surface_set_material(i, env_mat(m.surface_get_name(i), fade, baked, lod, shrink))
	return m

static func env_mat(t: String, fade: bool, baked: bool = false, lod: Vector2 = Vector2.ZERO, shrink: float = 0.0, vbaked: bool = false) -> ShaderMaterial:
	var k := "%s|%s|%s|%s|%s|%s" % [t, fade, baked, lod, shrink, vbaked]
	if _env.has(k):
		return _env[k]
	var m := ShaderMaterial.new()
	m.shader = ENV[(1 if fade else 0) + (2 if t in CUT else 0)]
	if t == "rockmoss":
		m.set_shader_parameter("moss", true)
		m.set_shader_parameter("tex", tex("rock"))
		m.set_shader_parameter("grass_tex", tex("grass") if Look.level == 0 else Look.tex("moss"))
		m.set_shader_parameter("nor", Look.tex("rock_n"))
	elif t == "glow":
		m.set_shader_parameter("glow", true)
	elif t == "flame":
		m.set_shader_parameter("flame", true)
	elif t == "dark":
		m.set_shader_parameter("dark", true)
	else:
		var x := "branch" if t == "tree" else t
		m.set_shader_parameter("tex", tex(x))
		m.set_shader_parameter("tex_px", float(tex(x).get_width()))
		m.set_shader_parameter("wind", WIND.get(t, 0.0))
		m.set_shader_parameter("emit", EMIT.get(t, 0.0))
		m.set_shader_parameter("scroll", 0.75 if t == "fall" else 0.0)
		if t == "tree":
			m.set_shader_parameter("two", true)
			m.set_shader_parameter("tex2", tex("bark"))
			m.set_shader_parameter("nor2", Look.tex("bark_n"))
		if Look.tex(x + "_n") != null:
			m.set_shader_parameter("nor", Look.tex(x + "_n"))
			m.set_shader_parameter("has_nor", true)
	m.set_shader_parameter("baked", baked)
	m.set_shader_parameter("vbaked", vbaked)
	m.set_shader_parameter("lod", lod)
	m.set_shader_parameter("shrink", shrink)
	_env[k] = m
	return m
