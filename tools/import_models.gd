extends SceneTree
# 把 tools/blender/out_models.json 轉成 assets/models/<分類>/*.res，分類表在 src/render/model_paths.gd
# 用法：godot --headless -s tools/import_models.gd
const PAL := {
	"skin": 0xc99a72, "cloth": 0xb29a62, "hood": 0x4f6146, "hose": 0x5d5246, "leather": 0x80583a, "leatherdk": 0x4a3626,
	"steel": 0xa3acae, "steeldk": 0x6a7478, "brass": 0xb08a3e, "roll": 0x93896c, "fur": 0x6f5c49, "furdk": 0x45392f,
	"furlt": 0x907a5c, "tusk": 0xd8d2bd, "snout": 0x8a5f58, "eye": 0xe7604a, "bark": 0x6a5540, "barkdk": 0x554838,
	"wood": 0xb39a6b, "leaf": 0x3f6c4c, "leafdk": 0x2d5142, "leaflt": 0x5a8650, "rock": 0x878c8a, "fern": 0x4f7a3c,
}

func _init() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/blender/out_models.json"))
	var keys: Array = data["keys"]
	var piv: Dictionary = data["piv"]
	for name in data["parts"]:      # 先確認每個模型都有登記，免得匯入到一半才停
		if ModelPaths.path(name) == "":
			quit(1)
			return
	for name in data["parts"]:
		var b := Marshalls.base64_to_raw(data["parts"][name])
		var nv := b.decode_u32(0)
		var ni := b.decode_u32(4)
		var s := b.decode_float(8)
		var pv: Array = piv.get(name, [0, 0, 0])
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		var cols := PackedColorArray()
		var uvs := PackedVector2Array()
		var o_n := 12 + nv * 6
		var o_q := 12 + nv * 9
		for i in nv:
			verts.append(Vector3(b.decode_s16(12 + i * 6) / s - pv[0], b.decode_s16(14 + i * 6) / s - pv[1], b.decode_s16(16 + i * 6) / s - pv[2]))
			norms.append(Vector3(b.decode_s8(o_n + i * 3), b.decode_s8(o_n + i * 3 + 1), b.decode_s8(o_n + i * 3 + 2)).normalized())
			var key: int = b[o_q + i * 4]
			var kind: int = b[o_q + i * 4 + 2]
			var ao := 1.0 if kind == 3 else 0.42 + 0.58 * b[o_q + i * 4 + 3] / 255.0
			var h: int = PAL[keys[key]]
			cols.append(Color(((h >> 16) & 255) / 255.0 * ao, ((h >> 8) & 255) / 255.0 * ao, (h & 255) / 255.0 * ao, 1.0))
			uvs.append(Vector2(b[o_q + i * 4 + 1], kind))
		var o_i := 12 + nv * 13
		o_i += o_i % 2
		var idx := PackedInt32Array()
		for i in range(0, ni, 3):   # Godot 的正面是順時針，所以對調兩個頂點
			idx.append(b.decode_u16(o_i + i * 2))
			idx.append(b.decode_u16(o_i + i * 2 + 4))
			idx.append(b.decode_u16(o_i + i * 2 + 2))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var path := ModelPaths.path(name)
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var err := ResourceSaver.save(m, path)
		print(name, " ", nv, " verts ", ni / 3, " tris ", "ok" if err == OK else "ERR %d" % err)
	var f := FileAccess.open(ModelPaths.PIVOTS, FileAccess.WRITE)
	f.store_string(JSON.stringify(piv))
	f.close()
	quit()
