class_name Look
## 畫風示範的開關：0 現在的樣子、1 像素寫實（頭身比拉長、柔和遠霧、秋色森林）。
## 換法：著色器換成 shaders/pix/ 裡同名的內容，貼圖與模型優先讀 assets/pix/，沒有的沿用原本的。

static var level := 0
static var _old := {}
static var _rigs := {}
static var pick := 1             ## 畫風試玩版選了哪一種、換之前站在哪（場景會整個重新載入，所以記在這裡）
static var keep := {}

static func boot() -> void:
	var v := OS.get_environment("LOOK")
	if v != "":
		apply(int(v))

static func apply(k: int) -> void:
	level = k
	for f in ResourceLoader.list_directory("res://shaders/pix"):
		if f.get_extension() != "gdshader" or not ResourceLoader.exists("res://shaders/" + f):
			continue
		var s: Shader = load("res://shaders/" + f)
		if not _old.has(f):
			_old[f] = s.code
		s.code = _old[f] if k == 0 else load("res://shaders/pix/" + f).code

## 這隻角色的新骨架（沒有就回傳空的）
static func rig(pre: String) -> Dictionary:
	if level == 0:
		return {}
	if _rigs.is_empty():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pix/models/pivots.json"))
		for n in d.k:
			_rigs[n] = {"k": d.k[n], "piv": d.piv, "bend": d.bend}
	return _rigs.get(pre, {})

static func mesh(n: String) -> Mesh:
	var p := "res://assets/pix/models/%s.res" % n
	return load(p) if level > 0 and ResourceLoader.exists(p) else null

static func tex(n: String) -> Texture2D:
	var p := "res://assets/pix/tex/%s.webp" % n
	return load(p) if level > 0 and ResourceLoader.exists(p) else null
