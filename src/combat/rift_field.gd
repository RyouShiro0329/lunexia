class_name RiftField
extends MeshInstance3D
## 次元斬蓄力時的地面範圍：貼著地形的圓盤，蓄力時從腳下往外變暗，放開就淡掉

var mat := ShaderMaterial.new()
var r := 15.0
var _o := Vector3.ZERO
var _v := PackedVector3Array()
var _uv := PackedVector2Array()
var edge := PackedFloat32Array()      ## 每個方向最遠鋪到幾公尺
var _mode := 0                   ## 0 蓄力、1 淡出
var _t := 0.0
var _lit := 0.0
var _full := false

func _init() -> void:
	mat.shader = preload("res://shaders/rift_field.gdshader")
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
	visible = true
	mat.set_shader_parameter("reach", r)
	mat.set_shader_parameter("u", 0.0)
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

func step(dt: float) -> void:
	if not visible:
		return
	_t += dt
	_lit = maxf(0.0, _lit - dt * 2.6)
	if _mode == 1:
		mat.set_shader_parameter("fade", maxf(0.0, 1.0 - _t / 0.25))
		visible = _t < 0.25
	mat.set_shader_parameter("lit", _lit)

## 地面上的一點（相對於中心）
func _at(q: Vector2, up: float) -> Vector3:
	return Vector3(q.x, clampf(Forest.height(_o.x + q.x, _o.z + q.y) - _o.y, -3.0, 3.0) + up, q.y)

## 地形本身的高度（不算木橋，橋邊的落差不是牆）
func _soil(q: Vector2) -> float:
	return Forest.height(_o.x + q.x, _o.z + q.y) if _o.x > Cave.X0 else Forest.terrain(_o.x + q.x, _o.z + q.y)

## 往 way 這個方向最遠能鋪到幾公尺：碰到岩壁或懸崖就停在牆腳，不爬上去也不垂下去
func _foot(way: Vector2) -> float:
	var h := _soil(Vector2.ZERO)
	for i in range(1, 16):
		var d := r * i / 15.0
		var n := _soil(way * d)
		var tall := absf(n - h) > r / 15.0 * 1.5 or (n - h > r / 15.0 * 0.6 and _soil(way * (d + 1.5)) - h > 2.0)      # 河岸只有一公尺多，不算牆
		if tall or (_o.x > Cave.X0 and Cave.wall(_o.x + way.x * d, _o.z + way.y * d) <= 0.0):
			var a := maxf(0.0, d - r / 7.5)      # 從前一段開始細找牆腳
			var g := _soil(way * a)
			while a < d:
				var m := _soil(way * (a + 0.12))
				if absf(m - g) > 0.09 or (_o.x > Cave.X0 and Cave.wall(_o.x + way.x * a, _o.z + way.y * a) <= 0.1):
					break
				a += 0.12
				g = m
			return maxf(0.3, a - 0.1)
		h = n
	return r

func _build() -> void:
	_v.clear()
	_uv.clear()
	var ix := PackedInt32Array()
	edge.clear()
	for i in 56:
		edge.append(_foot(Vector2.from_angle(TAU * i / 56.0)))
	for j in 15:
		var k := pow(j / 14.0, 1.3)
		for i in 57:
			var d := minf(r * k, edge[i % 56])
			_v.append(_at(Vector2.from_angle(TAU * i / 56.0) * d, 0.06))
			_uv.append(Vector2(i / 56.0, d / r))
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
