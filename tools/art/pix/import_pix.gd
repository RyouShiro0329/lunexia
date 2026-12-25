extends "res://tools/art/import_art.gd"
# 像素寫實畫風的模型：把 chars_pix.json、beasts_pix.json、env_pix.json 轉成 Godot 資源。用法：godot --headless -s tools/art/pix/import_pix.gd
const DIR := "res://assets/pix/models/"
const SRC := "res://tools/art/pix/"
func _init() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SRC + "chars_pix.json"))
	var beasts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SRC + "beasts_pix.json"))      # 魔物的骨架和原本相同，只有網格不同
	d.parts.merge(beasts.parts)
	var bends: Dictionary = d.bend.merged(beasts.bend)
	var rig := {}
	for n in d.parts:
		var pre: String = n.left(2)
		if bends.has(n):
			var m := _char_mesh([d.parts[n]])
			m.custom_aabb = AABB(Vector3(-1, -1, -1) * bends[n] * 1.3, Vector3(2, 2, 2) * bends[n] * 1.3)
			ResourceSaver.save(m, DIR + n + ".res")
			continue
		if not rig.has(pre):
			rig[pre] = {"names": [], "hi": [], "lo": []}
		rig[pre].names.append(n)
		rig[pre].hi.append(d.parts[n])
		rig[pre].lo.append(d.parts[n].lo)
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/pivots.json"))
	for pre in rig:
		if rig[pre].names != old.rig[pre]:      # 零件順序和原本的不同，關節會接錯
			push_error("零件順序不同：%s\n%s\n%s" % [pre, rig[pre].names, old.rig[pre]])
		ResourceSaver.save(_char_mesh(rig[pre].hi), DIR + "rig_%s.res" % pre)
		ResourceSaver.save(_char_mesh(rig[pre].lo), DIR + "rig_%slo.res" % pre)
	var fp := FileAccess.open(DIR + "pivots.json", FileAccess.WRITE)
	fp.store_string(JSON.stringify({"piv": d.piv, "bend": d.bend, "k": d.k}))
	fp.close()
	if FileAccess.file_exists(SRC + "env_pix.json"):
		var e: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SRC + "env_pix.json"))
		for n in e:
			ResourceSaver.save(env_mesh(e[n]), DIR + "env_%s.res" % n)
		print("場景 ", e.size())
	print("角色 ", rig.keys())
	quit()
func env_mesh(e: Dictionary) -> ArrayMesh:
	var m := ArrayMesh.new()
	for tex in e:
		var p: Dictionary = e[tex]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _pv(p.v)
		arr[Mesh.ARRAY_NORMAL] = _pv(p.n)
		var cs := _pc(p.c)
		for i in cs.size():
			cs[i] = Color(cs[i].r * 0.5, cs[i].g * 0.5, cs[i].b * 0.5, cs[i].a)
		arr[Mesh.ARRAY_COLOR] = cs
		var uv := PackedVector2Array()
		for i in range(0, p.u.size(), 2):
			uv.append(Vector2(p.u[i], p.u[i + 1]))
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = _idx(p.i)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_name(m.get_surface_count() - 1, tex)
	return m
