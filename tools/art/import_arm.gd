extends SceneTree
# 圖轉立體的武器：讀 名稱.json 和 arm_名稱.png，存成遊戲用的模型與貼圖。用法：godot --headless -s tools/art/import_arm.gd -- 資料夾 名稱
func _v3(a: Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	for i in range(0, a.size(), 3):
		o.append(Vector3(a[i], a[i + 1], a[i + 2]))
	return o
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/%s.json" % [a[0], a[1]]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v3(d.v)
	arr[Mesh.ARRAY_NORMAL] = _v3(d.n)
	var uv := PackedVector2Array()
	for i in range(0, d.uv.size(), 2):
		uv.append(Vector2(d.uv[i], d.uv[i + 1]))
	arr[Mesh.ARRAY_TEX_UV] = uv
	var c := PackedColorArray()
	for m in d.metal:
		c.append(Color(m, 1, 1, 1))
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_CUSTOM0] = PackedFloat32Array(d.o)
	var ix := PackedInt32Array()
	for i in range(0, d.i.size(), 3):      # Godot 正面是順時針
		ix.append_array([int(d.i[i]), int(d.i[i + 2]), int(d.i[i + 1])])
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	print("模型 ", ResourceSaver.save(m, "res://assets/models/arm_%s.res" % a[1]), " 三角形 ", ix.size() / 3, " 大小 ", m.get_aabb())
	var im := Image.load_from_file("%s/arm_%s.png" % [a[0], a[1]])
	im.generate_mipmaps()
	var t := PortableCompressedTexture2D.new()
	t.keep_compressed_buffer = true
	t.create_from_image(im, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY, false, 0.92)
	print("貼圖 ", ResourceSaver.save(t, "res://assets/tex/arm_%s.res" % a[1], ResourceSaver.FLAG_COMPRESS))
	quit()
