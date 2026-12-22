class_name ModelLib
## 模型與材質的統一入口。模型由 tools/import_models.gd 從 Blender 腳本的輸出轉成。

const TOON := preload("res://shaders/toon.gdshader")
const TOON_ID := preload("res://shaders/toon_id.gdshader")
static var _piv: Dictionary = {}
static var _obj := 0

static func mesh(name: String) -> Mesh:
	return load("res://assets/models/%s.res" % name)

static func pivot(name: String) -> Vector3:
	if _piv.is_empty():
		_piv = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/pivots.json"))
	var p: Array = _piv.get(name, [0, 0, 0])
	return Vector3(p[0], p[1], p[2])

## 每個要有獨立外輪廓的物件拿一個編號（1 到 250 循環）
static func next_obj() -> int:
	_obj = _obj % 250 + 1
	return _obj

## 回傳 [顏色材質, 編號材質]。flag=1 會畫敵人紅框
static func make_mats(obj: int = -1, flag: float = 0.0, fade: bool = false, per_instance: bool = false) -> Array:
	var a := ShaderMaterial.new()
	a.shader = TOON
	a.set_shader_parameter("fade", fade)
	var b := ShaderMaterial.new()
	b.shader = TOON_ID
	b.set_shader_parameter("obj", float(next_obj() if obj < 0 else obj))
	b.set_shader_parameter("flag", flag)
	b.set_shader_parameter("fade", fade)
	b.set_shader_parameter("per_instance", per_instance)
	return [a, b]

## 在 parent 底下放一個模型：顏色層一份、編號層一份
static func add_mesh(parent: Node3D, m: Mesh, mats: Array) -> MeshInstance3D:
	var c := MeshInstance3D.new()
	c.mesh = m
	c.material_override = mats[0]
	c.layers = PixelView.LAYER_COLOR
	parent.add_child(c)
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = mats[1]
	i.layers = PixelView.LAYER_ID
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(i)
	return c
