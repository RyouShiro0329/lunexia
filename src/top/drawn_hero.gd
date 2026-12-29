class_name DrawnHero
extends Node3D
## 主角的精細畫法：先在 3D 軟體裡做出逐根毛髮的模型，照遊戲的骨架擺好每一格，從八個方向算成小圖，遊戲裡只換圖。
## 一套圖只配一把武器，換成別把就回到即時的 3D 角色。圖和 2D 怪物一樣沒有放進倉庫，沒放就不會出現這個選項。

const DIRS := ["res://assets/drawn/", "/drawn/"]      ## 後面那個是網頁版，由頁面先下載好放進去
const ARM := {"Q2": "sword", "K2": "greatsword"}
const BREATH := [0, 1, 2, 3, 2, 1]
## 沒有另外算圖的招式，用動作最接近的代替
const LIKE := {
	"sword": {"sweep": "l2", "bash": "l1", "poke": "stab", "edge": "l1", "scoop": "l2", "plunge": "hv", "l3": "hv"},
	"greatsword": {"dash": "l1", "hoist": "up", "haul": "l2", "plunge": "hv", "heave": "hv", "half": "l2", "butt": "l1", "haulback": "l2", "crestback": "l1", "crest": "l2", "rake": "sweep", "moon": "sweep", "repel": "l1", "cleave": "hv", "pry": "up", "drive": "hv"}}

static var on := false

var card := MeshInstance3D.new()
var mat := ShaderMaterial.new()
var shown := false             ## 這一格有沒有畫出來
var last := ""                 ## 現在播哪一段的第幾格，檢查用
var set_ := {}
var _of := ""
var _t := 0.0

func _init() -> void:
	mat.shader = preload("res://shaders/drawn_hero.gdshader")
	card.mesh = Haunt._card()
	card.material_override = mat
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.extra_cull_margin = 8.0
	add_child(card)
	visible = false

static func find(id: String) -> String:
	for d in DIRS:
		if FileAccess.file_exists(d + id + ".json"):
			return d + id
	return ""

static func can(id: String) -> bool:
	return ARM.has(id) and find(id) != ""

## 換人的時候才讀圖，一次只留一套在記憶體裡
func _load(id: String) -> bool:
	if _of == id:
		return not set_.is_empty()
	_of = id
	set_ = {}
	var path := find(id)
	if path == "":
		return false
	var img := Image.new()
	if img.load_webp_from_buffer(FileAccess.get_file_as_bytes(path + ".webp")) != OK:
		return false
	img.convert(Image.FORMAT_R8)
	set_ = JSON.parse_string(FileAccess.get_file_as_string(path + ".json"))
	var ink := Image.create(256, 1, false, Image.FORMAT_RGBA8)      # 圖裡存的是色號，顏色另外一排，記憶體只要四分之一
	for i in set_.ink.size():
		ink.set_pixel(i, 0, Color.html(set_.ink[i]))
	mat.set_shader_parameter("tex", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("ink", ImageTexture.create_from_image(ink))
	mat.set_shader_parameter("fine", float(set_.per))
	return true

## 角色擺好姿勢之後呼叫。回傳有沒有接手畫主角
func step(dt: float, p, cam: Camera3D) -> bool:
	var id: String = Game.settings.hero
	shown = on and ARM.get(id, "") == p.weapon_id() and _load(id)
	visible = shown and p.body.root.visible
	if not shown:
		return false
	_t += dt
	position = p.body.root.position
	var q := _pick(p)
	last = "%s_%d" % q
	var f := -cam.global_basis.z
	var side := wrapi(roundi((atan2(f.x, f.z) + PI - p.body.root.global_rotation.y) / (PI / 4.0)), 0, 8)      # 0 面對鏡頭，往角色的左手邊數
	var b: Array = set_.clips[q[0]].f[q[1]][side]
	mat.set_shader_parameter("box", Vector4(b[0], b[1], b[2], b[3]))
	mat.set_shader_parameter("off", Vector2(b[4], b[5]))
	mat.set_shader_parameter("hit", 0.85 if p.state in ["hurt", "down"] and p.t < 0.05 else 0.0)
	return true

func _pick(p) -> Array:
	var bare := "" if p.armed else "0"
	match p.state:
		"run":
			var k: String = "run" if p.vnow.length() > (set_.clips.run.v + set_.clips.walk.v) * 0.5 else "walk"
			return [k + bare, int(fposmod(p.body.ph, 1.0) * 8.0) % 8]
		"atk":
			var a: Dictionary = p.atk
			var nm: String = a.get("anim", "l1")
			if not set_.clips.has(nm):
				nm = LIKE[p.weapon_id()].get(nm, "l1")
			return [nm, _near(nm, phase(p.t, a.get("a0", 0.1), a.get("a1", 0.2), a.get("dur", 0.4)))]
		"block", "ready", "roll", "hurt", "down", "dead", "air", "art":
			return [p.state, _near(p.state, p.t)]
	return ["idle" + bare, BREATH[int(fposmod(_t / set_.clips.idle.T, 1.0) * 6.0) % 6]]

## 出招走到哪裡：0 到 1 是舉起來，1 到 2 是打得到人的時候，2 到 3 是收回來。每一招快慢不同也對得上
static func phase(t: float, a0: float, a1: float, dur: float) -> float:
	return t / a0 if t < a0 else 1.0 + (t - a0) / (a1 - a0) if t < a1 else 2.0 + (t - a1) / maxf(dur - a1, 0.05)

func _near(k: String, x: float) -> int:
	var at: Array = set_.clips[k].at
	var best := 0
	for i in at.size():
		if absf(at[i] - x) < absf(at[best] - x):
			best = i
	return best
