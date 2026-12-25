class_name RiftField
extends MeshInstance3D
## 新版次元斬蓄力時的地面範圍：貼著地形的圓盤，蓄力時從腳下往外變暗，收尾時刀弧往外衝

var mat := ShaderMaterial.new()
var r := 15.0
var _o := Vector3.ZERO
var _v := PackedVector3Array()
var _uv := PackedVector2Array()
var _age := 0.0
var _mode := 0                   ## 0 蓄力、1 淡出、2 碎開時往外衝
var _t := 0.0
var _lit := 0.0
var _full := false

func _init() -> void:
	mat.shader = preload("res://src/trial/field.gdshader")
	mat.set_shader_parameter("grain", BrushMesh.grain())
	mat.render_priority = 1
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false

func open(o: Vector3, reach: float) -> void:
	_o = o
	r = reach
	_build()
	position = o
	_mode = 0
	_lit = 0.0
	_full = false
	_age = 0.0
	visible = true
	mat.set_shader_parameter("reach", r)
	mat.set_shader_parameter("u", 0.0)
	mat.set_shader_parameter("arcs", false)
	mat.set_shader_parameter("full", 0.0)
	mat.set_shader_parameter("fade", 1.0)

## 蓄力程度 0～1，到 1 就是掃到最外圈
func charge(k: float) -> void:
	mat.set_shader_parameter("u", k)
	if k >= 1.0 and not _full:
		_full = true
		mat.set_shader_parameter("full", 1.0)
		_lit = 1.0

func close() -> void:
	if visible and _mode == 0:
		_mode = 1
		_t = 0.0

func burst() -> void:
	mat.set_shader_parameter("arcs", true)
	_mode = 2
	_t = 0.0
	visible = true
	mat.set_shader_parameter("full", 0.0)

func step(dt: float) -> void:
	if not visible:
		return
	_age += dt
	_t += dt
	_lit = maxf(0.0, _lit - dt * 2.6)
	match _mode:
		1:
			mat.set_shader_parameter("fade", maxf(0.0, 1.0 - _t / 0.25))
			visible = _t < 0.25
		2:
			_lit = 1.0 - smoothstep(0.1, 0.5, _t)
			mat.set_shader_parameter("u", 1.0 - pow(1.0 - minf(1.0, _t / 0.45), 3.0))
			mat.set_shader_parameter("fade", 1.0 - smoothstep(0.25, 0.7, _t))
			visible = _t < 0.7
	mat.set_shader_parameter("now", _age)
	mat.set_shader_parameter("lit", _lit)

## 地面上的一點（相對於中心）
func _at(q: Vector2, up: float) -> Vector3:
	return Vector3(q.x, clampf(Forest.height(_o.x + q.x, _o.z + q.y) - _o.y, -3.0, 3.0) + up, q.y)

func _build() -> void:
	_v.clear()
	_uv.clear()
	var ix := PackedInt32Array()
	for j in 15:
		var k := pow(j / 14.0, 1.3)
		for i in 57:
			_v.append(_at(Vector2.from_angle(TAU * i / 56.0) * r * k, 0.06))
			_uv.append(Vector2(i / 56.0, k))
			if j < 14 and i < 56:
				var n := j * 57 + i
				ix.append_array([n, n + 57, n + 58, n, n + 58, n + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh = m
