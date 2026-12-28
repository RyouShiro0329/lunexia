class_name ModelLib
## 模型與材質的統一入口。資源由 tools/art 的腳本產生。

const CHAR := preload("res://shaders/char.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")
const ARMS := ["sword"]      ## 已經換成圖轉立體的武器：模型 arm_名稱、貼圖 arm_名稱，有自己的材質
const ENV := ["env", "env_fade", "env_cut", "env_cut_fade"]
const CUT := ["tree", "maple", "bamboo", "flame", "fartree", "tuft", "tuft2", "flower", "fern", "bush", "vine", "ivy", "hangvine", "roots", "rootgrass", "shroom", "fall", "straw"]
const WIND := {"tree": 0.09, "maple": 0.08, "bamboo": 0.16, "tuft": 0.09, "tuft2": 0.12, "flower": 0.1, "fern": 0.06, "bush": 0.05, "ivy": 0.10, "hangvine": 0.10, "roots": 0.05, "rootgrass": 0.05, "straw": 0.03}
const LEAFY := ["tree", "maple", "bamboo"]      ## 三種樹共用枝葉與樹皮的貼圖，顏色由著色器分
const EMIT := {"crystal": 0.85, "shroom": 0.65, "fall": 0.45}
static var _piv: Dictionary = {}
static var _bend: Dictionary = {}
static var _rig: Dictionary = {}
static var _env: Dictionary = {}
static var _white: Array = []

static func tex(name: String) -> Texture2D:
	return load(SceneLook.file("tex", name))

static func _load_piv() -> void:
	if _piv.is_empty():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/pivots.json"))
		_piv = d.piv
		_bend = d.bend
		_rig = d.rig

static func pivot(name: String) -> Vector3:
	_load_piv()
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

## 圖轉立體的武器用的 [本體材質, 外框材質]。第一次用到才做，記在 mats[0] 身上，也接在 mats 後面讓打光、變淡一起管
static func arm_mats(name: String, mats: Array) -> Array:
	var id := "arm_" + name
	if not mats[0].has_meta(id):
		var l: Array = []
		for i in 2:
			var x := ShaderMaterial.new()
			x.shader = load("res://shaders/arm%s.gdshader" % ["", "_line"][i])
			x.set_shader_parameter("atlas", tex(id))
			x.set_shader_parameter("near_fade", mats[i].get_shader_parameter("near_fade") if mats[i].get_shader_parameter("near_fade") != null else 0.0)
			l.append(x)
		mats[0].set_meta(id, l)
		mats.append_array(l)
	return mats[0].get_meta(id)

static func make_bend_mats(length: float, near_fade: float = 0.0) -> Array:
	var m := make_mats(0.0, near_fade)
	for x in m:
		x.set_shader_parameter("bend", length)
		for i in range(1, 4):
			x.set_shader_parameter("b%d" % i, Vector3(0, -length * i / 3.0, 0))
	return m

## 在 parent 底下放一個方塊零件：本體加外框（同一個網格，外框著色器把它往外推）
static func add_part(parent: Node3D, name: String, mats: Array, outline: bool = true) -> void:
	var arm := name in ARMS
	var m: Mesh = mesh("arm_" + name if arm else name)
	var mm := arm_mats(name, mats) if arm else mats
	var c := MeshInstance3D.new()
	c.mesh = m
	c.material_override = mm[0]
	c.set_meta("arm", name if arm else "")
	parent.add_child(c)
	if outline:
		var o := MeshInstance3D.new()
		o.mesh = m
		o.material_override = mm[1]
		o.set_meta("arm", name if arm else "")
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(o)

## 場景模型，每個貼圖面都配好材質。baked＝礦坑道具（光從 INSTANCE_CUSTOM 來）
static func env(name: String, fade: bool = false, baked: bool = false, lod: Vector2 = Vector2.ZERO, shrink: float = 0.0) -> ArrayMesh:
	var m: ArrayMesh = load(SceneLook.file("models", "env_" + name))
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
	_dress(m, t, fade)
	if t == "rockmoss":
		m.set_shader_parameter("moss", true)
	elif t == "glow":
		m.set_shader_parameter("glow", true)
	elif t == "flame":
		m.set_shader_parameter("flame", true)
	elif t == "dark":
		m.set_shader_parameter("dark", true)
	else:
		m.set_shader_parameter("wind", WIND.get(t, 0.0))
		m.set_shader_parameter("emit", EMIT.get(t, 0.0))
		m.set_shader_parameter("scroll", 0.75 if t == "fall" else 0.0)
		m.set_shader_parameter("two", t in LEAFY)
	if not baked and not vbaked:      # 花草樹木的貼圖只有明暗，顏色由著色器決定
		m.set_shader_parameter("plant", {"tuft": 1, "tuft2": 1, "fern": 1, "bush": 1, "tree": 2, "fartree": 3, "ivy": 4, "vine": 4, "hangvine": 4, "cloth": 5, "maple": 6, "bamboo": 7}.get(t, 0))
		m.set_shader_parameter("noise_l", tex("noise"))
	m.set_shader_parameter("baked", baked)
	m.set_shader_parameter("vbaked", vbaked)
	m.set_shader_parameter("lod", lod)
	m.set_shader_parameter("shrink", shrink)
	_env[k] = m
	return m

## 跟著畫風換的部分：著色器與貼圖
static func _dress(m: ShaderMaterial, t: String, fade: bool) -> void:
	m.shader = SceneLook.shader(ENV[(1 if fade else 0) + (2 if t in CUT else 0)])
	if t == "rockmoss":
		m.set_shader_parameter("tex", tex("rock"))
		m.set_shader_parameter("grass_tex", tex("grass"))
	elif not t in ["glow", "flame", "dark"]:
		var x := tex("branch" if t in LEAFY else t)
		m.set_shader_parameter("tex", x)
		m.set_shader_parameter("tex_px", float(x.get_width()))
		if t in LEAFY:
			m.set_shader_parameter("tex2", tex("bark"))

## 換了畫風：做好的材質原地換掉，用著它們的東西不用重擺
static func restyle() -> void:
	_env.erase("straw|true|false|(0.0, 0.0)|0.0|false")
	for k: String in _env:
		var p := k.split("|")
		_dress(_env[k], p[0], p[1] == "true")
