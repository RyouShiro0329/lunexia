class_name Gear
extends RefCounted
## 換裝示範：畫在身上的圖層疊進人物的貼圖，立體零件併進人物的模型。穿脫時算一次，畫面上仍然只有一個人物。
## 一件裝備可以有：paint 畫在身上的圖層、mesh 立體零件、hide 套上之後要藏起來的身體

const DIR := "res://assets/gear/"
const ITEMS := {
	"wraps": {"slot": "鞋", "paint": true},
	"bottom": {"slot": "下身", "paint": true, "mesh": true},
	"top": {"slot": "上身", "paint": true, "mesh": true, "hide": true},
	"hands": {"slot": "手", "paint": true},
	"boots": {"slot": "鞋", "mesh": true, "hide": true},
	"cape": {"slot": "披風", "mesh": true},
	"head": {"slot": "頭", "mesh": true},
}
const FULL := {"頭": "head", "上身": "top", "手": "hands", "下身": "bottom", "鞋": "wraps", "披風": "cape"}
static var worn := {}          ## 六格各穿什麼：格子 -> ITEMS 的名字，沒有就是空著
static var cloak := false      ## 有沒有披斗篷（背在背上的武器要讓開）
static var bare := false       ## 模型工作台用：負責算動作的那一隻不用真的穿上
static var zones: Texture2D    ## 模型工作台用：貼圖每一格屬於哪一件（ITEMS 的第幾個，從 1 開始；0 是身體）
static var want_zones := false
static var _im := {}
static var _geo := {}

static func _img(n: String) -> Image:
	if not _im.has(n):
		var i := Image.new()
		i.load_png_from_buffer(FileAccess.get_file_as_bytes(DIR + n + ".png.bin"))      # 存成 .bin 才會原封不動打包進匯出版
		i.convert(Image.FORMAT_RGBA8)
		_im[n] = i
	return _im[n]

static func _v3(f: FileAccess, n: int) -> PackedVector3Array:
	var a := f.get_buffer(n * 12).to_float32_array()
	var o := PackedVector3Array()
	o.resize(n)
	for i in n:
		o[i] = Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2])
	return o

static func _v2(f: FileAccess, n: int) -> PackedVector2Array:
	var a := f.get_buffer(n * 8).to_float32_array()
	var o := PackedVector2Array()
	o.resize(n)
	for i in n:
		o[i] = Vector2(a[i * 2], a[i * 2 + 1])
	return o

static func _mesh(n: String) -> Dictionary:
	if not _geo.has(n):
		var f := FileAccess.open(DIR + n + ".bin", FileAccess.READ)
		var v := f.get_32()
		var t := f.get_32()
		_geo[n] = {"p": _v3(f, v), "n": _v3(f, v), "uv": _v2(f, v), "c0": f.get_buffer(v * 4), "c1": f.get_buffer(v * 16).to_float32_array(), "i": f.get_buffer(t * 4).to_int32_array()}
	return _geo[n]

## 現在該穿的。雲端拍照用環境變數 WEAR 指定
static func list() -> Array:
	if OS.has_environment("WEAR"):
		return Array(OS.get_environment("WEAR").split(",", false))
	return worn.values()

## 給人物穿上 list 裡的裝備（ITEMS 的名字）。空的清單就是全脫掉
static func dress(rig: RigMesh, list: Array) -> void:
	var t0 := Time.get_ticks_usec()
	cloak = "cape" in list
	var pre := rig.pre
	var base: Image = (load("res://assets/tex/atlas_%s.res" % pre) as Texture2D).get_image()
	if base.is_compressed():
		base.decompress()
	base.clear_mipmaps()
	base.convert(Image.FORMAT_RGBA8)
	var w := base.get_width()
	var all := Rect2i(0, 0, w, w)
	var solid: Array = []
	for k in ITEMS:
		if not k in list:
			continue
		if ITEMS[k].get("paint", false):
			base.blend_rect(_img("%s_paint_%s" % [pre, k]), all, Vector2i.ZERO)
		if ITEMS[k].get("mesh", false):
			solid.append(k)
	var clear := Image.create_empty(w, w, false, Image.FORMAT_RGBA8)
	for k in list:
		if ITEMS[k].get("hide", false) and OS.get_environment("GEAR_VIEW") != "paint":
			base.blit_rect_mask(clear, _img("%s_hide_%s" % [pre, k]), all, Vector2i.ZERO)
	var gv := OS.get_environment("GEAR_VIEW")      # 拍解說圖用：solid 只看立體零件、hidden 只看藏起來的地方、paint 只看畫的
	if gv == "solid":
		base.fill(Color(0, 0, 0, 0))
		for c in rig.get_children():
			if c is MeshInstance3D and c.material_override == rig.top_mat:
				c.visible = false
	elif gv in ["hidden", "paint"]:
		solid.clear()
	var h := w
	var at := {}
	for k in solid:
		at[k] = h
		h += _img("%s_%s" % [pre, k]).get_height() + 4
	h = w if solid.is_empty() else ceili(h / 256.0) * 256
	var im := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	im.blit_rect(base, all, Vector2i.ZERO)
	for k in solid:
		var g := _img("%s_%s" % [pre, k])
		im.blit_rect(g, Rect2i(Vector2i.ZERO, g.get_size()), Vector2i(0, at[k]))
	if want_zones:
		zones = _zones(pre, list, solid, at, w, h)
	im.generate_mipmaps()
	var tex := ImageTexture.create_from_image(im)
	var t1 := Time.get_ticks_usec()
	var gone := {}      # 完全藏在裝備裡的三角形，不用畫
	for k in list:
		if ITEMS[k].get("hide", false) and gv != "paint":
			for j in FileAccess.get_file_as_bytes("%s%s_hide_%s.bin" % [DIR, pre, k]).to_int32_array():
				gone[j] = true
	var body := _join(ModelLib.mesh("rig_" + pre), pre, solid, at, w, h, gone)
	rig.mesh = body
	rig.line.mesh = body
	rig.shade.mesh = _join(ModelLib.mesh("rig_%ssh" % pre), pre, solid, at, w, h)
	for m in [rig.mat, rig.line_mat]:
		m.set_shader_parameter("atlas", tex)
	if OS.has_environment("WEAR_LOG") or OS.has_feature("trial"):
		print("GEAR %s 貼圖 %d×%d %.1f 毫秒、模型 %.1f 毫秒、三角形 %d" % [",".join(list), w, h, (t1 - t0) / 1000.0, (Time.get_ticks_usec() - t1) / 1000.0, body.surface_get_array_index_len(0) / 3])

static func _zones(pre: String, list: Array, solid: Array, at: Dictionary, w: int, h: int) -> Texture2D:
	var z := Image.create_empty(w, h, false, Image.FORMAT_L8)
	var all := Rect2i(0, 0, w, w)
	var ids := ITEMS.keys()
	for k in ids:
		if not k in list:
			continue
		var c := Color8(ids.find(k) + 1, 0, 0)
		c = Color(c.r, c.r, c.r)
		if ITEMS[k].get("paint", false):
			var full := Image.create_empty(w, w, false, Image.FORMAT_L8)
			full.fill(c)
			z.blit_rect_mask(full, _img("%s_paint_%s" % [pre, k]), all, Vector2i.ZERO)
		if k in solid:
			z.fill_rect(Rect2i(Vector2i(0, at[k]), _img("%s_%s" % [pre, k]).get_size()), c)
	return ImageTexture.create_from_image(z)

static func _join(src: Mesh, pre: String, solid: Array, at: Dictionary, w: int, h: int, gone := {}) -> ArrayMesh:
	var a := src.surface_get_arrays(0)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	if h != w:
		uv = Transform2D(Vector2(1, 0), Vector2(0, float(w) / h), Vector2.ZERO) * uv
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c0: PackedByteArray = a[Mesh.ARRAY_CUSTOM0]
	var c1: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if not gone.is_empty():
		var kept := PackedInt32Array()
		kept.resize(ix.size() - gone.size() * 3)
		var e := 0
		for t in ix.size() / 3:
			if not gone.has(t):
				kept[e] = ix[t * 3]
				kept[e + 1] = ix[t * 3 + 1]
				kept[e + 2] = ix[t * 3 + 2]
				e += 3
		ix = kept
	for k in solid:
		var g := _mesh("%s_%s" % [pre, k])
		var o := p.size()
		p.append_array(g.p)
		n.append_array(g.n)
		uv.append_array(Transform2D(Vector2(1.0 / w, 0), Vector2(0, 1.0 / h), Vector2(0, float(at[k]) / h)) * g.uv)
		c0.append_array(g.c0)
		var cw: PackedFloat32Array = g.c1
		if k == "cape":      # 著色器靠這個認出斗篷，讓布讓開武器
			cw = cw.duplicate()
			for j in range(3, cw.size(), 4):
				cw[j] += 200.0
		c1.append_array(cw)
		var gi: PackedInt32Array = g.i
		var e := ix.size()
		ix.resize(e + gi.size())
		for j in gi.size():
			ix[e + j] = gi[j] + o
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = p
	b[Mesh.ARRAY_NORMAL] = n
	b[Mesh.ARRAY_TEX_UV] = uv
	b[Mesh.ARRAY_CUSTOM0] = c0
	b[Mesh.ARRAY_CUSTOM1] = c1
	b[Mesh.ARRAY_INDEX] = ix
	if a[Mesh.ARRAY_COLOR] != null:
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var q := c.size()
		c.resize(p.size())
		for j in range(q, p.size()):
			c[j] = Color.WHITE
		b[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	return m
