extends SceneTree
# 把 tools/art 產生的貼圖與模型轉成 Godot 資源。用法：godot --headless -s tools/art/import_art.gd
# 只匯入月霞的（isle.py 的輸出）：後面加 -- isle
# 只多做一把武器時不用全部重來：先跑 weapons.py，再在後面加上模型名稱，例如 -- hammer
func _pv(a: Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	for i in range(0, a.size(), 3):
		o.append(Vector3(a[i], a[i + 1], a[i + 2]))
	return o
func _pc(a: Array) -> PackedColorArray:
	var o := PackedColorArray()
	for i in range(0, a.size(), 4):
		o.append(Color(a[i], a[i + 1], a[i + 2], a[i + 3]))
	return o
func _idx(a: Array) -> PackedInt32Array:      # Godot 正面是順時針
	var o := PackedInt32Array()
	for i in range(0, a.size(), 3):
		o.append_array([int(a[i]), int(a[i + 2]), int(a[i + 1])])
	return o
## 把幾個零件合成一個網格。CUSTOM0：y、z 是外框方向，x 的整數部分是零件編號、小數部分藏著方向的 x。
## 一定要用浮點格式：Godot 4.4 的相容模式把 RGBA8 誤當成只有一個分量
func _char_mesh(parts: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var cc := PackedColorArray()
	var ix := PackedInt32Array()
	var cu := PackedFloat32Array()
	for k in parts.size():
		var p: Dictionary = parts[k]
		var base := v.size()
		v.append_array(_pv(p.v))
		nn.append_array(_pv(p.n))
		cc.append_array(_pc(p.c))
		for i in _idx(p.i):
			ix.append(base + i)
		for i in range(0, p.s.size(), 3):
			cu.append(k + 0.5 + clampf(p.s[i], -1.0, 1.0) * 0.45)
			cu.append(p.s[i + 1])
			cu.append(p.s[i + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_COLOR] = cc
	arr[Mesh.ARRAY_INDEX] = ix
	arr[Mesh.ARRAY_CUSTOM0] = cu
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m
func _textures(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".png"):
			continue
		var im := Image.load_from_file(dir + f)
		im.generate_mipmaps()
		ResourceSaver.save(ImageTexture.create_from_image(im), "res://assets/tex/%s.res" % f.get_basename())
## 場景模型：每個貼圖一個面
func _env(path: String, dir: String = "models") -> void:
	var e: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for n in e:
		var m := ArrayMesh.new()
		for tex in e[n]:
			var p: Dictionary = e[n][tex]
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = _pv(p.v)
			arr[Mesh.ARRAY_NORMAL] = _pv(p.n)
			var cs := _pc(p.c)
			for i in cs.size():
				cs[i] = Color(cs[i].r * 0.5, cs[i].g * 0.5, cs[i].b * 0.5, cs[i].a)      # 頂點色只能存到 1，先減半
			arr[Mesh.ARRAY_COLOR] = cs
			var uv := PackedVector2Array()
			for i in range(0, p.u.size(), 2):
				uv.append(Vector2(p.u[i], p.u[i + 1]))
			arr[Mesh.ARRAY_TEX_UV] = uv
			arr[Mesh.ARRAY_INDEX] = _idx(p.i)
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			m.surface_set_name(m.get_surface_count() - 1, tex)
		ResourceSaver.save(m, "res://assets/%s/env_%s.res" % [dir, n])
## 人物、魔物、武器。from 是要匯入哪幾個 json；其他的關節資料留著不動
func _chars(from: Array) -> int:
	var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/pivots.json"))
	var piv: Dictionary = was.piv
	var bend: Dictionary = was.bend
	var count := 0
	var rig := {}
	for src in from:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/%s.json" % src))
		piv.merge(d.piv, true)
		bend.merge(d.bend, true)
		for n in d.parts:
			var pre: String = n.left(2)
			var solo: bool = src == "weapons" or bend.has(n) or n == "h_saya"
			if not solo:      # 硬零件併成一整隻，用 CUSTOM0.w 記零件編號
				if not rig.has(pre):
					rig[pre] = {"names": [], "hi": [], "lo": []}
				rig[pre].names.append(n)
				rig[pre].hi.append(d.parts[n])
				rig[pre].lo.append(d.parts[n].lo)
				continue
			var m := _char_mesh([d.parts[n]])
			if bend.has(n):      # 會彎曲，包圍盒放大避免被提早裁掉
				m.custom_aabb = AABB(Vector3(-1, -1, -1) * bend[n] * 1.3, Vector3(2, 2, 2) * bend[n] * 1.3)
			ResourceSaver.save(m, "res://assets/models/%s.res" % n)
			count += 1
	var names: Dictionary = was.rig
	for pre in rig:
		names[pre] = rig[pre].names
		ResourceSaver.save(_char_mesh(rig[pre].hi), "res://assets/models/rig_%s.res" % pre)
		ResourceSaver.save(_char_mesh(rig[pre].lo), "res://assets/models/rig_%slo.res" % pre)
		count += 2
	var fp := FileAccess.open("res://assets/models/pivots.json", FileAccess.WRITE)
	fp.store_string(JSON.stringify({"piv": piv, "bend": bend, "rig": names}))
	fp.close()
	return count

func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/models")
	DirAccess.make_dir_recursive_absolute("res://assets/tex")
	if "folk" in OS.get_cmdline_user_args():
		_chars(["folk"])
		quit()
		return
	if "isle" in OS.get_cmdline_user_args():
		_textures("res://tools/art/tex_isle/")
		_env("res://tools/art/env_isle.json")
		quit()
		return
	if not OS.get_cmdline_user_args().is_empty():
		var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/weapons.json"))
		for n in OS.get_cmdline_user_args():
			print(n, " 存檔：", error_string(ResourceSaver.save(_char_mesh([w.parts[n]]), "res://assets/models/%s.res" % n)))
		quit()
		return
	_textures("res://tools/art/tex/")
	var count := _chars(["chars", "beasts", "weapons", "folk"])
	_env("res://tools/art/env.json")
	var b := FileAccess.open("res://tools/art/cave_mesh.bin", FileAccess.READ)
	var chunks := b.get_32()
	for c in chunks:
		var nv := b.get_32()
		var ni := b.get_32()
		var vf := b.get_buffer(nv * 12).to_float32_array()
		var nf := b.get_buffer(nv * 12).to_float32_array()
		var cf := b.get_buffer(nv * 16).to_float32_array()
		var ix := b.get_buffer(ni * 4).to_int32_array()
		var pv := PackedVector3Array()
		var pn := PackedVector3Array()
		var pc := PackedColorArray()
		for i in nv:
			pv.append(Vector3(vf[i * 3], vf[i * 3 + 1], vf[i * 3 + 2]))
			pn.append(Vector3(nf[i * 3], nf[i * 3 + 1], nf[i * 3 + 2]))
			pc.append(Color(cf[i * 4], cf[i * 4 + 1], cf[i * 4 + 2], cf[i * 4 + 3]))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pv
		arr[Mesh.ARRAY_NORMAL] = pn
		arr[Mesh.ARRAY_COLOR] = pc
		arr[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		ResourceSaver.save(m, "res://assets/models/cave_%d.res" % c)
	b = FileAccess.open("res://tools/art/cave_props.bin", FileAccess.READ)
	var pcs := b.get_32()
	for c in pcs:
		var ln := b.get_32()
		var fd := b.get_32()
		var tn := b.get_buffer(ln).get_string_from_ascii()
		var nv := b.get_32()
		var ni := b.get_32()
		var vf := b.get_buffer(nv * 12).to_float32_array()
		var nf := b.get_buffer(nv * 12).to_float32_array()
		var uf := b.get_buffer(nv * 8).to_float32_array()
		var cf := b.get_buffer(nv * 16).to_float32_array()
		var lf := b.get_buffer(nv * 16).to_float32_array()
		var ix := b.get_buffer(ni * 4).to_int32_array()
		var pv := PackedVector3Array()
		var pn := PackedVector3Array()
		var pu := PackedVector2Array()
		var pc := PackedColorArray()
		var pl := PackedFloat32Array()
		for i in nv:
			pv.append(Vector3(vf[i * 3], vf[i * 3 + 1], vf[i * 3 + 2]))
			pn.append(Vector3(nf[i * 3], nf[i * 3 + 1], nf[i * 3 + 2]))
			pu.append(Vector2(uf[i * 2], uf[i * 2 + 1]))
			pc.append(Color(cf[i * 4] * 0.5, cf[i * 4 + 1] * 0.5, cf[i * 4 + 2] * 0.5, cf[i * 4 + 3]))
			for j in 4:
				pl.append(lf[i * 4 + j])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pv
		arr[Mesh.ARRAY_NORMAL] = pn
		arr[Mesh.ARRAY_TEX_UV] = pu
		arr[Mesh.ARRAY_COLOR] = pc
		arr[Mesh.ARRAY_CUSTOM0] = pl
		for i in range(0, ix.size(), 3):
			var s := ix[i + 1]
			ix[i + 1] = ix[i + 2]
			ix[i + 2] = s
		arr[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.surface_set_name(0, "%s|%d" % [tn, fd])
		ResourceSaver.save(m, "res://assets/models/caveprop_%d.res" % c)
	print("cave chunks ", chunks, " props ", pcs)
	print("ok ", count)
	quit()
