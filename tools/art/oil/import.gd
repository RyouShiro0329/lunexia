extends "res://tools/art/import_art.gd"
## 把 photo.py、paint.py、small.py、trees.py 的成品（$OIL_OUT，預設 /tmp/oil_out）存進 assets/tex_o/ 與 assets/models_o/。
## 用法：godot --headless -s tools/art/oil/import.gd；跑完再烘遠景樹：xvfb-run godot --rendering-method gl_compatibility -s tools/art/bake_far.gd -- oil，再加 isle 跑一次
## 貼圖用 WebP 壓著存，下載才不會變大；讀進顯示卡之後大小一樣
func _init() -> void:
	var from := OS.get_environment("OIL_OUT") if OS.has_environment("OIL_OUT") else "/tmp/oil_out"
	for d in ["tex_o", "models_o"]:
		DirAccess.make_dir_recursive_absolute("res://assets/" + d)
	for f in DirAccess.get_files_at(from):
		if f.ends_with(".png"):
			var im := Image.load_from_file(from.path_join(f))
			im.generate_mipmaps()
			press(im, f.get_basename())
	if FileAccess.file_exists(from.path_join("env.json")):
		_env(from.path_join("env.json"), "models_o")
	quit()

static func press(im: Image, name: String) -> void:
	PortableCompressedTexture2D.set_keep_all_compressed_buffers(true)
	var t := PortableCompressedTexture2D.new()
	t.create_from_image(im, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY, false, 0.88)
	ResourceSaver.save(t, "res://assets/tex_o/%s.res" % name)
