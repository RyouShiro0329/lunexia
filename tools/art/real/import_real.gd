extends SceneTree
# 寫實示範用的角色網格：讀 JSON 轉成 Godot 資源。用法：godot --headless -s tools/art/real/import_real.gd -- <資料夾>
# 模型與貼圖的產生腳本（Blender 5.3 的 bpy）在專案資料夾 realism-demo/source/，定案後才會整理進 tools/art/
const OUT := "res://assets/real/models/"
func _mesh(d: Dictionary, s: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for i in range(0, d.v.size(), 3):
		v.append(Vector3(d.v[i], d.v[i + 1], d.v[i + 2]) / s)
		n.append(Vector3(d.n[i], d.n[i + 1], d.n[i + 2]))
	for i in range(0, d.u.size(), 2):
		u.append(Vector2(d.u[i], d.u[i + 1]))
	for i in v.size():
		c.append(Color(d.c[i * 4], d.c[i * 4 + 1], d.c[i * 4 + 2], d.c[i * 4 + 3]) if d.has("c") else Color.WHITE)
	for i in range(0, d.f.size(), 3):      # Godot 正面是順時針
		ix.append_array([int(d.f[i]), int(d.f[i + 2]), int(d.f[i + 1])])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = ix
	var fl := 0
	if d.has("b"):
		a[Mesh.ARRAY_CUSTOM0] = PackedFloat32Array(d.b)
		fl = Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fl)
	return m
func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	var rigs := {}
	for f in ["hero", "wolf"]:
		if not FileAccess.file_exists(dir.path_join(f + ".json")):
			continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(f + ".json")))
		var pre: String = {"hero": "h_", "wolf": "w_"}[f]
		for q in [["rig", "rig_" + pre], ["lo", "rig_" + pre + "lo"]]:
			if d.has(q[0]):
				var m := _mesh(d[q[0]], d.k)
				ResourceSaver.save(m, OUT + q[1] + ".res", ResourceSaver.FLAG_COMPRESS)
				print(q[1], " 三角面 ", d[q[0]].f.size() / 3, " ", m.get_aabb())
		for n in d.get("parts", {}):
			var m := _mesh(d.parts[n], 1.0)
			if n != "saya" and n != "dao":
				m.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
			ResourceSaver.save(m, OUT + ("dao" if n == "dao" else pre + n) + ".res", ResourceSaver.FLAG_COMPRESS)
		rigs[pre] = {"k": d.k, "piv": d.piv, "names": d.names}
	var o := FileAccess.open(OUT + "rigs.json", FileAccess.WRITE)
	o.store_string(JSON.stringify(rigs))
	quit()
