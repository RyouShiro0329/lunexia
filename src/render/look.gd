class_name Look
## 畫風示範的開關：0 現在的樣子、1 只換場景與光影、2 人物也換（五頭身）、3 人物也換（真人比例）。
## 換法是把已載入的著色器換成 shaders/real/ 裡同名的內容，貼圖改讀 assets/real/tex/。

const SWAP := ["ground", "env", "env_fade", "env_cut", "env_cut_fade", "char", "char_rig", "outline", "outline_rig", "sky", "water", "halo", "blob", "fall", "grade", "particle"]
const FX := ["after", "blaze", "flare", "flat", "ghost", "gloom", "glow", "ray", "rift_field", "rift_pane", "rift_shade", "rift_tear", "ring", "slash"]
static var level := 0
static var _old := {}
static var pick := 3             ## 畫風試玩版選了哪一種、換之前站在哪（場景會整個重新載入，所以記在這裡）
static var keep := {}

static func boot() -> void:
	var v := OS.get_environment("LOOK")
	if v != "":
		apply(int(v))

static func apply(k: int) -> void:
	level = k
	for n in SWAP + FX:
		var s: Shader = load("res://shaders/%s.gdshader" % n)
		if not _old.has(n):
			_old[n] = s.code
		if k == 0:
			s.code = _old[n]
		elif n in FX:      # 特效照舊畫，只把顏色換算成線性
			var c: String = _old[n]
			var i := c.rfind("}")
			s.code = c.substr(0, i) + "\n\tALBEDO = pow(max(ALBEDO, vec3(0.0)), vec3(2.0)) * 0.6;\n}\n"
		else:
			s.code = load("res://shaders/real/%s.gdshader" % n).code

static var _rigs := {}
const FIVE := {"k": 0.90, "head": 1.42, "hand": 1.12, "foot": 1.06}      ## 五頭身：身體縮小、頭放大

## 這隻角色的寫實骨架（沒有就回傳空的）
static func rig(pre: String) -> Dictionary:
	if level < 2:
		return {}
	if _rigs.is_empty():
		_rigs = JSON.parse_string(FileAccess.get_file_as_string("res://assets/real/models/rigs.json"))
	return _rigs.get(pre, {})

static func mesh(n: String) -> Mesh:
	var p := "res://assets/real/models/%s.res" % n
	if not ResourceLoader.exists(p):
		p = "res://assets/real/models/%s.res" % n.trim_suffix("lo")
	return load(p) if level > 1 and ResourceLoader.exists(p) else null

## 寫實角色的材質。t 是圖集的名字，bone＝整隻的骨架版
static func skin(t: String, bone: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/real/skin_rig.gdshader" if bone else "res://shaders/real/skin.gdshader")
	m.set_shader_parameter("atlas", tex(t))
	m.set_shader_parameter("nor", tex(t + "_n"))
	return m

static func tex(n: String) -> Texture2D:
	var p := "res://assets/real/tex/%s.webp" % n
	return load(p) if level > 0 and ResourceLoader.exists(p) else null
