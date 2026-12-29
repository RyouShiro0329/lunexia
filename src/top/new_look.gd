class_name NewLook
extends RefCounted
## 狼人、米諾陶斯的新造型：換掉身體的網格和貼圖，骨架、動作、武器都照舊，3D 和 2D 畫法都能用。
## 檔案和 2D 怪物一樣沒有放進倉庫，沒放就沒有這個選項。

const DIRS := ["res://assets/drawn/", "/drawn/"]      ## 後面那個是網頁版，由頁面先下載好放進去

static var on := false
static var _got := {}

static func find(id: String) -> String:
	for d in DIRS:
		if FileAccess.file_exists(d + id + "_live.bin"):
			return d + id + "_live"
	return ""

static func can(id: String) -> bool:
	return find(id) != ""

static func _load(id: String) -> Array:
	if not _got.has(id):
		var f := FileAccess.open(find(id) + ".bin", FileAccess.READ)
		var n := f.get_32()
		var t := f.get_32()
		var solid := f.get_32()      # 前面幾個三角形是身體和裝備，後面是毛束，毛束不描外框
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = Gear._v3(f, n)
		b[Mesh.ARRAY_NORMAL] = Gear._v3(f, n)
		b[Mesh.ARRAY_TEX_UV] = Gear._v2(f, n)
		var c := f.get_buffer(n * 4)
		var col := PackedColorArray()
		col.resize(n)
		for i in n:
			var k := c[i * 4] / 255.0
			col[i] = Color(k, k, k)
		b[Mesh.ARRAY_COLOR] = col
		b[Mesh.ARRAY_CUSTOM0] = f.get_buffer(n * 4)
		b[Mesh.ARRAY_CUSTOM1] = f.get_buffer(n * 16).to_float32_array()
		b[Mesh.ARRAY_INDEX] = f.get_buffer(t * 12).to_int32_array()
		var all := _mesh(b)
		b[Mesh.ARRAY_INDEX] = b[Mesh.ARRAY_INDEX].slice(0, solid * 3)
		var im := Image.new()
		im.load_webp_from_buffer(FileAccess.get_file_as_bytes(find(id) + ".webp"))
		im.generate_mipmaps()
		_got[id] = [all, _mesh(b), ImageTexture.create_from_image(im)]
	return _got[id]

static func _mesh(b: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	return m

## 每格呼叫。換了人、換了選項才真的動手
static func step(rig: RigMesh) -> void:
	var use := on and can(rig.pre)
	if rig.has_meta("new_look") == use:
		return
	if use:
		var l := _load(rig.pre)
		rig.set_meta("new_look", [rig.mesh, rig.line.mesh, rig.mat.get_shader_parameter("atlas")])
		_put(rig, l[0], l[1], l[2], false)
	else:
		var l: Array = rig.get_meta("new_look")
		rig.remove_meta("new_look")
		_put(rig, l[0], l[1], l[2], true)

static func _put(rig: RigMesh, m: Mesh, edge: Mesh, tex: Texture2D, lash: bool) -> void:
	rig.mesh = m
	rig.line.mesh = edge
	for q in [rig.mat, rig.line_mat]:
		q.set_shader_parameter("atlas", tex)
	for c in rig.get_children():      # 原本的睫毛和毛尖是另外一層，對不上新的臉
		if c is MeshInstance3D and c.material_override == rig.top_mat:
			c.visible = lash
