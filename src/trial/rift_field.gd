class_name RiftField
extends MeshInstance3D
## 新版次元斬蓄力時的地面範圍：貼著地形的圓盤，加上從腳下往外裂開的空間裂痕。每次裂的樣子都不一樣

const SPOKES := 11
var mat := ShaderMaterial.new()
var r := 15.0
var _o := Vector3.ZERO
var _v := PackedVector3Array()
var _uv := PackedVector2Array()
var _c := PackedColorArray()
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
	mat.set_shader_parameter("cracks", true)
	mat.set_shader_parameter("full", 0.0)
	mat.set_shader_parameter("fade", 1.0)

## 蓄力程度 0～1，到 1 就是掃到最外圈
func charge(k: float) -> void:
	mat.set_shader_parameter("u", k)
	if k >= 1.0 and not _full:
		_full = true
		_lit = 1.0
		mat.set_shader_parameter("full", 1.0)

func close() -> void:
	if visible and _mode == 0:
		_mode = 1
		_t = 0.0

func burst() -> void:
	mat.set_shader_parameter("cracks", false)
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
	_c.clear()
	var ix := PackedInt32Array()
	for j in 15:
		var k := pow(j / 14.0, 1.3)
		for i in 57:
			_v.append(_at(Vector2.from_angle(TAU * i / 56.0) * r * k, 0.06))
			_uv.append(Vector2(i / 56.0, k))
			_c.append(Color(0, 0, 0))
			if j < 14 and i < 56:
				var n := j * 57 + i
				ix.append_array([n, n + 57, n + 58, n, n + 58, n + 1])
	var arms: Array = []      # 主裂痕：從腳下往外，一節一節折
	for n in SPOKES:
		var a := TAU * (n + randf_range(-0.28, 0.28)) / SPOKES
		var far := r * randf_range(0.72, 1.0)
		var at := r * 0.05
		var pts: Array = [Vector2.from_angle(a) * at]
		while at < far:
			at = minf(far, at + randf_range(0.5, 1.5))
			a += randf_range(-0.5, 0.5) / maxf(1.6, at * 0.62)
			pts.append(Vector2.from_angle(a) * at)
		_crack(pts, randf_range(0.24, 0.36))
		arms.append(pts)
	for n in SPOKES:      # 相鄰兩道之間接起來，像玻璃裂開的樣子
		var p: Array = arms[n]
		var q: Array = arms[(n + 1) % SPOKES]
		var i := randi_range(1, 2)
		while i < mini(p.size(), q.size()) - 1:
			var b: Vector2 = q[clampi(i + randi_range(-1, 1), 1, q.size() - 1)]
			if randf() < 0.7:
				var line: Array = [p[i]]
				for k in 3:
					line.append(p[i].lerp(b, 0.25 * (k + 1)) * randf_range(0.93, 1.06))
				line.append(b)
				if randf() < 0.45:      # 有的只裂到一半
					line.resize(3)
				_crack(line, 0.15)
			i += randi_range(2, 3)
	for i in range(15 * 57, _v.size()):
		ix.append(i)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_COLOR] = _c
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh = m

## 一整道裂痕：越往外越細，轉折的地方接得起來
func _crack(pts: Array, w: float) -> void:
	var rnd := randf()
	var n := pts.size() - 1
	var side: Array = []
	for i in n + 1:
		side.append((pts[mini(n, i + 1)] - pts[maxi(0, i - 1)]).normalized().orthogonal() * w * lerpf(1.0, 0.12, pow(float(i) / n, 1.3)) * randf_range(0.75, 1.25))
	for i in n:
		for q in [[i, -1], [i + 1, -1], [i + 1, 1], [i, -1], [i + 1, 1], [i, 1]]:
			_v.append(_at(pts[q[0]] + side[q[0]] * q[1], 0.09))
			_uv.append(Vector2(q[1], pts[q[0]].length() / r))
			_c.append(Color(1, rnd, 0))
