extends Node3D
## 把 pics_spec.json 裡的模型一個一個打光拍成透明底的圖，放到 tools/art/pics/。由 tools/art/pics.sh 執行

const DIR := "res://tools/art/"
const PX := 1024
const SUN := [Vector3(-0.85, -0.75, 0), Color(1.0, 0.90, 0.74), 1.05]      ## 左上的暖光：方向、顏色、強度
const RIM := [Vector3(0.35, 2.4, 0), Color(0.45, 0.65, 1.0), 0.8]          ## 右後方的冷光

var _vp := SubViewport.new()

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR + "pics"))
	RenderingServer.global_shader_parameter_set("player_pos", Vector3(0, -99, 0))
	_vp.size = Vector2i(PX, PX)
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.40, 0.42, 0.56)
	_vp.add_child(we)
	_light(SUN)
	var rim := _light(RIM)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0, 0, 20)
	cam.far = 60.0
	_vp.add_child(cam)
	cam.make_current()
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "pics_spec.json"))
	for id in spec:
		var e: Dictionary = spec[id]
		rim.light_energy = 0.14 if e.has("vox") else float(RIM[2])
		var pivot := Node3D.new()
		var hold := Node3D.new()
		pivot.add_child(hold)
		_vp.add_child(pivot)
		var box := _voxels(hold, e.vox) if e.has("vox") else _parts(hold, e)
		pivot.basis = _turn(e)
		hold.position = -box.get_center()
		var lo := Vector2.INF      # 轉好之後在畫面上佔多大，鏡頭剛好裝得下
		var hi := -Vector2.INF
		for i in 8:
			var p: Vector3 = pivot.basis * (box.get_endpoint(i) - box.get_center())
			lo = lo.min(Vector2(p.x, p.y))
			hi = hi.max(Vector2(p.x, p.y))
		cam.size = maxf(hi.x - lo.x, hi.y - lo.y) * 1.02
		pivot.position = Vector3(-(lo.x + hi.x) / 2.0, -(lo.y + hi.y) / 2.0, 0)
		for i in 2:
			await RenderingServer.frame_post_draw
		_vp.get_texture().get_image().save_png(DIR + "pics/%s.png" % id)
		pivot.free()
	print(spec.size(), " 張照片")
	get_tree().quit()

func _light(l: Array) -> DirectionalLight3D:
	var s := DirectionalLight3D.new()
	s.rotation = l[0]
	s.light_color = l[1]
	s.light_energy = l[2]
	_vp.add_child(s)
	return s

func _r(axis: Vector3, deg: float) -> Basis:
	return Basis(axis, deg_to_rad(deg))

func _turn(e: Dictionary) -> Basis:
	if e.has("long"):      # [畫面上的角度, 刀尖朝鏡頭多少, 繞長軸轉多少, 加粗, 加長]。武器的長軸是 z
		var a: Array = e.long
		return _r(Vector3.BACK, a[0]) * _r(Vector3.UP, 90.0 - a[1]) * _r(Vector3.BACK, a[2]) * Basis.from_scale(Vector3(a[3], a[3], a[4]))
	return _r(Vector3.BACK, e.rot[2]) * _r(Vector3.RIGHT, e.rot[0]) * _r(Vector3.UP, e.rot[1])

func _parts(to: Node3D, e: Dictionary) -> AABB:
	var box := AABB()
	for part: String in e.parts:
		var m: Mesh
		if part.begins_with("env_"):
			m = ModelLib.env(part.trim_prefix("env_"))
			var c := MeshInstance3D.new()
			c.mesh = m
			to.add_child(c)
		else:
			m = ModelLib.mesh(part)
			ModelLib.add_part(to, part, ModelLib.make_mats(), false)
		box = m.get_aabb() if box.size == Vector3.ZERO else box.merge(m.get_aabb())
	if e.has("cord"):      # 弓弦：[離弓身多遠, 半長]
		var b := BoxMesh.new()
		b.size = Vector3(0.016, 0.016, e.cord[1] * 2.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.95, 0.90, 0.78)
		var c := MeshInstance3D.new()
		c.mesh = b
		c.material_override = mat
		c.position = Vector3(-0.018, e.cord[0], 0)
		to.add_child(c)
	return box

func _voxels(to: Node3D, l: Array) -> AABB:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.75
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(l[i][0], l[i][1], l[i][2])))
		mm.set_instance_color(i, Color(l[i][3] as String))
	var c := MultiMeshInstance3D.new()
	c.multimesh = mm
	c.material_override = mat
	to.add_child(c)
	return mm.get_aabb()
