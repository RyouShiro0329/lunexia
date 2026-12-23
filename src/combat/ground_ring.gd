class_name GroundRing
extends MeshInstance3D
## 貼著地形起伏的圓形圖樣（預警圈、震波）。先建好網格，之後只改高度與進度。

const N := 12
var mat := ShaderMaterial.new()
var busy := false

func _init() -> void:
	mat.shader = preload("res://shaders/ring.gdshader")
	mat.render_priority = 1
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = ArrayMesh.new()
	visible = false

func show_at(p: Vector3, r: float, mode: int, col: Vector3) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var n := 30 if r > 8.0 else (N if r > 2.0 else 5)
	for j in n + 1:
		for i in n + 1:
			var x := (float(i) / n * 2.0 - 1.0) * r
			var z := (float(j) / n * 2.0 - 1.0) * r
			var h := Forest.height(p.x + x, p.z + z) - p.y
			v.append(Vector3(x, clampf(h, -0.8, 0.8) + 0.06, z))
			uv.append(Vector2(float(i) / n, float(j) / n))
			if i < n and j < n:
				var a := j * (n + 1) + i
				ix.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var m: ArrayMesh = mesh
	m.clear_surfaces()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	position = p
	mat.set_shader_parameter("mode", mode)
	mat.set_shader_parameter("col", col)
	mat.set_shader_parameter("u", 0.0)
	busy = true
	visible = true

func progress(u: float) -> void:
	mat.set_shader_parameter("u", u)

func done() -> void:
	busy = false
	visible = false
