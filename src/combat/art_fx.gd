class_name ArtFx
extends Node3D
## 招式放出來的東西：劍氣、旋風、飛行物、落下物、地刺、火柱、地面區域、土牆、環繞的刃、裂地、殘影、陷阱、法陣、月亮、暗幕。
## 平面的光全部畫在同一個 GlowMesh；岩石用幾個共用的模型輪流擺；箭、短劍、盾這些有形體的飛行物，同一種合成一批畫。
## 每樣東西都記著 by（誰放的）與 c（出招那一刻的倍率，見 Hero.context），之後打到人用 by.hurt() 結算。

const EL := {      # 屬性 -> [邊, 芯]
	"moon": [Color(0.50, 0.68, 1.0), Color(0.90, 0.95, 1.0)],
	"wind": [Color(0.40, 0.90, 0.66), Color(0.90, 1.0, 0.94)],
	"fire": [Color(1.0, 0.40, 0.12), Color(1.0, 0.90, 0.55)],
	"water": [Color(0.20, 0.56, 0.95), Color(0.80, 0.95, 1.0)],
	"earth": [Color(0.70, 0.50, 0.28), Color(0.98, 0.88, 0.66)],
	"dark": [Color(0.44, 0.25, 0.64), Color(0.82, 0.68, 0.96)],
	"gold": [Color(1.0, 0.70, 0.28), Color(1.0, 0.97, 0.80)],
	"ice": [Color(0.50, 0.82, 1.0), Color(0.94, 1.0, 1.0)],
	"red": [Color(0.86, 0.16, 0.12), Color(1.0, 0.98, 0.93)],
	"steel": [Color(0.60, 0.65, 0.72), Color(1.0, 1.0, 1.0)],
	"bolt": [Color(0.55, 0.78, 1.0), Color(0.96, 1.0, 1.0)],
}
const ROCKS := 18                ## 同時最多幾塊岩石模型，超過就拿最舊的來用
const SOLID := ["arrow", "dagger", "shield", "rock", "h_saya"]      ## 有模型的飛行物，其餘用光畫
const KINDS := ["wave", "gale", "shot", "trap", "mine", "rain", "fall", "spike", "pillar", "field", "wall", "orbit", "rend", "strike", "ring", "mark", "shade"]
const ECHO := 0.20               ## 月影：影子慢幾秒
const MOONS := {"r": 1.6, "size": 0.72, "v": 5.6, "gap": 0.4, "dmg": 11.0}      ## 殘輪：繞身的月刃

var world
var gm := GlowMesh.new()
var sm := BrushMesh.new(preload("res://shaders/slash.gdshader"), 9)       ## 斬擊甩過去的氣流
var bm := BrushMesh.new(preload("res://shaders/blaze.gdshader"), 11)      ## 從地面炸起來的爆焰（蓋在地上的斬痕上面）
var pm := BrushMesh.new(preload("res://shaders/flare.gdshader"), 9)      ## 月牙、刀光與月亮
var reaps := Reap.new(self)      ## 原地的大範圍斬擊
var rakes := Rake.new(self)      ## 貼著地面往前刨的爪痕
var rubble := Rubble.new(self)   ## 重劍砸地：犁溝、裂痕、土塊、炸開的光
var wakes := Wake.new(self)      ## 劍走過的地方留下的光
var slabs := Slab.new(self)      ## 被劍掀起來翻過去的整塊地
var hurls := Hurl.new(self)      ## 被重劍轟飛的敵人、借月腳下的月光
var lunges := Lunge.new(self)    ## 平舉重劍往前衝、捅穿
var gusts := Gusts.new(self)     ## 刀的風與霧：鐮鼬、隔空裂開、白霧
var fates := Fates.new(self)     ## 了白：停在空中的刀痕、遲來的一刀、爛泥
var spells := Spells.new(self)   ## 法杖：雷、冰、水牢、石林
var relics := Relics.new(self)   ## 魔導具：留守、反轉、黑星、鎖印、結界、護符、隕石坑
var spears := Spears.new(self)   ## 長槍：擲出去的槍、插旗、插滿地面的槍、槍影
var knives := Knives.new(self)   ## 短劍：釘刀、黏瓶、油、埋在地上的刀、站在身後的影子
var bows := Bows.new(self)       ## 弓：插在身上的箭、被困住的敵人、用掉的夾子、引線、白熱的路線
var grapples := Grapples.new(self)      ## 拳：抓在手上的敵人、拋接、塌陷、墜震、舊傷
var hung: Array = []             ## 停在空中的刀痕：{by, c, h, p, d, t, go 再幾秒落下（負的是還停著）}
var plates: Array = []           ## 掀下來的甲片：{by, p, t}
var gloom := 0.0
var rush := 0.0                  ## 奮力一擊的瞬間，畫面往四周拉開的模糊
var _dark := MeshInstance3D.new()
var _dark_m := ShaderMaterial.new()
var _l := {}                     ## 種類 -> 正在飛的東西
var _moon := {}
var _gust := {}                  ## 正在掃過草地的風壓：{p 原點, d 方向, t, k 力道, c 半張角的餘弦}
var _rocks: Array = []           ## 岩石模型池：{n 節點, kind, mats, t}
var _round: Array[Transform3D] = []      ## 這一格繞著人轉的石頭在哪裡
var _more := {}                  ## 這一格還要多畫哪些有模型的東西：種類 -> 位置（見 put）
var _packs := {}                 ## 有形體的飛行物：種類 -> {mm 一整批的位置, n 本體與外框, mats}
var _ghost := Node3D.new()       ## 岩石被別的招式搶走時，原本的主人改拿這個看不見的空節點

func _init(w) -> void:
	world = w
	add_child(gm)
	add_child(sm)
	add_child(bm)
	add_child(pm)
	add_child(_ghost)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_dark.mesh = q
	_dark_m.shader = preload("res://shaders/gloom.gdshader")
	_dark_m.render_priority = -100
	_dark.material_override = _dark_m
	_dark.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))
	_dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dark.visible = false
	add_child(_dark)
	for k in KINDS:
		_l[k] = []

func clear() -> void:
	for k in KINDS:
		_l[k].clear()
	reaps.l.clear()
	rakes.l.clear()
	rubble.clear()
	wakes.l.clear()
	slabs.clear()
	hurls.clear()
	lunges.clear()
	gusts.clear()
	fates.clear()
	spells.clear()
	relics.clear()
	spears.clear()
	knives.clear()
	bows.clear()
	grapples.clear()
	hung.clear()
	plates.clear()
	for m in [gm, sm, bm, pm]:      # 標題畫面不跑 step，不擦掉的話最後一格的光會一直留著
		m.begin()
		m.commit()
	_draw_packs()
	for r in _rocks:
		r.n.visible = false
		r.t = -1.0
	_moon = {}
	if not _gust.is_empty():
		_gust.t = 99.0
		_step_gust(0.0)
	gloom = 0.0
	rush = 0.0
	_dark.visible = false

static func el(h: Dictionary, def: String = "moon") -> Array:
	return EL[h.get("el", def)]

## 屬性的主色換成刀光用的：月色與鋼另外調過
static func tone(c: Color) -> Color:
	return Reap.GLOW if c == EL.moon[0] else (Flare.SILVER if c == EL.steel[0] else c)

static func vec(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b).lerp(Vector3.ONE, 0.35)

func _add(k: String, o: Dictionary) -> Dictionary:
	o.t = o.get("t", 0.0)
	_l[k].append(o)
	return o

## 一個人最多留 most 個，多的收掉最舊的。朋友放的不算在自己頭上
func _cap(k: String, by, most: int) -> void:
	var l: Array = _l[k]
	var own := range(l.size()).filter(func(i): return l[i].by == by)
	if own.size() > most:
		for r in l[own[0]].get("rocks", []):
			_free_rock(r)
		l.remove_at(own[0])

## 以 p 為中心、貼著地面的一圈點
func _pts(p: Vector2, r: float, n: int = 28) -> PackedVector3Array:
	var l := PackedVector3Array()
	for i in n:
		var a := i * TAU / n
		l.append(Forest.ground(p.x + cos(a) * r, p.y + sin(a) * r) + Vector3(0, 0.07, 0))
	return l

# ---------- 放出來 ----------
## 劍氣。n 道並排用 side（隔幾公尺）或 fan（散開多少）；high 上下打得到多遠；
## gap 每隔幾秒可以再割同一個敵人；
## roll 只寫 1.57（直立）或不寫（全平）：往前直飛的斜著一片很怪；
## boom 盡頭炸開（pop 是打到就炸）。放出去就是放出去，飛到盡頭散掉，不會折返（主人 2026-12-24）
func wave(by, c: Dictionary, p: Vector3, d: Vector2, h: Dictionary) -> void:
	var o := {"by": by, "c": c, "p": p + Vector3(d.x, 0, d.y) * 0.9, "d": d, "h": h, "hit": [], "met": [], "drop": 0.0}
	_add("wave", o)
	if by.apex() & 1 == 1:      # 月影：每一道劍氣都有一道影子慢半拍跟著，角度和本體一樣
		var q := h.duplicate()
		for k in ["boom", "drop", "knock", "stun", "stop"]:
			q.erase(k)
		q.dmg = h.get("dmg", 0.0) * by.echo_k()
		_add("wave", {"by": by, "c": c, "p": o.p, "d": d, "h": q, "hit": [], "met": [], "drop": 0.0, "t": -ECHO, "dim": true})

func gale(by, c: Dictionary, p: Vector2, d: Vector2, h: Dictionary) -> void:
	_add("gale", {"by": by, "c": c, "p": p, "d": d, "h": h, "tick": 0.0})

func trap(by, c: Dictionary, p: Vector2, d: Vector2, h: Dictionary) -> void:
	_add("trap", {"by": by, "c": c, "p": p, "d": d, "h": h})
	_cap("trap", by, int(h.get("cap", 4)))

func mine(by, c: Dictionary, p: Vector2, fuse: float, h: Dictionary) -> void:
	_add("mine", {"by": by, "c": c, "p": p, "fuse": fuse, "h": h})

func moonrise(by, secs: float, col: String = "moon") -> void:
	_moon = {"by": by, "t": 0.0, "T": secs, "yaw": by.input.cam_yaw, "col": EL[col]}

## 從天上陸續落下 n 個東西。at 決定落在哪裡：foe 敵人身上、front 前方、self 自己四周
func rain(by, c: Dictionary, p: Vector2, h: Dictionary) -> void:
	var n: int = h.get("n", 8) + int(h.get("per", 0) * floorf(c.get("gems", 6.0)))
	_add("rain", {"by": by, "c": c, "p": p, "h": h, "left": n, "all": n, "next": 0.0})

## extra：陪襯用的，大小與時間錯開，不算傷害
func fall(by, c: Dictionary, p: Vector2, h: Dictionary, extra: bool = false) -> void:
	var rock: bool = h.get("what", "") == "rock"
	var v := p      # 畫在哪裡。石頭很大，落在自己旁邊會把自己埋住，所以往外推；傷害照原本的落點算
	var room: float = 0.8 * h.get("size", 1.0) + 0.5
	if rock and p.distance_to(by.pos) < room:
		v = by.pos + (by.pos.direction_to(p) if p.distance_to(by.pos) > 0.1 else by.dir) * room
	var a: float = by.dir.angle() + randf_range(-0.6, 0.6) if h.get("what", "") == "meteor" else randf() * TAU      # 隕石從遠方斜斜飛來，才看得到它掉下來
	_add("fall", {"by": by, "c": c, "p": p, "h": h, "a": a, "done": false, "g": Forest.ground(v.x, v.y), "rock": null, "near": rock and _by_cam(v), "show": extra or h.get("show", false),
		"s": h.get("size", 1.0) * (randf_range(0.55, 0.95) if extra else 1.0), "t": -randf() * 0.12 if extra else -h.get("wait", 0.0)})
	if h.get("what", "") == "meteor" and h.get("size", 1.0) >= 2.0:      # 大隕石：愈來愈近的呼嘯，錄音的頂點在 1.4 秒，調到剛好落地
		Sfx.at("meteor", _l.fall[-1].g, clampf(1.4 / (h.get("wait", 0.0) + h.get("down", 0.34)), 0.45, 2.0), -2.0)

func shot(by, c: Dictionary, proj: String, from: Vector3, v: Vector3, h: Dictionary, grav: float) -> void:
	_add("shot", {"by": by, "c": c, "x": Transform3D(Basis(), from), "proj": proj, "p": from, "v": v, "h": h, "g": grav, "stuck": 0.0, "hit": [], "left": int(h.get("pierce", 0)), "hop": int(h.get("bounce", 0)), "tail": [from], "back": false})

## 地刺：l 是 [位置, 等幾秒] 的清單
func spikes(by, c: Dictionary, l: Array, h: Dictionary) -> void:
	for q in l:
		if h.get("show", false) and (_by_cam(q[0]) or absf(Forest.height(q[0].x, q[0].y) - by.y) > 0.8):
			continue
		_add("spike", {"by": by, "c": c, "p": q[0], "h": h, "t": -q[1], "a": randf() * TAU, "g": Forest.ground(q[0].x, q[0].y), "done": false, "rock": null, "out": q[2] if q.size() > 2 else Vector2.ZERO, "s": h.get("size", 1.0) * randf_range(0.85, 1.15)})

func pillars(by, c: Dictionary, l: Array, h: Dictionary) -> void:
	for q in l:
		_add("pillar", {"by": by, "c": c, "p": q[0], "h": h, "t": -q[1], "g": Forest.ground(q[0].x, q[0].y), "pts": _pts(q[0], h.r, 18), "tick": 0.0, "on": false, "d": q[2] if q.size() > 2 else by.dir})

func field(by, c: Dictionary, p: Vector2, h: Dictionary) -> void:
	var s: Array = []
	for i in int(6 + h.r * 4.0):
		var q: Vector2 = p + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * h.r * 0.92
		s.append([Forest.ground(q.x, q.y), randf()])
	_add("field", {"by": by, "c": c, "p": p, "h": h, "g": Forest.ground(p.x, p.y), "pts": _pts(p, h.r), "seed": s, "tick": 0.0})

func wall(by, c: Dictionary, p: Vector2, d: Vector2, h: Dictionary) -> void:
	_add("wall", {"by": by, "c": c, "p": p, "d": d, "h": h, "rocks": [], "hit": []})
	_cap("wall", by, h.get("cap", 2))

## by 的盾還在外面飛（或插在敵人身上）嗎
func flung(by) -> bool:
	return _l.shot.any(func(o): return o.proj == "shield" and o.by == by)

## 把插在外面的盾叫回來
func recall(by) -> void:
	for o in _l.shot:
		if o.proj == "shield" and o.by == by and o.stuck > 0.0:
			_home(o)

func _home(o: Dictionary) -> void:
	o.stuck = 0.0
	o.t = 0.0
	o.back = true
	o.hit.clear()
	o.left = 99
	if is_same(o.by.get("dart"), o):
		o.by.dart = null
		o.by.buffs.erase(o.h.get("pinned", "dart"))
	Sfx.at("grab", o.p, 0.8, -4.0)

func orbit(by, c: Dictionary, h: Dictionary) -> void:
	_l.orbit = _l.orbit.filter(func(o): return o.by != by or o.c.id != c.id)
	_add("orbit", {"by": by, "c": c, "h": h, "tick": 0.0})

func rend(by, c: Dictionary, p: Vector2, d: Vector2, h: Dictionary) -> void:
	var l: Array = []
	var n := int(h.d / 0.7) + 1
	for i in n:
		var q := p + d * i * 0.7 + Vector2(-d.y, d.x) * (randf_range(-0.22, 0.22) if i > 0 else 0.0)
		var g := Forest.ground(q.x, q.y) + Vector3(0, 0.08, 0)
		if i > 0 and absf(g.y - l[-1].y) > 0.8:      # 碰到陡壁就停，裂痕不會沿著牆往上爬
			break
		l.append(g)
	_add("rend", {"by": by, "c": c, "p": p, "d": d, "h": h, "pts": l, "hit": [], "at": 0.0})

## 過一會兒才打到的一刀（殘影、影子、咒印）
func strike(by, c: Dictionary, e, h: Dictionary, delay: float, how: String = "") -> void:
	_add("strike", {"by": by, "c": c, "e": e, "h": h, "t": -delay, "how": how})

## 腳下的法陣，跟著人走
func circle(by, r: float, col: String, secs: float, stay: bool = false) -> void:
	_add("ring", {"by": by, "r": r, "col": EL[col], "T": secs, "stay": stay, "id": by.art, "p": by.pos})

## 咒唸完了還扣著不放：腳下的魔法陣跟著留著
func keep_circle(by) -> void:
	for o in _l.ring:
		if o.by == by and not o.stay:
			o.t = minf(o.t, o.T - 0.25)

func _mark(o: Dictionary) -> void:
	_l.mark.append(o)

func slash(p: Vector3, d: Vector2, r: float, tilt: float, col: Color) -> void:
	_mark({"k": "slash", "t": 0.0, "T": 0.2, "p": p, "d": d, "r": r, "tilt": tilt, "col": col})

## 全身橫掃的刀光：順著劍的方向在身邊劃開一大圈。turn 是 1 從右往左、-1 從左往右
func sweep(p: Vector3, d: Vector2, r: float, roll: float, col: Array, turn: float = 1.0) -> void:
	_mark({"k": "sweep", "t": 0.0, "T": 0.42, "p": p, "d": d, "r": r, "roll": roll, "el": col, "turn": turn})

## 劍氣在地上犁出來的痕跡。arc 是弧形切口 [離多遠, 半張角, 多粗]，跟著劍氣往前一道一道出現；n 是像爪痕一樣往前刨的溝。
## 剛裂開時透著光，光退了留下翻起來的土
func scar(p: Vector2, d: Vector2, h: Dictionary) -> void:
	var l: Array = []
	var v: float = h.get("v", 17.0)
	for c in h.get("arc", []):
		var n := maxi(14, ceili(c[1] * 11.0))      # 繞得愈多切得愈細，整圈才是圓的
		var a := Vector3.ZERO
		for i in n + 1:
			var x := lerpf(-1.0, 1.0, float(i) / n)
			var q: Vector2 = p + d.rotated(x * c[1] + 0.06) * (c[0] + randf_range(-0.04, 0.04))
			var b := Forest.ground(q.x, q.y) + Vector3(0, 0.05, 0)
			if i > 0 and absf(b.y - a.y) < 0.6:
				l.append([a, b, c[2] * (1.0 if c[1] > 3.0 else pow(maxf(0.03, 1.0 - x * x), 0.7)), maxf(0.0, c[0] - 3.0) / v + absf(x) * 0.04])
			a = b
	for i in h.get("crack", 0):      # 沿著最外圈的斬痕裂開來的地面
		var c: Array = h.arc[0]
		var dd := d.rotated(lerpf(-c[1], c[1], (i + randf()) / h.crack) * 0.95)
		var q: Vector2 = p + dd * c[0] * randf_range(0.90, 0.98)
		var way := dd.rotated(randf_range(-0.9, 0.9)) * (1.0 if randf() < 0.65 else -1.0)
		var a := Forest.ground(q.x, q.y) + Vector3(0, 0.05, 0)
		for k in 3:
			way = way.rotated(randf_range(-0.7, 0.7))
			q += way * randf_range(0.28, 0.55)
			var b := Forest.ground(q.x, q.y) + Vector3(0, 0.05, 0)
			if absf(b.y - a.y) > 0.6:
				break
			l.append([a, b, c[2] * [0.55, 0.38, 0.20][k], 0.10 + 0.03 * k])
			a = b
	var lanes: int = h.get("n", 0)
	for i in lanes:
		var x := i - (lanes - 1) / 2.0
		var dd := d.rotated(x * h.get("fan", 0.0))
		var from: Vector2 = p + dd * h.get("r", 1.6) + Vector2(-d.y, d.x) * x * h.get("gap", 0.0)
		var far: float = h.get("d", 4.0) * randf_range(0.85, 1.0)
		var a := Vector3.ZERO
		var m := maxi(3, int(far / 0.7))
		for k in m + 1:
			var q: Vector2 = from + dd * far * k / m
			var b := Forest.ground(q.x, q.y) + Vector3(0, 0.05, 0)
			if k > 0:
				if absf(b.y - a.y) > 0.6:
					break
				l.append([a, b, h.get("cut", 0.10) * sin(PI * clampf((k - 0.4) / m, 0.08, 0.92)), far * (k - 1) / m / v])
			a = b
	_mark({"k": "scar", "t": 0.0, "T": h.get("T", 2.4), "l": l, "el": el(h)})

## 一圈月牙從中間往外綻開
func bloom(p: Vector3, r: float, col: Array, n: int = 8) -> void:
	_mark({"k": "bloom", "t": 0.0, "T": 0.5, "p": p, "r": r, "n": n, "a": randf() * TAU, "el": col})

## 刀痕停在空中不散：{r 多大, roll 斜幾弧度, turn, 其他是落下時的命中欄位}。招式被打斷就散掉
func hang(by, c: Dictionary, h: Dictionary) -> void:
	hung.append({"by": by, "c": c, "h": h, "p": by.ground() + Vector3(by.dir.x, 0, by.dir.y) * 0.6 + Vector3(0, 1.15 + 0.22 * (hung.size() % 3), 0), "d": by.dir, "t": 0.0, "go": -1.0})

func drop(by) -> void:
	var n := 0
	for o in hung:
		if o.by == by and o.go < 0.0:
			o.go = 0.10 + 0.05 * n
			n += 1

func _hung(dt: float) -> void:
	for i in range(hung.size() - 1, -1, -1):
		var o: Dictionary = hung[i]
		o.t += dt
		var u := clampf(o.t / 0.12, 0.0, 1.0)
		var sink := 0.0
		if o.go >= 0.0:
			o.go -= dt
			sink = clampf(1.0 - o.go / 0.10, 0.0, 1.0) if o.go < 0.10 else 0.0
		elif o.by.art != o.c.id or o.t > 6.0:
			hung.remove_at(i)
			continue
		var f := Vector3(o.d.x, 0, o.d.y)
		var s: Vector3 = Vector3(-o.d.y, 0, o.d.x).rotated(f, o.h.get("roll", 0.0) * (1.0 - sink))
		var p: Vector3 = o.p - Vector3(0, 0.9 * sink, 0)
		Flare.blade(pm, p + f * o.h.r * 0.70, f, s, s.cross(f), o.h.r * (1.0 + 0.25 * sink), o.h.r * 0.42, 0.12, 2.1, tone(EL.moon[0]), 0.75 * u + 0.4 * sink, -u if o.h.get("turn", 1.0) > 0.0 else -1.0, 1.0 if o.h.get("turn", 1.0) > 0.0 else u, 18)
		if o.go >= 0.0 and o.go <= dt:
			hung.remove_at(i)
			var c: Vector2 = Vector2(o.p.x, o.p.z) + o.d * o.h.r * 0.6
			world.fx.shock(Forest.ground(c.x, c.y), o.h.r, vec(EL.moon[0]))
			o.by.snd("moon_cut", 0.9, -1.0)
			o.by.quake(0.25)
			for e in world.enemies:
				if e.alive() and e.pos.distance_to(c) - e.radius < o.h.r and absf(e.y + e.hover * 0.5 - o.p.y) < 3.0:
					o.by.hurt(e, o.h, o.d, o.c, true)

## 掀下來的甲片掉在旁邊，走過去就撿起來
func plate(by, p: Vector2) -> void:
	if by.remote:
		return
	var a := randf() * TAU
	plates.append({"by": by, "p": world.walk(p, p + Vector2.from_angle(a) * 1.6, by.y, 0.2)[0], "a": a, "t": 0.0})

func _plates(dt: float) -> void:
	for i in range(plates.size() - 1, -1, -1):
		var o: Dictionary = plates[i]
		o.t += dt
		var g := Forest.ground(o.p.x, o.p.y) + Vector3(0, 0.10 + maxf(0.0, 1.2 * sin(minf(o.t / 0.5, 1.0) * PI)), 0)
		var x := Vector3(cos(o.a), 0.12, sin(o.a)) * 0.24
		gm.flat(g - x, g + x, 0.30, Color("8f99a6"), 1.0)
		gm.flat(g - x * 0.8, g + x * 0.8, 0.16, Color("dfe6ee"), 0.6 + 0.4 * sin(o.t * 5.0))
		if o.t > 0.5 and o.by.alive() and o.p.distance_to(o.by.pos) < 1.3:
			o.by.buff("plate", 10.0)
			o.by._say("撿起甲片", "g")
			o.by.snd("tick", 0.8)
			plates.remove_at(i)
		elif o.t > 15.0:
			plates.remove_at(i)

## 影子留在原地，T 秒後炸開。ring 是炸開時往四面八方放出去的劍氣
func shade(by, c: Dictionary, p: Vector2, h: Dictionary) -> void:
	world.fx.after_image(by, el(h)[0], h.T + 0.15)
	_add("shade", {"by": by, "c": c, "p": p, "h": h, "g": Forest.ground(p.x, p.y)})

func _shades() -> void:
	var l: Array = _l.shade
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		var h: Dictionary = o.h
		var u: float = o.t / h.T
		var col := el(h)
		for k in 3:      # 光往影子收進去，愈來愈亮
			var an: float = o.t * 9.0 + k * TAU / 3.0
			_sickle(o.g + Vector3(0, 0.9, 0), an, 1.5 * (1.0 - 0.7 * u), 0.5, u, col)
		if u >= 1.0:
			l.remove_at(i)
			bloom(o.g + Vector3(0, 0.8, 0), h.boom.r, col, 8)
			gust(o.p, Vector2.RIGHT, 0.7)
			boom(o.by, o.c, o.g, h.boom)
			if h.has("ring"):
				var n: int = h.ring.n
				for k in n:
					wave(o.by, o.c, o.g + Vector3(0, 0.95, 0), Vector2.from_angle((k + 0.5) * TAU / n), o.by.hone(h.ring, o.c))

## 風壓：從 p 往 d 掃過草地，草被壓倒再彈回來
func gust(p: Vector2, d: Vector2, k: float, half: float = PI) -> void:
	_gust = {"p": p, "d": d, "t": 0.0, "k": k, "c": cos(minf(half, PI))}

func _step_gust(dt: float) -> void:
	if _gust.is_empty():
		return
	_gust.t += dt
	var on: bool = _gust.t < 2.4
	RenderingServer.global_shader_parameter_set("gust", Vector4(_gust.p.x, _gust.p.y, _gust.t, _gust.k if on else 0.0))
	RenderingServer.global_shader_parameter_set("gust_dir", Vector3(_gust.d.x, _gust.d.y, _gust.c))
	if not on:
		_gust = {}

## 蓄力中的武器：光沿著劍身愈聚愈粗
func _charges() -> void:
	for p in world.players:
		if p.get("cur") == null or p.cur.get("pose", "") != "charge":
			continue
		var u := smoothstep(0.0, p.cur.dur, p.t)
		var col: Array = EL[p.cur.get("glow", "moon")]
		var x: Transform3D = p.blade()
		var a := x * Vector3(0, 0, 0.12)
		var b := x * Vector3(0, 0, Hero.BLADE_LEN.get(p.weapon_id(), 0.5) + 0.15 + 0.35 * u)
		if p.cur.get("coil", false):      # 四周的光一圈一圈往劍上收，愈收愈快
			for k in 3:
				var x1 := fposmod(p.t * (1.2 + 1.6 * u) + k / 3.0, 1.0)
				var c: Vector3 = (p.ground() + Vector3(0, 0.75, 0)).lerp(b, x1 * x1 * 0.6)
				var an: float = -p.t * 6.0 + k * 2.1
				var f := Vector3(cos(an), 0.25, sin(an))
				var s := Vector3(-sin(an), 0.0, cos(an))
				var r := lerpf(2.8, 0.35, pow(x1, 0.7))
				var a1 := sin(PI * x1) * (0.35 + 0.65 * u)
				gm.arc(c, f, s, r, 0.075, 1.1, col[0], 0.9 * a1, 10)
				gm.arc(c, f, s, r, 0.030, 1.1, Color.WHITE, 1.3 * a1, 10)
		if p.cur.get("blaze", false):
			_crown(p, u)
		var near := gm.cam.z * 0.14      # 往鏡頭靠一點，才不會埋在劍身裡
		var side := gm.face(b - a) * signf(gm.face(b - a).y + 0.001)
		for k in 9:      # 沿著劍身燒起來的光
			var g := a.lerp(b, (k + 0.5) / 9.0)
			var tall := (0.10 + 0.42 * u * sin(PI * (k + 1.0) / 11.0)) * (0.7 + 0.3 * sin(p.t * 31.0 + k * 2.1))
			gm.tongue(g - side * 0.06, g + side * tall - (b - a).normalized() * tall * 0.7, 0.10 + 0.05 * u, col[0], col[1], 0.9 * u)
		gm.spindle(a, b, 0.07 + 0.09 * u, col[0], 0.9 * u)
		gm.spindle(a + near, b + near, 0.02 + 0.045 * u, Color.WHITE, 1.4 * u - 0.2)

## 蓄力時腳邊炸開的氣焰：一陣一陣往外掀，一陣比一陣大，左右兩側最高
func _crown(p, u: float) -> void:
	var g: Vector3 = p.ground()
	var side := Vector3(-p.dir.y, 0, p.dir.x)
	# 腳邊這麼小一圈當成斜面就好，四個點量出坡度，不用每一節都去查地形
	var tilt := Vector2(Forest.height(g.x + 1.0, g.z) - Forest.height(g.x - 1.0, g.z), Forest.height(g.x, g.z + 1.0) - Forest.height(g.x, g.z - 1.0)) * 0.5
	for i in 4:
		var z: float = p.t - 0.10 - 0.16 * i
		if z <= 0.0 or z >= 0.5:
			continue
		var k := 0.70 + 0.22 * i
		var r := k * (0.45 + 0.9 * sqrt(z))
		for j in 37:
			var an := j * TAU / 36.0 + i * 0.7
			var d := Vector3(cos(an), 0, sin(an))
			var q := g + d * r + Vector3(0, (tilt.x * d.x + tilt.y * d.z) * r - 0.05, 0)
			bm.rung(q, q + (Vector3.UP + d * 0.75) * 1.25 * k, j * 0.36 + i * 13.0, Vector2(z, 0.10), Color(Reap.BLAZE[1], 0.45 + 0.55 * absf(d.dot(side))), j > 0)

func trace(a: Vector3, b: Vector3) -> void:
	_mark({"k": "line", "t": 0.0, "T": 1.1, "a": a, "b": b, "w": 0.035, "col": EL.moon[1]})

func split(a: Vector3, b: Vector3, col: Color = EL.moon[1]) -> void:
	_mark({"k": "line", "t": 0.0, "T": 0.4, "a": a, "b": b, "w": 0.34, "col": col})
	for i in 9:
		var c := a.lerp(b, (i + randf()) / 9.0) + Vector3(randf_range(-0.8, 0.8), randf_range(-0.4, 1.2), randf_range(-0.8, 0.8))
		var s := Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)).normalized() * randf_range(1.0, 2.2)
		_mark({"k": "line", "t": -randf() * 0.1, "T": 0.3, "a": c - s, "b": c + s, "w": 0.09, "col": col})

func beam(a: Vector3, b: Vector3, w: float, col: Color) -> void:
	_mark({"k": "beam", "t": 0.0, "T": 0.6, "a": a, "b": b, "w": 0.22 + 0.22 * w, "col": col})
	push(a, (b - a).normalized(), 0.75 + 0.6 * w, 2.4, clampi(roundi(a.distance_to(b) / 3.0), 2, 6), col)
	for i in 24:
		world.fx.add(a.lerp(b, randf()), Vector3(randf_range(-1, 1), randf_range(0, 2), randf_range(-1, 1)), randf_range(0.04, 0.10), randf_range(0.3, 0.8), col.lightened(randf() * 0.5), 0.0, 1.0)

## 往前推開的氣環。鏡頭在背後時光束會被人擋住，靠這幾圈才看得出威力
func push(a: Vector3, d: Vector3, r: float, gap: float, n: int, col: Color) -> void:
	var x := d.cross(Vector3.UP)
	if x.length_squared() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var y := x.cross(d)
	for i in n:
		_mark({"k": "ring", "t": -0.04 * i, "T": 0.34 + 0.03 * i, "p": a + d * (0.4 + i * gap), "x": x, "y": y, "r": r, "col": col})
		if i > 0:
			world.fx.dust(a.x + d.x * i * gap, a.z + d.z * i * gap, 2, 0.4)

func bolt(a: Vector3, b: Vector3, col: Color = EL.bolt[0]) -> void:
	var l: Array = [a]
	for i in range(1, 6):
		l.append(a.lerp(b, i / 6.0) + Vector3(randf_range(-0.35, 0.35), randf_range(-0.3, 0.4), randf_range(-0.35, 0.35)))
	l.append(b)
	for i in l.size() - 1:
		_mark({"k": "line", "t": 0.0, "T": 0.22, "a": l[i], "b": l[i + 1], "w": 0.07, "col": col})

func cuts(c: Vector3, r: float, col: Color = EL.moon[1], n: int = 7) -> void:
	for i in n:
		var p := c + Vector3(randf_range(-0.5, 0.5) * r, randf_range(0.4, 1.5), randf_range(-0.5, 0.5) * r)
		var s := Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)).normalized() * randf_range(0.8, 1.7)
		_mark({"k": "line", "t": -0.012 * i, "T": 0.22, "a": p - s, "b": p + s, "w": 0.08, "col": col})

## 被大範圍斬擊掃過：身上一道順著劍走的長切口
func gash(p: Vector3, d: Vector3, r: float, col: Color) -> void:
	var s := d.normalized() * r
	_mark({"k": "line", "t": 0.0, "T": 0.30, "a": p - s, "b": p + s, "w": 0.13, "col": col})
	for i in 7:
		world.fx.add(p + s * randf_range(-0.5, 0.5), d * randf_range(3.0, 9.0) + Vector3(randf_range(-1, 1), randf_range(0.5, 3.0), randf_range(-1, 1)), randf_range(0.04, 0.09), randf_range(0.2, 0.45), col.lightened(randf() * 0.6), -6.0, 1.0, 0.0, false)

## 蓄滿了：劍尖亮起一道十字光
func star(p: Vector3, r: float, col: Color) -> void:
	_mark({"k": "star", "t": 0.0, "T": 0.34, "p": p + gm.cam.z * 0.3, "r": r, "col": col})
	for i in 10:
		var a := randf() * TAU
		world.fx.add(p, (gm.cam.x * cos(a) + gm.cam.y * sin(a)) * randf_range(1.5, 4.5), randf_range(0.04, 0.08), randf_range(0.2, 0.4), col.lightened(randf() * 0.7), -2.0, 2.0, 0.0, false)

func glint(p: Vector3, r: float, col: Color = EL.moon[0]) -> void:
	var s := Vector3(randf_range(-1, 1), randf_range(-0.7, 0.7), randf_range(-1, 1)).normalized() * r
	_mark({"k": "line", "t": 0.0, "T": 0.18, "a": p - s, "b": p + s, "w": 0.06, "col": col})

func spray(c: Vector3, n: int, v: float, col: Array, grav: float = -6.0) -> void:
	if col == EL.moon:
		for i in n:
			var a := randf() * TAU
			world.fx.flare.spark(c, Vector3(cos(a) * randf_range(0.4, 1.4), randf_range(0.3, 1.3), sin(a) * randf_range(0.4, 1.4)) * v, randf_range(0.25, 0.6), 0.024, Reap.GLOW.lightened(randf() * 0.7), grav * 1.5)
		return
	for i in n:
		var a := randf() * TAU
		world.fx.add(c, Vector3(cos(a) * randf_range(0.2, 1.0) * v, randf_range(0.2, 1.0) * v, sin(a) * randf_range(0.2, 1.0) * v), randf_range(0.07, 0.20), randf_range(0.25, 0.6), col[0].lerp(col[1], randf()), grav, 1.5)

func boom(by, c: Dictionary, p: Vector3, h: Dictionary) -> void:
	var col := el(h, "gold")
	if h.get("el", "") == "earth" and c.tags.has("star"):
		var deep: float = relics.crater(by, c, Vector2(p.x, p.z), h.r)
		if deep > 1.0:
			h = h.merged({"dmg": h.dmg * deep}, true)
	if h.get("el", "") == "fire":
		knives.kindle(Vector2(p.x, p.z), h.r)
		bows.blast(by, Vector2(p.x, p.z), h.r, h.get("rigged", 1.0))
		world.fx.flare.explode(p, h.r)
	else:
		world.fx.shock(p, h.r, vec(col[0]))
		if h.get("el", "") == "gold":
			world.fx.smoke(p, Vector3.UP, 6)
		spray(p + Vector3(0, 0.3, 0), 18, 4.0, col)
	by.quake(0.25 + 0.12 * h.r)
	Sfx.at(Tones.of(Tones.el(by, h), "burst", "fire_burst"), p, 0.9, -3.0)
	for e in world.enemies:
		if e.alive() and e.pos.distance_to(Vector2(p.x, p.z)) < h.r + e.radius and absf(e.y - p.y) < 3.0:
			by.hurt(e, h, (e.pos - Vector2(p.x, p.z)).normalized(), c, true)

# ---------- 岩石模型 ----------
func _rock(kind: String, tint: Vector3 = Vector3.ONE) -> Dictionary:
	var best = null
	for r in _rocks:
		if r.kind == kind and r.t < 0.0:
			best = r
	if best == null and _rocks.size() >= ROCKS:      # 滿了：先把閒著的別種石頭換掉，不然會去搶還立著的牆
		for i in _rocks.size():
			if _rocks[i].t < 0.0:
				_rocks[i].n.queue_free()
				_rocks[i].n = _ghost      # 可能還有人記著它
				_rocks.remove_at(i)
				break
	if best == null and _rocks.size() >= ROCKS:
		var at := -1
		for i in _rocks.size():
			if _rocks[i].kind == kind and (at < 0 or _rocks[i].t > _rocks[at].t):
				at = i
		if at >= 0:      # 搶最舊的那塊
			best = _rocks[at].duplicate()
			_rocks[at].n = _ghost
			_rocks[at] = best
	if best == null:
		var n := Node3D.new()
		var mats := ModelLib.make_mats()
		ModelLib.add_part(n, kind, mats)
		add_child(n)
		best = {"n": n, "kind": kind, "mats": mats}
		_rocks.append(best)
	best.t = 0.0
	best.n.visible = true
	best.mats[0].set_shader_parameter("tint", tint)
	return best

## 太靠近鏡頭：大石頭放在這裡會整個擋住畫面
func _by_cam(p: Vector2) -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam != null and p.distance_to(Vector2(cam.global_position.x, cam.global_position.z)) < 4.5

func _free_rock(r) -> void:
	if r != null:
		r.t = -1.0
		r.n.visible = false

# ---------- 每格 ----------
func step(dt: float) -> void:
	gm.cam = world.fx.cam_basis
	gm.begin()
	for m in [sm, bm, pm]:
		m.begin()
	for k in KINDS:
		for o in _l[k]:
			o.t += dt
	for r in _rocks:
		if r.t >= 0.0:
			r.t += dt
			world.light_actor([r.mats[0]], Vector2(r.n.position.x, r.n.position.z))
			if r.t > 12.0:
				_free_rock(r)
	reaps.step(dt)
	rakes.step(dt)
	rubble.step(dt)
	wakes.step(dt)
	slabs.step(dt)
	hurls.step(dt)
	lunges.step(dt)
	gusts.step(dt)
	fates.step(dt)
	spells.step(dt)
	relics.step(dt)
	spears.step(dt)
	knives.step(dt)
	bows.step(dt)
	grapples.step(dt)
	_hung(dt)
	_plates(dt)
	_waves(dt)
	_gales(dt)
	_shots(dt)
	_traps()
	_rains(dt)
	_falls()
	_spikes()
	_pillars(dt)
	_fields(dt)
	_walls(dt)
	_orbits(dt)
	_moons(dt)
	_shades()
	_rends(dt)
	_strikes()
	_rings()
	_marks()
	_charges()
	_step_gust(dt)
	_step_moon(dt)
	_signs()
	gm.commit()
	sm.commit()
	bm.commit()
	pm.commit()
	rush = maxf(0.0, rush - dt * 8.0)
	var me = world.players[0]
	gloom = move_toward(gloom, me.gloom if me.get("art") else 0.0, dt * 3.4)
	_dark.visible = gloom > 0.01
	_dark_m.set_shader_parameter("k", gloom)

## 把敵人往 to 帶一步。變慢的敵人每一格會被拉回原位，連原位一起帶走才推得動；定住的不動
func _drag(e, to: Vector2) -> void:
	if world.ails.has(e, "root"):
		return
	var was: Vector2 = e.pos
	e.shift(to)
	var s: Dictionary = world.ails.of.get(e, {})
	if s.has("pos"):
		s.pos += e.pos - was

func _hurt(o: Dictionary, e, d: Vector2, h: Dictionary = o.h, ranged: bool = true, soft: bool = false) -> void:
	o.by.hurt(e, h, d, o.c, ranged, soft)

func _waves(dt: float) -> void:
	var l: Array = _l.wave
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		if o.t < 0.0:      # 影子還沒出發
			continue
		var h: Dictionary = o.h
		var life: float = h.life
		var v: float = h.v
		if o.t > life:
			if h.has("boom"):
				boom(o.by, o.c, o.p, h.boom)
			l.remove_at(i)
			continue
		var d: Vector2 = o.d
		o.p += Vector3(d.x, 0, d.y) * v * dt
		if h.has("gap"):
			o.cut = o.get("cut", h.gap) - dt
			if o.cut <= 0.0:
				o.cut = h.gap
				o.hit.clear()
		var g := Forest.height(o.p.x, o.p.z)
		o.p.y = maxf(o.p.y, g + 0.75) if g < o.p.y + 0.4 else o.p.y
		if g > o.p.y + 0.3 or world.forest.blocked(Vector2(o.p.x, o.p.z), o.p.y):
			world.fx.sparks(o.p, 8)
			if h.has("boom"):
				boom(o.by, o.c, o.p, h.boom)
			l.remove_at(i)
			continue
		if h.has("drop"):      # 沿路留下一段一段的地面區域
			o.drop -= dt
			if o.drop <= 0.0:
				o.drop = h.drop.get("gap", 0.09)
				field(o.by, o.c, Vector2(o.p.x, o.p.z), h.drop)
		var side := Vector2(-d.y, d.x)
		var hw: float = h.size * absf(cos(h.get("roll", 0.0))) * 0.95 + 0.3
		for e in world.enemies:
			if not e.alive() or absf(e.y + e.hover + e.height * 0.5 - o.p.y) > h.get("high", h.size * 0.6 + 1.1):
				continue
			var q: Vector2 = e.pos - Vector2(o.p.x, o.p.z)
			if absf(q.dot(d)) >= 0.6 + e.radius or absf(q.dot(side)) >= hw + e.radius:
				continue
			if not o.hit.has(e):
				o.hit.append(e)
				if not o.met.has(e):
					o.met.append(e)
					if not o.get("dim", false):      # 影子不再多回一次
						o.by.mp = minf(100.0, o.by.mp + o.by.perk("wavemp"))
				var more: float = o.by.perk("pierce") * mini(o.met.size() - 1, 3 + int(o.by.perk("piercen")))      # 穿月：愈穿愈痛
				_hurt(o, e, d, h if more <= 0.0 else h.merged({"dmg": h.dmg * (1.0 + more / 100.0)}, true), true, h.has("gap"))
				if h.has("stop") and not o.by.remote and o.hit.size() == 1:      # 大招打中的那一瞬間整個畫面頓住
					world.hitstop(h.stop)
				if h.has("boom") and h.get("pop", false):
					boom(o.by, o.c, o.p, h.boom)
		var a := clampf((life - o.t) / 0.14, 0.0, 1.0) * clampf(o.t / 0.04 + 0.3, 0.0, 1.0)
		var col := el(h)
		var f := Vector3(d.x, 0, d.y)
		if o.has("dim"):
			col = [col[0].darkened(0.28), col[0]]
			a *= 0.8
		if h.get("tide", false):
			_tide(o, h, a, col)
		else:
			Flare.flying(pm, world.fx, o, h, a, dt)

## 繞著身體轉的一片月刃：立著、微微往外倒，後面拖一道弧光。c 圓心、an 轉到哪、r 離多遠、s 刃多大
func _sickle(c: Vector3, an: float, r: float, s: float, a: float, col: Array) -> void:
	for i in 15:
		var x := i / 14.0      # 0 尾、1 頭
		var q := an - (1.0 - x) * 1.7
		var out := Vector3(cos(q), 0, sin(q))
		var h := s * 0.75 * pow(x, 0.7) * minf(1.0, (1.0 - x) * 7.0)
		pm.rung(c + out * r * 0.92 - Vector3(0, h * 0.6, 0), c + out * (r + h * 0.35) + Vector3(0, h, 0), x * r * 2.0 + r, Vector2(minf(x * 1.6, (1.0 - x) * 7.0), 8.03), Color(tone(col[0]), 0.35 + 0.65 * clampf(a, 0.0, 1.0)), i > 0)

## 殘輪：砍中人就多一輪月刃跟著自己轉
func _moons(dt: float) -> void:
	for p in world.players:
		var l = p.get("moons")
		if l == null or l.is_empty() or not p.alive():
			continue
		var c: Vector3 = p.ground() + Vector3(0, 0.85, 0)
		for k in l.size():
			_sickle(c, world.time * MOONS.v + k * TAU / 3.0, MOONS.r, MOONS.size, smoothstep(0.0, 0.3, l[k]), EL.moon)
		if p.remote:
			continue
		p.moon_cut -= dt
		if p.moon_cut > 0.0:
			continue
		p.moon_cut = MOONS.gap
		for e in world.enemies:
			if e.alive() and e.pos.distance_to(p.pos) < MOONS.r + 0.5 + e.radius and absf(e.y + e.hover - p.y) < 2.4:
				p.hurt(e, {"dmg": MOONS.dmg * l.size() * p.perk("moons") / 100.0, "el": "moon"}, (e.pos - p.pos).normalized(), p.moonlight(["moon", "spin"]), true, true)

## 一整面往前推的水牆：頂端往前捲，腳下是白沫
func _tide(o: Dictionary, h: Dictionary, a: float, col: Array) -> void:
	var f := Vector3(o.d.x, 0, o.d.y)
	var s := Vector3(-o.d.y, 0, o.d.x)
	var n := int(h.size * 3.0)
	var last := Vector3.ZERO
	for k in n + 1:
		var u := k * 2.0 / n - 1.0
		var q: Vector3 = o.p + s * u * h.size - f * u * u * 0.9
		q.y = Forest.height(q.x, q.z) + 0.05
		var tall: float = h.get("tall", 2.3) * (1.0 - 0.45 * u * u) * (0.9 + 0.12 * sin(o.t * 13.0 + k * 1.3))
		var top := q + Vector3(0, tall, 0) - f * 0.2
		gm.tongue(q - f * 0.5, top, 0.46, col[0], col[0].lerp(col[1], 0.4), 0.85 * a)
		gm.tongue(top - Vector3(0, 0.25, 0), top + f * 0.75 - Vector3(0, 0.15, 0), 0.20, col[1], col[1], a)
		if k > 0:
			gm.flat(last, q + f * 0.35 + Vector3(0, 0.05, 0), 0.30, col[1], 0.9 * a)
		last = q + f * 0.35 + Vector3(0, 0.05, 0)
	for k in 3:
		var u := randf_range(-1.0, 1.0)
		world.fx.add(o.p + s * u * h.size + Vector3(0, randf_range(0.2, 1.8), 0), f * randf_range(2.0, 6.0) + Vector3(0, randf_range(1.0, 3.5), 0), randf_range(0.06, 0.16), randf_range(0.3, 0.6), col[1], -9.0, 0.6)

func _gales(dt: float) -> void:
	var l: Array = _l.gale
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		var h: Dictionary = o.h
		if o.t > h.T:
			if h.has("boom"):
				boom(o.by, o.c, Forest.ground(o.p.x, o.p.y), h.boom)
			l.remove_at(i)
			continue
		if h.get("hunt", false):
			var e = _prey(o)
			if e != null and e.pos.distance_to(o.p) > 0.4:
				o.d = o.d.slerp((e.pos - o.p).normalized(), 1.0 - exp(-3.0 * dt)).normalized()
		o.p = world.walk(o.p, o.p + o.d * h.v * dt, Forest.height(o.p.x, o.p.y), 0.4)[0]
		o.tick -= dt
		var hit: bool = o.tick <= 0.0
		if hit:
			o.tick = h.get("gap", 0.28)
			var wind: String = {"fire": "fire_shot", "dark": "dark"}.get(h.get("el", ""), "gust")
			if Tones.keen(o.by):      # 刀捲起來的旋風：每一圈是刀在割，風聲隔一秒多才補一次
				Sfx.at("swing", Vector3(o.p.x, 0, o.p.y), 0.55, -6.0)
				if fmod(o.t, 1.1) < o.tick:
					Sfx.at(wind, Vector3(o.p.x, 0, o.p.y), 1.2, -10.0)
			else:
				Sfx.at(wind, Vector3(o.p.x, 0, o.p.y), 1.2, -8.0)
		for e in world.enemies:
			var v: Vector2 = o.p - e.pos
			if not e.alive() or v.length() > h.r + 1.2 + e.radius:
				continue
			if not e.boss and not e.ghost and v.length() > 0.3:
				_drag(e, e.pos + v.normalized() * h.get("pull", 3.6) * dt)
			if hit and h.get("dmg", 0) > 0 and v.length() < h.r + e.radius:
				_hurt(o, e, o.d, h, true, true)
			if h.get("pop", false) and v.length() < 0.7 + e.radius:      # 碰到第一隻就炸
				o.t = h.T + 1.0
		var g := Forest.height(o.p.x, o.p.y)
		var a := clampf(o.t / 0.25, 0.0, 1.0) * clampf((h.T - o.t) / 0.4, 0.0, 1.0)
		var col := el(h)
		if h.has("drop"):      # 經過的地方留下一塊一塊的地面區域
			o.drop = o.get("drop", 0.0) - dt
			if o.drop <= 0.0:
				o.drop = h.drop.get("gap", 0.3)
				field(o.by, o.c, o.p, h.drop)
		if h.get("snake", false):
			_snake(o, g, a, col)
			continue
		if h.get("what", "") == "well":
			relics.ball(Vector3(o.p.x, g + 1.1, o.p.y), h.get("ball", 0.42) * a, o.t, a, h.r)
			continue
		_twister(Vector3(o.p.x, g, o.p.y), h.r, h.get("tall", 1.0), o.t, a, col)
		if randf() < dt * 30.0:
			var an := randf() * TAU
			world.fx.add(Vector3(o.p.x + cos(an) * h.r * 0.6, g + 0.1, o.p.y + sin(an) * h.r * 0.6), Vector3(-sin(an) * 3.0, randf_range(2.0, 4.5), cos(an) * 3.0), randf_range(0.05, 0.14), randf_range(0.4, 0.8), Fx.LEAF if randf() < 0.4 else col[0], 0.0, 0.6)

## 會自己追人的旋風與火蛇追哪一隻：同一招放出來的別道已經在追的先讓開
func _prey(o: Dictionary):
	var best = null
	var bd := 1e9
	for e in world.enemies:
		var k: float = e.pos.distance_to(o.p)
		if not e.alive() or k > 12.0:
			continue
		if _l.gale.any(func(q): return not is_same(q, o) and is_same(q.c, o.c) and is_same(q.get("prey"), e)):
			k += 20.0
		if k < bd:
			bd = k
			best = e
	o.prey = best
	return best

## 貼著地游的蛇：記住走過的地方，頭昂起來、身體左右擺
func _snake(o: Dictionary, g: float, a: float, col: Array) -> void:
	if not o.has("path"):
		o.path = []
	var side := Vector2(-o.d.y, o.d.x) * sin(o.t * 11.0) * 0.42
	o.path.push_front(Vector3(o.p.x + side.x, g + 0.45 + 0.2 * sin(o.t * 7.0), o.p.y + side.y))
	if o.path.size() > 26:
		o.path.pop_back()
	var head: Vector3 = o.path[0] + Vector3(0, 0.55, 0)
	gm.orb(head, 0.34, col[0], col[1], a)
	gm.tongue(head, head + Vector3(o.d.x * 0.9, 0.35, o.d.y * 0.9), 0.24, col[1], col[0], a)
	for k in range(0, o.path.size(), 2):
		var u: float = k / 26.0
		var q: Vector3 = o.path[k] + Vector3(0, 0.55 * maxf(0.0, 1.0 - u * 5.0), 0)
		gm.orb(q, 0.30 * (1.0 - u * 0.7), col[0], col[1], a * (1.0 - u * 0.5))
		gm.tongue(q, q + Vector3(0, 0.75 * (1.0 - u * 0.6), 0), 0.24 * (1.0 - u * 0.5), col[1], col[0], a * 0.9)
	if randf() < 0.6:
		world.fx.add(o.path.pick_random(), Vector3(0, randf_range(1.0, 2.6), 0), randf_range(0.05, 0.14), 0.5, col[0].lerp(col[1], randf()), 0.6, 0.6)

## 一圈一圈的細風刃，越往上越寬、轉得越慢
func _twister(p: Vector3, r: float, tall: float, t: float, a: float, col: Array) -> void:
	for k in 10:
		var rr: float = (0.30 + k * 0.14) * r / 2.0
		var an: float = t * (11.0 - k * 0.5) + k * 1.15
		var c := p + Vector3(sin(t * 5.0 + k * 0.6) * 0.10, 0.12 + k * 0.26 * tall, cos(t * 4.0 + k * 0.6) * 0.10)
		for m in 3:
			var ff := Vector3(cos(an + m * TAU / 3.0), 0.16, sin(an + m * TAU / 3.0))
			gm.arc(c, ff, Vector3(-ff.z, 0.0, ff.x), rr, (0.050 + 0.008 * k) * tall, 1.0, col[1] if (m + k) % 3 != 1 else col[0], a * (1.35 - k * 0.06), 6)

func _shots(dt: float) -> void:
	var l: Array = _l.shot
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		var h: Dictionary = o.h
		if o.stuck > 0.0:
			o.stuck -= dt
			if o.has("on") and o.on.alive():      # 插在敵人身上，跟著牠走
				o.p = o.on.at() + o.off
				o.x.origin = o.p
			if h.has("pin") and is_same(o.by.get("dart"), o) and o.stuck <= 0.0:
				o.by.dart = null
			if h.has("fetch") and o.by.alive() and o.by.pos.distance_to(Vector2(o.p.x, o.p.z)) < 1.3:      # 走過去撿回來
				o.by.fetch(h.fetch)
				l.remove_at(i)
			elif o.stuck <= 0.0 and h.get("back", false):      # 卡夠久了，自己飛回來
				_home(o)
			elif o.stuck <= 0.0:
				l.remove_at(i)
			continue
		var done := false
		var sp: float = o.v.length()
		if h.has("home") and o.t > 0.06:      # 會轉彎追人
			var e = _chase(o)
			if e != null:
				var to: Vector3 = (e.at() + Vector3(0, e.height * 0.55, 0) - o.p).normalized()
				o.v = o.v.normalized().slerp(to, 1.0 - exp(-h.home * dt)) * sp if o.v.normalized().dot(to) > -0.98 else o.v
		if h.has("fly") and sp * o.t > h.fly:      # 石頭飛到這麼遠就往下掉
			o.g = 90.0
		var home: bool = o.back      # 已經在往回飛
		if home:
			var to: Vector3 = o.by.ground() + Vector3(0, 1.0, 0) - o.p
			o.v = to.normalized() * sp
			if to.length() < 0.9:
				done = true
				Sfx.play("grab", 1.2, -6.0)
				if h.has("catch") and not o.by.remote:      # 接回刀，喘一口氣
					o.by.st = minf(o.by.profile.max_st(), o.by.st + h.catch)
		elif h.get("back", false) and o.t > h.get("life", 0.7):
			if h.has("hang") and knives.spin(o, dt):      # 懸刃：停在盡頭轉一陣子再回來
				_draw_shot(o, 0.0)
				continue
			o.back = true
			o.hit.clear()
			o.left = 99
		var n: int = maxi(1, ceili(sp * dt / 0.4))
		for k in n:
			if done:
				break
			o.v.y -= o.g * dt / n
			o.p += o.v * dt / n
			var p2 := Vector2(o.p.x, o.p.z)
			for e in world.enemies:
				if not e.alive() or o.hit.has(e):
					continue
				var gy: float = e.y + e.hover - 0.1
				if p2.distance_to(e.pos) < e.radius + 0.25 + h.get("wide", 0.0) and o.p.y > gy - h.get("wide", 0.0) and o.p.y < gy + e.height + 0.25 + h.get("wide", 0.0):
					o.hit.append(e)
					if o.proj == "dagger":
						_hurt(o, e, Vector2(o.v.x, o.v.z).normalized(), knives.bite(o, e, home))
						o.by.flicked(e, h, o.c)
						if h.has("peg"):
							knives.peg(o.by, o.c, e, h.peg)
					elif o.proj == "arrow":
						var way := Vector2(o.v.x, o.v.z).normalized()
						_hurt(o, e, way, bows.prick(o.by, o.c, h, e, way, o.hit.size() - 1))
						bows.lodge(o.by, e, o.p, o.v, h)
					else:
						_hurt(o, e, Vector2(o.v.x, o.v.z).normalized())
					if h.has("fuse"):      # 黏瓶
						knives.stick(o, e)
						done = true
						break
					if h.has("hang") and not home:      # 懸刃：碰到人就停在那裡轉
						o.t = 99.0
						done = false
						break
					if h.has("pin") and not home:      # 往回飛的時候不會再卡住
						_pin(o, e)
						break
					if h.has("net"):
						bows.unfurl(o.by, o.c, e.pos, h, e)
					if h.has("field"):
						field(o.by, o.c, e.pos, h.field)
					if h.has("boom"):
						boom(o.by, o.c, o.p, h.boom)
						done = true
					elif o.hop > 0:
						o.hop -= 1
						var nx = _hop(o, e)
						if nx != null:
							o.v = (nx.at() + Vector3(0, nx.height * 0.5, 0) - o.p).normalized() * sp
						elif h.get("back", false):
							o.back = true
						else:
							done = true
					elif o.left > 0:
						o.left -= 1
						if o.proj == "arrow":      # 穿過去之後貼平飛，不然瞄準矮的敵人，射過兩三隻就插進土裡
							o.v.y = maxf(o.v.y, -0.5)
					elif h.get("back", false):
						o.back = true
					else:
						done = true
					if o.proj not in SOLID:
						spray(o.p, 6, 2.5, el(h))
					break
			if done or o.back != home:
				break
			if not home and (o.p.y < Forest.height(o.p.x, o.p.z) + 0.03 or world.forest.blocked(p2, o.p.y)):
				if h.has("fuse"):
					knives.stick(o, null)
					done = true
					break
				if h.get("back", false) and o.proj == "dagger" and not world.forest.blocked(p2, o.p.y + 0.6):      # 迴刃擦到地，貼著地繼續飛，不會插進土裡
					o.p.y = Forest.height(o.p.x, o.p.z) + 0.5
					o.v.y = 0.0
					continue
				if h.has("hang") and not o.has("hung"):      # 撞到東西就停在那裡轉
					o.p.y = maxf(o.p.y, Forest.height(o.p.x, o.p.z) + 0.6)
					o.t = 99.0
					break
				if h.has("field"):
					field(o.by, o.c, p2, h.field)
				if h.has("net") and o.c.tags.has("trap"):      # 獵網落在地上也會張開
					bows.unfurl(o.by, o.c, p2, h)
					done = true
				elif h.has("boom"):
					boom(o.by, o.c, o.p, h.boom)
					done = true
				elif h.get("back", false):
					o.back = true
				elif o.proj not in SOLID:
					spray(o.p, 8, 2.5, el(h))
					done = true
				elif h.has("pin"):
					_pin(o, null)
				else:
					o.stuck = 5.0
					Sfx.at("arrow_hit", o.p, 0.9, -6.0)
				break
		_draw_shot(o, dt)
		if h.has("fetch") and (done or o.t > 1.2) and o.stuck <= 0.0:      # 刀鞘掉在地上，等人來撿
			_lay(o)
		elif done or not h.has("hang") and o.t > h.get("life", 3.0) + 2.0 or not h.get("back", false) and o.t > 3.0 or o.t > 110.0:
			l.remove_at(i)
	_draw_packs()

## 短劍插住了：插在敵人身上就跟著牠走。buffs.dart 還在的時候，再按一次就衝過去拔
func _pin(o: Dictionary, e) -> void:
	o.stuck = o.h.T
	if e != null:
		o.on = e
		o.off = o.p - e.at()
	if not o.by.remote:
		o.by.dart = o
		o.by.buffs[o.h.get("pinned", "dart")] = o.h.T
	Sfx.at("arrow_hit", o.p, 1.1, -3.0)

## 丟出去的刀鞘彈開，平躺在旁邊的地上
func _lay(o: Dictionary) -> void:
	var p := Vector2(o.p.x, o.p.z)
	p = world.walk(p, p - Vector2(o.v.x, o.v.z).normalized().rotated(randf_range(-0.9, 0.9)) * 0.9, Forest.height(p.x, p.y), 0.2)[0]
	o.p = Forest.ground(p.x, p.y) + Vector3(0, 0.06, 0)
	o.stuck = o.h.T
	o.x = Transform3D(Basis(Vector3.UP, randf() * TAU), o.p)
	Sfx.at("tick", o.p, 0.6)

## 這一格在 x 多畫一個有模型的東西（插在地上的槍）
func put(kind: String, x: Transform3D) -> void:
	_more.get_or_add(kind, []).append(x)

## 有形體的飛行物，同一種一次畫完：射一把和插了滿地，都只畫本體與外框兩次
func _draw_packs() -> void:
	var at := {}
	for o in _l.shot:
		if o.proj in SOLID:
			at.get_or_add(o.proj, []).append(o.x)
	if not _round.is_empty():      # 繞著人轉的石頭也用同一批模型
		at.get_or_add("rock", []).append_array(_round)
		_round.clear()
	for k in _more:
		at.get_or_add(k, []).append_array(_more[k])
	_more.clear()
	for k in at:
		if not _packs.has(k):
			_packs[k] = _new_pack(k)
	for k in _packs:
		var q: Dictionary = _packs[k]
		var l: Array = at.get(k, [])
		q.n[0].visible = not l.is_empty()
		q.n[1].visible = not l.is_empty()
		if l.is_empty():
			continue
		if q.mm.instance_count < l.size():
			q.mm.instance_count = maxi(l.size(), q.mm.instance_count * 2)
		q.mm.visible_instance_count = l.size()
		var box := AABB(l[0].origin, Vector3.ZERO)
		for i in l.size():
			q.mm.set_instance_transform(i, l[i])
			box = box.expand(l[i].origin)
		for n in q.n:
			n.custom_aabb = box.grow(3.0 if k == "spear" else 1.5)
		world.light_actor([q.mats[0]], Vector2(l[-1].origin.x, l[-1].origin.z))

func _new_pack(kind: String) -> Dictionary:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ModelLib.mesh(kind)
	mm.instance_count = 16
	var mats := ModelLib.make_mats()
	var l: Array = []
	for m in mats:
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = m
		add_child(n)
		l.append(n)
	l[1].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return {"mm": mm, "n": l, "mats": mats}

func _chase(o: Dictionary):
	if o.h.has("prey"):      # 釘住的那一隻
		return o.h.prey if o.h.prey.alive() and not o.hit.has(o.h.prey) else null
	var best = null
	var bd := 12.0
	var f := Vector2(o.v.x, o.v.z).normalized()
	for e in world.enemies:
		if not e.alive() or o.hit.has(e):
			continue
		var v: Vector2 = e.pos - Vector2(o.p.x, o.p.z)
		if v.length() < bd and v.normalized().dot(f) > 0.3:
			bd = v.length()
			best = e
	return best

## 彈到下一個沒打過的敵人
func _hop(o: Dictionary, from):
	var best = null
	var bd := 7.5
	for e in world.enemies:
		if e.alive() and not o.hit.has(e) and e.pos.distance_to(from.pos) < bd:
			bd = e.pos.distance_to(from.pos)
			best = e
	return best

func _draw_shot(o: Dictionary, dt: float) -> void:
	var h: Dictionary = o.h
	var col := el(h, "steel")
	var s: float = h.get("size", 1.0)
	if o.proj in SOLID:
		var b := Basis.from_euler(Vector3(0, o.t * 22.0, PI / 2.0))      # 盾：平著轉
		if o.proj != "shield":
			var f: Vector3 = -o.v.normalized() if o.v.length() > 0.1 else Vector3.FORWARD      # 模型的尖端朝 +z
			b = Basis.looking_at(f, Vector3.UP if absf(f.y) < 0.999 else Vector3.RIGHT) * Basis(Vector3.RIGHT, o.t * {"dagger": 26.0, "rock": 7.0, "h_saya": 22.0}.get(o.proj, 0.0))
		o.x = Transform3D(b.scaled(Vector3.ONE * s), o.p)
	else:
		var r := 0.17 * s
		match o.proj:
			"fireball":
				world.fx.flare.fireball(o, r)
				return
			"flask":      # 一瓶火藥（或油）：陶瓶，瓶口的火引一閃一閃
				gm.orb(o.p, 0.15, Color(0.34, 0.20, 0.10), Color(0.62, 0.40, 0.22), 1.0)
				gm.orb(o.p + Vector3(0, 0.18, 0), 0.05 + 0.02 * sin(o.t * 40.0), EL.fire[0], EL.fire[1], 1.0)
			"water", "air", "needle":      # 細長的矛
				var f: Vector3 = o.v.normalized()
				var ln := (0.75 if o.proj != "needle" else 0.42) * s
				gm.spindle(o.p - f * ln, o.p + f * ln, 0.15 * s if o.proj != "needle" else 0.06 * s, col[0], 1.0)
				gm.spindle(o.p - f * ln * 0.7, o.p + f * ln * 0.9, 0.07 * s if o.proj != "needle" else 0.03 * s, col[1], 1.2)
				if o.proj == "water" and randf() < dt * 40.0:
					world.fx.add(o.p, -o.v * 0.05, 0.08, 0.35, col[1], -5.0, 1.0)
			_:
				gm.orb(o.p, r, col[0], col[1], 1.0)
	o.tail.push_front(o.p)
	if o.tail.size() > 6:
		o.tail.pop_back()
	var w := (0.05 if h.has("el") else 0.018) * s
	for k in o.tail.size() - 1:
		gm.line(o.tail[k], o.tail[k + 1], w * (1.0 - k / 6.0), col[0] if h.has("el") else col[1], 0.9 - k * 0.16)

func _traps() -> void:
	var l: Array = _l.trap
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		var h: Dictionary = o.h
		var hit := false
		var g := Forest.ground(o.p.x, o.p.y)
		if h.get("what", "rope") == "rope":
			var s: Vector2 = Vector2(-o.d.y, o.d.x) * h.r
			var a := Forest.ground(o.p.x - s.x, o.p.y - s.y)
			var b := Forest.ground(o.p.x + s.x, o.p.y + s.y)
			for q in [a, b]:
				gm.line(q, q + Vector3(0, 0.45, 0), 0.05, Color(0.62, 0.46, 0.28), 1.0)
			gm.line(a + Vector3(0, 0.32, 0), b + Vector3(0, 0.32, 0), 0.022, Color(0.95, 0.86, 0.62), 1.0)
			for e in world.enemies:
				if e.alive() and not e.flying and absf(e.y - g.y) < 1.5 and not e in o.get("done", []) and Geometry2D.get_closest_point_to_segment(e.pos, o.p - s, o.p + s).distance_to(e.pos) < e.radius + 0.3:
					hit = true
					o.get_or_add("done", []).append(e)
					_hurt(o, e, -o.d, h, false)
					knives.tripped(o.by, e, o)
					world.say(e.at() + Vector3(0, e.height + 0.8, 0), h.get("cry", "絆倒"), "y")
			if hit and h.get("uses", 1) > o.get("used", 0) + 1:      # 還綁得住，可以再絆下一批
				o.used = o.get("used", 0) + 1
				hit = false
		else:      # 捕獸夾：張開的兩排鐵齒，踩到就合起來
			hit = bows.jaw(o, g)
		if hit or o.t > h.get("T", 25.0):
			world.fx.dust(o.p.x, o.p.y, 8, 0.5)
			l.remove_at(i)
	l = _l.mine
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		var c := Forest.ground(o.p.x, o.p.y) + Vector3(0, 0.12, 0)
		var k: float = o.t / o.fuse
		var on := fmod(o.t * lerpf(4.0, 12.0, k), 1.0) < 0.5
		gm.disc(c, 0.26, Color(1.0, 0.45, 0.2) if on else Color(0.5, 0.36, 0.24), 1.0)
		if o.t >= o.fuse:
			boom(o.by, o.c, c, o.h)
			l.remove_at(i)

func _rains(dt: float) -> void:
	var l: Array = _l.rain
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		var h: Dictionary = o.h
		var gap: float = h.T / maxf(1.0, o.all)
		if h.get("at", "") == "self":
			o.p = o.by.pos
		while o.t >= o.next and o.left > 0:
			o.next += gap
			o.left -= 1
			var near: Array = world.enemies.filter(func(e): return e.alive() and e.pos.distance_to(o.p) < h.r)
			var at: Vector2 = o.p + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * h.r
			if o.all == 1:
				at = o.p
			elif not near.is_empty() and randf() < h.get("aim", 0.8):
				at = near.pick_random().pos + Vector2.from_angle(randf() * TAU) * randf() * 0.6
			fall(o.by, o.c, at, h)
			for k in int(h.get("more", 0)):
				fall(o.by, o.c, o.p + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * h.r * 0.8, h, true)
		if o.left <= 0:
			l.remove_at(i)

func _falls() -> void:
	var l: Array = _l.fall
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		if o.t < 0.0:
			if o.h.has("warn") and o.h.has("wait"):
				_omen(o)
			continue
		var h: Dictionary = o.h
		var what: String = h.get("what", "moon")
		var s: float = o.s
		var secs: float = h.get("down", 0.16 if what in ["moon", "arrow", "blade"] else 0.34)
		var col := el(h)
		var g: Vector3 = o.g
		var u := clampf(o.t / secs, 0.0, 1.0)
		var lean := 0.23 if what in ["moon", "arrow", "blade"] else (1.5 if what == "meteor" else 0.55)
		var high := 7.0 + 3.0 * s
		var top := g + Vector3(cos(o.a) * high * lean, high, sin(o.a) * high * lean)
		if h.has("warn"):      # 先在地上畫圈，大招才看得出會落在哪裡
			gm.hoop(_pts(o.p, h.warn, 20), g, 0.10, col[0], 0.9 * u if not h.has("wait") else 1.0)
			if h.get("shadow", false):
				_omen(o)
		if u < 1.0:
			var c := top.lerp(g, lerpf(u, u * u, 0.4) if what == "meteor" or s > 3.0 else u * u)      # 大的掉慢一點才看得清楚
			var f := (g - top).normalized()
			match what:
				"moon":
					var side: Vector3 = gm.face(f)      # 正面朝著鏡頭
					Flare.blade(pm, c, f, side, f.cross(side), 0.85 * s, 0.50 * s, 0.0, 1.25, tone(col[0]), 1.0, -1.0, 1.0, 10, o.a)
					for q in 7:      # 尾巴：中間長、兩側短而淡
						var x := (q - 3) / 3.0
						var k := 1.0 - x * x
						var top2 := c + side * x * 0.62 * s - f * 0.1 * s
						pm.rung(top2, top2 - side * x * 0.35 * s - f * minf(2.4 * s, 4.0) * (0.35 + 0.65 * k), x * 0.8 * s + o.a, Vector2(k, 9.03), Color(tone(col[0]), 0.7), q > 0)
				"arrow", "blade":
					var w := 0.05 if what == "arrow" else 0.16
					gm.spindle(c - f * 1.6 * s, c, w * s, col[0], 1.0)
					gm.spindle(c - f * 1.2 * s, c, w * 0.5 * s, col[1], 1.1)
				"rock":
					if o.rock == null and not o.near:
						o.rock = _rock("rock")
					if o.rock != null:
						o.rock.n.position = c
						o.rock.n.scale = Vector3.ONE * 1.5 * s
						o.rock.n.rotation = Vector3(o.t * 5.0, o.a, 0)
				"meteor":      # 燒著的大石頭，後面拖著火
					if o.rock == null:
						o.rock = _rock("rock", Vector3(1.9, 0.85, 0.45))
					o.rock.n.position = c
					o.rock.n.scale = Vector3.ONE * 1.1 * s
					o.rock.n.rotation = Vector3(o.t * 5.0, o.a, 0)
					for k in 5:
						var side: Vector3 = gm.cam.x * sin(k * 1.9 + o.t * 23.0) * 0.34 * s + gm.cam.y * cos(k * 2.3 + o.t * 19.0) * 0.26 * s
						gm.tongue(c + side, c + side * 0.4 - f * (1.5 + 0.35 * k) * s, (0.42 - 0.04 * k) * s, col[1], col[0], 0.9)
					world.fx.add(c - f * s, -f * 2.0, 0.24 * s, 0.6, col[0].lerp(col[1], randf()), 0.0, 1.0)
				"star":      # 四角的亮點拖著長尾巴
					gm.spindle(c - f * 3.4 * s, c, 0.17 * s, col[0], 0.9)
					gm.spindle(c - f * 2.2 * s, c, 0.08 * s, col[1], 1.1)
					var tw := 0.8 + 0.3 * sin(o.t * 40.0 + o.a)
					gm.spindle(c - gm.cam.x * 0.62 * s * tw, c + gm.cam.x * 0.62 * s * tw, 0.10 * s, col[1], 1.0)
					gm.spindle(c - gm.cam.y * 0.85 * s * tw, c + gm.cam.y * 0.85 * s * tw, 0.10 * s, col[1], 1.0)
					gm.orb(c, 0.15 * s, col[0], col[1], 1.0)
				_:
					gm.orb(c, 0.30 * s, col[0], col[1], 1.0)
					gm.tongue(c, c - f * (1.5 + 1.2 * s), 0.34 * s, col[1], col[0], 1.0)
					if randf() < 0.7:
						world.fx.add(c, -f * 2.0, 0.2 * s, 0.4, col[0].lerp(col[1], randf()), 0.0, 1.0)
		elif not o.done:
			o.done = true
			if what != "rock":
				_free_rock(o.rock)
			elif o.rock != null:      # 半截埋進土裡
				o.rock.n.position = g + Vector3(0, 0.15 * s, 0)
			if o.show and what != "moon":      # 陪襯的安靜落地，不然聲音會糊成一片
				world.fx.dust(g.x, g.z, 1, 0.3)
			else:
				_land(o, g, what, s, col)
			var r: float = h.get("hit_r", 1.0)
			var deep: float = relics.crater(o.by, o.c, o.p, r) if not o.show and what == "meteor" else 1.0
			if deep > 1.0:
				h = h.merged({"dmg": h.dmg * deep}, true)
			for e in world.enemies:
				if not o.show and e.alive() and e.pos.distance_to(o.p) < r + e.radius and absf(e.y - g.y) < 3.5 and not (h.has("most") and _shared(o, e, "fall")):
					var way: Vector2 = (e.pos - o.p).normalized() if e.pos.distance_to(o.p) > 0.1 else (o.by.dir if what == "meteor" else Vector2(cos(o.a), sin(o.a)))
					if what == "arrow" and e.pos.distance_to(o.by.pos) > 0.1:      # 箭是從射的人那邊飛過來的
						way = (e.pos - o.by.pos).normalized()
					_hurt(o, e, way, bows.prick(o.by, o.c, h, e, way) if what == "arrow" else h)
					if what == "arrow":
						bows.lodge(o.by, e, g + Vector3(0, e.height, 0), g - top, h)
			if h.has("field") and not o.show:
				field(o.by, o.c, o.p, h.field)
		var rest: float = {"blade": 0.55, "rock": 0.5 + 0.12 * s}.get(what, 0.2)      # 落地後還看得到多久
		if o.t > secs + rest:
			if what == "rock":
				_free_rock(o.rock)
			l.remove_at(i)
		elif u >= 1.0:
			var a: float = 1.0 - (o.t - secs) / rest
			if what == "rock":
				if o.rock != null:
					o.rock.n.position.y = g.y + 0.15 * s - 1.1 * s * smoothstep(0.45, 0.0, a)
			elif what == "blade":      # 插在地上慢慢消失
				gm.spindle(g - Vector3(0, 0.3, 0), g + (top - g).normalized() * 1.9 * s, 0.14 * s, col[0], a)
				gm.spindle(g, g + (top - g).normalized() * 1.6 * s, 0.06 * s, col[1], a * 1.2)
			elif what == "arrow":
				gm.spindle(g, g + Vector3(cos(o.a) * 0.5, 2.4 * a + 0.4, sin(o.a) * 0.5) * maxf(1.0, s), 0.12 * a * s, col[1], a)

## 還沒落下來：地上先有一圈，愈接近收得愈緊。shadow 是整片地先暗下來
func _omen(o: Dictionary) -> void:
	var h: Dictionary = o.h
	var u := clampf(1.0 + o.t / h.wait, 0.0, 1.0)
	var col := el(h)
	if h.get("shadow", false):
		gm.floor_disc(_pts(o.p, h.warn, 28), o.g + Vector3(0, 0.06, 0), Color(0.04, 0.02, 0.05), 0.85 * u, 0.55 * u)
	gm.hoop(_pts(o.p, h.warn, 24), o.g, 0.10, col[0], 0.4 + 0.6 * u)
	gm.hoop(_pts(o.p, h.warn * (1.0 - 0.92 * u) + 0.1, 20), o.g, 0.07, col[1], 0.9)

func _land(o: Dictionary, g: Vector3, what: String, s: float, col: Array) -> void:
	match what:
		"moon":
			var pl: Flare = world.fx.flare
			pl.puff(g + Vector3(0, 0.3, 0) + gm.cam.z * 0.4, Vector3.ZERO, 0.5 * s, 0.9 * s, 0.18, 0.0, 1.0, 3, tone(col[0]))
			for k in 5:
				pl.spark(g + Vector3(0, 0.2, 0), Vector3(randf_range(-3, 3), randf_range(1.5, 5.0), randf_range(-3, 3)), randf_range(0.25, 0.5), 0.022, tone(col[0]).lightened(randf() * 0.7))
			if randf() < 0.35:
				world.fx.shock(g, 1.3, vec(col[0]))
		"arrow":
			if randf() < 0.5:
				world.fx.dust(g.x, g.z, 2, 0.3)
			Sfx.at("arrow_hit", g, 1.0, -8.0)
		"blade":
			world.fx.sparks(g + Vector3(0, 0.3, 0), 3)
			Sfx.at("cut", g, 1.3, -8.0)
		"rock":
			world.fx.shock(g, o.h.get("hit_r", 1.0) * 1.1, vec(EL.earth[0]))
			if not o.near:
				world.fx.dust(g.x, g.z, 6 + int(4 * s), 0.6)
				spray(g + Vector3(0, 0.2, 0), 6, 3.5, EL.earth, -9.0)
			Sfx.at("rock_fall", g, 1.3 - 0.25 * s, -6.0)
			o.by.quake(0.2 + 0.2 * s)
		_:
			world.fx.shock(g, o.h.get("hit_r", 1.0) * 1.1, vec(col[0]))
			spray(g + Vector3(0, 0.3, 0), 8 + int(8 * s), 3.0 + s, col)
			Sfx.at("moon_cut" if o.h.get("el", "") == "moon" else Tones.of(Tones.el(o.by, o.h), "burst", "fire_burst"), g, maxf(0.6, 1.2 - 0.2 * s), minf(-10.0 + 3.0 * s, 2.0))
			o.by.quake(0.12 + 0.22 * s)

func _spikes() -> void:
	var l: Array = _l.spike
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		if o.t < 0.0:
			continue
		var h: Dictionary = o.h
		var stay: float = h.get("T", 0.8)
		var stone: bool = h.get("el", "earth") in ["earth", "ice"]
		var col := el(h, "earth")
		if not o.done:
			o.done = true
			if stone:
				o.rock = _rock("spike", Vector3(0.75, 1.1, 1.6) if h.get("el", "") == "ice" else Vector3.ONE)
				o.rock.n.position = o.g
				o.rock.n.rotation = Vector3(randf_range(-0.22, 0.22), o.a, randf_range(-0.22, 0.22))
				if o.out != Vector2.ZERO:
					o.rock.n.basis = Basis(Vector3(o.out.y, 0, -o.out.x), randf_range(0.45, 0.7)) * Basis(Vector3.UP, o.a)
			world.fx.dust(o.p.x, o.p.y, 4, 0.45)
			spray(o.g + Vector3(0, 0.2, 0), 4, 3.0, col, -8.0)
			Sfx.at("ice_form" if h.get("el", "") == "ice" else "rock_rise", o.g, 1.2, -9.0)
			o.by.quake(0.18)
			for e in world.enemies:
				if not h.get("show", false) and e.alive() and e.pos.distance_to(o.p) < h.get("hit_r", 0.8) * o.s + e.radius and absf(e.y + e.hover * 0.6 - o.g.y) < 2.4 and not _shared(o, e):
					_hurt(o, e, (e.pos - o.by.pos).normalized())
		var up: float = smoothstep(0.0, 0.09, o.t) * (1.0 - smoothstep(stay, stay + 0.25, o.t))
		if stone and o.rock != null:
			o.rock.n.scale = Vector3(o.s, maxf(0.05, o.s * up), o.s)
		elif not stone:
			var tilt := Vector3(cos(o.a) * 0.3, 1.0, sin(o.a) * 0.3)
			gm.spindle(o.g - Vector3(0, 0.4, 0), o.g + tilt * 2.3 * o.s * up, 0.26 * o.s, col[0], up)
			gm.spindle(o.g - Vector3(0, 0.2, 0), o.g + tilt * 1.9 * o.s * up, 0.11 * o.s, col[1], up)
		if o.t > stay + 0.25:
			_free_rock(o.rock)
			l.remove_at(i)

## 同一招的好幾根地刺、好幾道裂縫，同一個敵人最多吃 most 下
func _shared(o: Dictionary, e, kind: String = "spike") -> bool:
	var ate: Dictionary = o.c.get_or_add("ate", {}).get_or_add(kind, {})
	ate[e] = ate.get(e, 0) + 1
	return ate[e] > o.h.get("most", 3)

func _pillars(dt: float) -> void:
	var l: Array = _l.pillar
	var many := l.size() > 10
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		var h: Dictionary = o.h
		var col := el(h, "fire")
		var warn: float = h.get("warn", 0.35)
		if o.t < 0.0:
			if o.t > -warn:      # 噴出來之前先亮一圈
				gm.hoop(o.pts, o.g, 0.12 * (1.0 + o.t / warn) + 0.04, col[0], 0.9)
			continue
		if not o.on:
			o.on = true
			world.fx.shock(o.g, h.r * 1.25, vec(col[0]))
			o.by.quake(0.35)
			Sfx.at(Tones.of(Tones.el(o.by, h), "burst", "fire_burst"), o.g, 0.9, -4.0)
			spray(o.g + Vector3(0, 0.3, 0), 12, 5.0, col, -3.0)
		if o.t > h.T:
			if h.has("field"):      # 熄了之後，地面還在燒
				field(o.by, o.c, o.p, h.field)
			l.remove_at(i)
			continue
		if h.has("drift"):      # 整道火牆往前推
			o.p += o.d * h.drift * dt
			o.g = Forest.ground(o.p.x, o.p.y)
			o.pts = _pts(o.p, h.r, 18)
		o.tick -= dt
		if o.tick <= 0.0:
			o.tick = h.get("tick", 0.25)
			for e in world.enemies:
				if e.alive() and e.pos.distance_to(o.p) < h.r + e.radius and absf(e.y - o.g.y) < 4.0:
					_hurt(o, e, (e.pos - o.p).normalized(), h, true, not h.get("heavy", false))
		var a := smoothstep(0.0, 0.08, o.t) * (1.0 - smoothstep(h.T - 0.22, h.T, o.t))
		var fat: float = h.r * h.get("slim", 1.0)      # 圍在身邊的光柱畫細一點，才不會把畫面蓋滿；範圍看地上那一圈
		var tall: float = h.get("tall", 4.2) * a
		if h.get("el", "fire") in ["wind", "water"]:
			_twister(o.g, h.r * 1.3, h.get("tall", 4.2) / 2.6, o.t * 1.3, a, col)
			if h.el == "water":
				gm.tongue(o.g, o.g + Vector3(0, tall, 0), h.r * 0.75, col[1], col[0], a)
		else:
			gm.tongue(o.g - Vector3(0, 0.2, 0), o.g + Vector3(0, tall, 0), fat * 0.95, col[1], col[0], 1.1 * a)
			for k in 2 if many else 5:
				var an: float = k * TAU / (2.0 if many else 5.0) + o.t * 6.0
				var q: Vector3 = o.g + Vector3(cos(an), 0, sin(an)) * fat * 0.62
				gm.tongue(q, q + Vector3(cos(an) * 0.2, tall * (0.55 + 0.25 * sin(o.t * 21.0 + k * 2.0)), sin(an) * 0.2), fat * 0.42, col[1], col[0], a)
		gm.hoop(o.pts, o.g, 0.14, col[0], a)
		for k in int(randf() < 0.3) if many else 2:
			var an := randf() * TAU
			world.fx.add(o.g + Vector3(cos(an) * h.r * 0.7, 0.2, sin(an) * h.r * 0.7), Vector3(cos(an) * 0.6, randf_range(3.0, 6.5), sin(an) * 0.6), randf_range(0.08, 0.22), randf_range(0.3, 0.7), col[0].lerp(col[1], randf()), 1.0, 0.8)

func _fields(dt: float) -> void:
	var l: Array = _l.field
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		var h: Dictionary = o.h
		if o.t > h.T:
			if h.has("boom"):
				boom(o.by, o.c, o.g, h.boom)
			l.remove_at(i)
			continue
		if h.get("follow", false) and o.p.distance_to(o.by.pos) > 0.05:
			var mv: Vector2 = o.by.pos - o.p
			o.p = o.by.pos
			o.g = Forest.ground(o.p.x, o.p.y)
			for k in o.pts.size():
				var q: Vector3 = o.pts[k] + Vector3(mv.x, 0, mv.y)
				o.pts[k] = Vector3(q.x, Forest.height(q.x, q.z) + 0.07, q.z)
			for s in o.seed:
				s[0] += Vector3(mv.x, 0, mv.y)
		o.tick -= dt
		var hit: bool = o.tick <= 0.0 and h.has("dmg")
		if o.tick <= 0.0:
			o.tick = h.get("tick", 0.5)
		for e in world.enemies:
			var v: Vector2 = o.p - e.pos
			if not e.alive() or v.length() > h.r + e.radius or absf(e.y - o.g.y) > 2.6 or e.flying and not h.get("air", false):
				continue
			if h.has("pull") and not e.boss and not e.ghost and v.length() > 0.4:
				_drag(e, e.pos + v.normalized() * h.pull * dt)
			var new: bool = h.has("first") and not o.get_or_add("seen", []).has(e)      # 剛踩進來的那一下
			if new:
				o.seen.append(e)
			if hit or new:
				_hurt(o, e, -v.normalized() if v.length() > 0.1 else Vector2.DOWN, h.merged(h.first, true) if new else h, true, true)
			if o.c.tags.has("trap"):
				knives.tripped(o.by, e, o)
		if h.get("bog", false) and not o.by.remote and o.by.pos.distance_to(o.p) < h.r:      # 重壓：自己走進去也一樣走不動
			o.by.bog = 0.15
		if h.has("scald") and not o.by.remote and o.by.alive() and o.by.on_ground and o.by.pos.distance_to(o.p) < h.r and o.tick == h.get("tick", 0.5):      # 自己放的火，自己踩進去也燙
			o.by.scald(h.scald)
		_draw_field(o, dt)

func _draw_field(o: Dictionary, dt: float) -> void:
	var h: Dictionary = o.h
	var col := el(h, "fire")
	var a := smoothstep(0.0, 0.18, o.t) * (1.0 - smoothstep(h.T - 0.35, h.T, o.t))
	var g: Vector3 = o.g + Vector3(0, 0.07, 0)
	if h.get("web", false):      # 網：放射加同心
		for k in range(0, o.pts.size(), 3):
			gm.flat(g, o.pts[k], 0.03, col[1], a)
		gm.hoop(o.pts, g, 0.05, col[1], a)
		return
	if h.has("oil"):      # 一地的油：黑亮黑亮的
		gm.floor_disc(o.pts, g, Knives.MUD[0], 0.55 * a, 0.9 * a)
		for s in o.seed:
			gm.disc(s[0] + Vector3(0, 0.09, 0), 0.10 + 0.10 * s[1], Knives.MUD[1], (0.35 + 0.2 * sin(o.t * 2.0 + s[1] * 20.0)) * a)
		return
	match h.get("el", "fire"):
		"fire":
			gm.floor_disc(o.pts, g, Color(0.55, 0.16, 0.05), 0.15 * a, 0.45 * a)
			for s in o.seed:
				var k := fmod(o.t * 2.2 + s[1], 1.0)
				var tall: float = (0.5 + 0.9 * s[1]) * sin(PI * k) * a
				gm.tongue(s[0], s[0] + Vector3(sin(o.t * 9.0 + s[1] * 40.0) * 0.12, tall, 0), 0.20, col[1], col[0], 1.0)
			if randf() < dt * 14.0:
				var q: Array = o.seed.pick_random()
				world.fx.add(q[0], Vector3(0, randf_range(1.2, 2.6), 0), randf_range(0.05, 0.12), 0.6, col[0].lerp(col[1], randf()), 0.6, 0.6)
		"earth":      # 泥沼
			gm.floor_disc(o.pts, g, Color(0.30, 0.21, 0.13), 0.65 * a, 0.95 * a)
			gm.hoop(o.pts, g, 0.16, Color(0.46, 0.34, 0.21), a)
			for s in o.seed:
				var k := fmod(o.t * 0.9 + s[1], 1.0)
				gm.disc(s[0] + Vector3(0, 0.10, 0), 0.16 * sin(PI * k), Color(0.52, 0.40, 0.26), a)
		"dark":      # 重壓：一圈一圈往裡縮
			gm.floor_disc(o.pts, g, col[0].darkened(0.55), 0.2 * a, 0.75 * a)
			for k in 3:
				var r: float = 1.0 - fmod(o.t * 0.8 + k / 3.0, 1.0)
				var pts := PackedVector3Array()
				for q in o.pts:
					pts.append(g.lerp(q, r))
				gm.hoop(pts, g, 0.09, col[0].lerp(col[1], r), a * (1.0 - r * 0.4))
		"wind", "ice", "water", "moon", "gold", _:
			gm.floor_disc(o.pts, g, col[0], 0.28 * a, 0.02)
			gm.hoop(o.pts, g, 0.10, col[1], a)
			for k in 4:
				var an: float = o.t * 2.4 + k * TAU / 4.0
				var ff := Vector3(cos(an), 0, sin(an))
				gm.arc(g + Vector3(0, 0.25 + 0.2 * k, 0), ff, Vector3(-ff.z, 0, ff.x), h.r * (0.95 - 0.1 * k), 0.05, 0.8, col[0] if k % 2 == 0 else col[1], a * 0.9, 6)

func _walls(dt: float) -> void:
	var l: Array = _l.wall
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		var h: Dictionary = o.h
		var side := Vector2(-o.d.y, o.d.x)
		var n: int = h.get("n", 3)
		var spear: bool = h.get("what", "slab") == "spear"
		if o.rocks.is_empty() and not o.has("up"):
			o.up = true
			for k in n:
				var q: Vector2 = o.p + side * (k - (n - 1) / 2.0) * 0.95
				if spear:
					world.fx.dust(q.x, q.y, 3, 0.4)
					continue
				var r := _rock("slab")
				r.n.position = Forest.ground(q.x, q.y)
				r.n.rotation = Vector3(0, atan2(o.d.x, o.d.y) + randf_range(-0.08, 0.08), 0)
				o.rocks.append(r)
				world.fx.dust(q.x, q.y, 5, 0.5)
			Sfx.at("slam" if spear else "rock_rise", Forest.ground(o.p.x, o.p.y), 0.8)
			o.by.quake(0.35)
		if o.t > h.T:
			for r in o.rocks:
				world.fx.dust(r.n.position.x, r.n.position.z, 5, 0.5)
				_free_rock(r)
			if h.has("boom"):
				boom(o.by, o.c, Forest.ground(o.p.x, o.p.y), h.boom)
			l.remove_at(i)
			continue
		if spear:      # 一排斜插的槍，尖端朝外
			var k1 := smoothstep(0.0, 0.10, o.t) * (1.0 - smoothstep(h.T - 0.3, h.T, o.t))
			for k in n * 2:
				var q: Vector2 = o.p + side * (k - (n * 2 - 1) / 2.0) * 0.5
				var g := Forest.ground(q.x, q.y)
				var tip := g + Vector3(o.d.x, 1.05 + 0.12 * (k % 3), o.d.y) * 1.25 * k1
				if k1 > 0.02:
					spears._draw(tip, (tip - g).normalized())
		if h.has("drift") and not o.has("stop"):      # 整面往前推，碰到陡坡就停
			var on: Vector2 = o.p + o.d * h.drift * dt
			if absf(Forest.height(on.x, on.y) - Forest.height(o.p.x, o.p.y)) > 0.6 or world.forest.blocked(on, Forest.height(on.x, on.y) + 0.5):
				o.stop = true
			else:
				o.p = on
				for k in o.rocks.size():
					var q: Vector2 = o.p + side * (k - (n - 1) / 2.0) * 0.95
					o.rocks[k].n.position = Forest.ground(q.x, q.y)
					if randf() < 14.0 * dt:
						world.fx.dust(q.x, q.y, 2, 0.5)
		var up := smoothstep(0.0, 0.12, o.t) * (1.0 - smoothstep(h.T - 0.3, h.T, o.t))
		for r in o.rocks:
			r.t = 0.0
			r.n.scale = Vector3(1, maxf(0.05, up), 1)
		var a: Vector2 = o.p - side * n * 0.48
		var b: Vector2 = o.p + side * n * 0.48
		for e in world.enemies:
			var q: Vector2 = Geometry2D.get_closest_point_to_segment(e.pos, a, b)
			if not e.alive() or e.flying or absf(e.y - Forest.height(q.x, q.y)) > 2.0:
				continue
			var v: Vector2 = e.pos - q
			if v.length() > e.radius + 0.35:
				continue
			if not o.hit.has(e):
				o.hit.append(e)
				_hurt(o, e, o.d, h.merged({"dmg": h.dmg * o.by.rammed(e)}, true) if spear and o.by is Hero and o.by.perk("impalew") > 0.0 else h, false)
				if e.state == "charge":      # 衝鋒撞牆
					o.by.hurt(e, {"dmg": 40.0, "blunt": true, "stun": 2.6, "heavy": true}, -e.facing(), o.c)
			if not e.boss and not e.ghost:
				_drag(e, q + (v.normalized() if v.length() > 0.05 else o.d) * (e.radius + 0.4))

func _orbits(dt: float) -> void:
	var l: Array = _l.orbit
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		var h: Dictionary = o.h
		var c: Vector3 = o.by.ground() + Vector3(0, 0.95, 0)
		if o.t > h.T or not o.by.alive():
			if h.has("out") and o.by.alive():      # 轉完一起飛出去
				for k in h.get("n", 4):
					var out := Vector2.from_angle(o.t * h.get("v", 5.5) + k * TAU / h.get("n", 4))
					if h.out.has("fan"):      # 不往四周，全部往前面射
						out = o.by.dir.rotated(lerpf(-h.out.fan, h.out.fan, k / maxf(1.0, h.get("n", 4) - 1.0)))
					wave(o.by, o.c, c + Vector3(out.x, 0, out.y) * (h.r - 0.9), out, o.by.hone(h.out, o.c))
				if Tones.keen(o.by):
					Sfx.at("swing", c, 0.6)
				Sfx.at(Tones.of(h.out.get("el", h.get("el", "")), "shot", "wind_cut"), c, 1.0, -8.0 if Tones.keen(o.by) else -2.0)
			if h.has("sling") and o.by.alive():
				relics.sling(o.by, o.c, h.sling, h.get("n", 4), h.r, o.t * h.get("v", 5.5))
			if h.has("boom") and o.by.alive():
				boom(o.by, o.c, o.by.ground(), h.boom)
			l.remove_at(i)
			continue
		o.tick -= dt
		var col := el(h)
		if o.tick <= 0.0 and h.get("dmg", 0) + h.get("knock", 0.0) > 0:
			o.tick = h.get("tick", 0.4)
			for e in world.enemies:
				if e.alive() and e.pos.distance_to(o.by.pos) < h.r + 0.5 + e.radius and absf(e.y + e.hover - o.by.y) < 2.6:
					_hurt(o, e, (e.pos - o.by.pos).normalized(), h, true, true)
		var a := smoothstep(0.0, 0.2, o.t) * (1.0 - smoothstep(h.T - 0.3, h.T, o.t))
		var n: int = h.get("n", 4)
		for k in n:
			var an: float = o.t * h.get("v", 5.5) + k * TAU / n
			if h.has("size"):
				_sickle(c, an, h.r * (0.4 + 0.6 * smoothstep(0.0, 0.3, o.t)), h.size, a, col)
				continue
			var out := Vector3(cos(an), 0, sin(an))
			var go := Vector3(-out.z, 0, out.x)
			var p: Vector3 = c + out * h.r + Vector3(0, 0.22 * sin(o.t * 4.0 + k * 1.9), 0)
			if h.get("what", "blade") == "orb":
				gm.orb(p, 0.17, col[0], col[1], a)
			elif h.get("what", "blade") == "stone":      # 貼著身體的石片
				var q: Vector3 = p + Vector3(0, 0.35 * sin(k * 2.4), 0)
				gm.flat(q - go * 0.2, q + go * 0.2, 0.34, Color(0.36, 0.31, 0.26), a)
				gm.flat(q - go * 0.16 + out * 0.02, q + go * 0.1 + out * 0.02, 0.16, Color(0.56, 0.49, 0.40), a)
			elif h.get("what", "blade") == "boulder":      # 一整塊石頭繞著飛，後面拖著火星
				_round.append(Transform3D(Basis(Vector3.UP, -an) * Basis(Vector3.RIGHT, o.t * 5.0 + k * 1.7).scaled(Vector3.ONE * maxf(0.05, 0.75 * a)), p))
				gm.tongue(p, p - go * 1.3, 0.20, col[0], col[1], a * 0.7)
			elif h.get("what", "blade") == "plate":      # 六片光盾圍成一圈
				var q: Vector3 = c + out * h.r
				var w: Vector3 = go * h.r * 0.46
				for m in [[-w, -0.55, w, -0.55], [w, -0.55, w, 0.55], [w, 0.55, -w, 0.55], [-w, 0.55, -w, -0.55]]:
					gm.line(q + m[0] + Vector3(0, m[1], 0), q + m[2] + Vector3(0, m[3], 0), 0.035, col[1], a)
				gm.quad(q - w - Vector3(0, 0.5, 0), q + w - Vector3(0, 0.5, 0), q + w + Vector3(0, 0.5, 0), q - w + Vector3(0, 0.5, 0), Color(col[0], 0.10 * a), Color(col[0], 0.28 * a))
			elif h.get("what", "blade") == "sword":
				gm.spindle(p - go * 0.75, p + go * 0.75, 0.10, col[0], a)
				gm.spindle(p - go * 0.6, p + go * 0.65, 0.045, col[1], a * 1.2)
			else:
				Flare.blade(pm, p, go, out, Vector3.UP, 0.62, 0.32, 0.03, 1.1, tone(col[0]), a, -1.0, 1.0, 8, k)

func _rends(_dt: float) -> void:
	var l: Array = _l.rend
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		var h: Dictionary = o.h
		var stay: float = h.get("T", 0.9)
		var was: float = o.at
		o.at = minf(h.d, o.t * h.get("v", 26.0))
		var col := el(h, "earth")
		var tip: Vector2 = o.p + o.d * o.at
		if o.at > was:
			world.fx.dust(tip.x, tip.y, 2, 0.5)
			spray(Forest.ground(tip.x, tip.y) + Vector3(0, 0.2, 0), 3, 3.5, col, -7.0)
			o.by.quake(0.22)
		for e in world.enemies:
			if h.get("show", false) or not e.alive() or o.hit.has(e) or o.at <= 0.0:
				continue
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(e.pos, o.p, tip)
			if near.distance_to(e.pos) < h.w + e.radius and absf(e.y - Forest.height(near.x, near.y)) < 2.6:
				o.hit.append(e)
				if not _shared(o, e, "rend"):
					_hurt(o, e, o.d)
		var a: float = 1.0 - smoothstep(stay * 0.5, stay, o.t)
		var n: int = o.pts.size()
		for k in n - 1:
			if k * 0.7 > o.at:
				break
			var p: Vector3 = o.pts[k]
			var q: Vector3 = o.pts[k + 1]
			var w: float = h.w * 0.34 * (1.0 - 0.6 * float(k) / n)
			gm.flat(p, q, w * 1.7, col[0].darkened(0.45), a)
			gm.flat(p + Vector3(0, 0.02, 0), q + Vector3(0, 0.02, 0), w * 0.7, col[1], a)
			if k % 2 == 0:      # 從裂縫噴上來的光
				var b := maxf(0.0, 1.0 - (o.t - k * 0.7 / h.get("v", 26.0)) / 0.4)
				if b > 0.0 and o.t * h.get("v", 26.0) > k * 0.7:
					gm.tongue(p, p + Vector3(0, h.get("tall", 1.7) * b, 0), 0.18 + 0.2 * h.w, col[1], col[0], b)
		if o.t > stay:
			l.remove_at(i)

func _strikes() -> void:
	var l: Array = _l.strike
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		if o.t < 0.0:
			continue
		l.remove_at(i)
		var e = o.e
		if not e.alive():
			continue
		var col := el(o.h, "dark")
		var c: Vector3 = e.at() + Vector3(0, e.height * 0.55, 0)
		var a := randf() * TAU
		var d := Vector2(cos(a), sin(a))
		match o.how:
			"clone":      # 殘影從旁邊穿過去
				var by = o.by
				var p0: Vector3 = by.body.root.position
				by.body.root.position = e.at() - Vector3(d.x, 0, d.y) * (1.2 + e.radius)
				world.fx.after_image(by, col[0])
				by.body.root.position = p0
				slash(c - Vector3(d.x, 0, d.y) * 0.4, d, 1.5, randf_range(-0.7, 0.7), col[0])
				Sfx.at(Tones.swing(by)[0], c, 1.3, -6.0)
			"burst":
				world.fx.shock(e.at(), o.h.get("r", 1.6), vec(col[0]))
				spray(c, 14, 4.0, col, -3.0)
				Sfx.at(Tones.of(Tones.el(o.by, o.h), "burst", "ice_break"), c, 1.1, -6.0)
			"late":      # 傷口慢一拍裂開
				gash(c, Vector3(d.x, randf_range(-0.6, 0.6), d.y), 0.9, col[1])
				Sfx.at("cut", c, 1.3, -8.0)
			_:
				glint(c, 1.3, col[0])
				glint(c, 1.0, col[1])
		_hurt(o, e, d, o.h.merged({"umbra": true, "back": 1.0}) if o.how == "clone" else o.h, false)
		if o.how == "burst" and o.h.has("r"):      # 波及旁邊的只有四成，不然大家身上都有標記時會互相炸好幾次
			var spill: Dictionary = o.h.duplicate()
			spill.dmg *= 0.4
			for e2 in world.enemies:
				if e2 != e and e2.alive() and e2.pos.distance_to(e.pos) < o.h.r + e2.radius:
					_hurt(o, e2, (e2.pos - e.pos).normalized(), spill, false)

func _rings() -> void:
	var l: Array = _l.ring
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		if not o.stay and o.by.art != o.id and o.t < o.T - 0.2:      # 詠唱結束或被打斷
			o.t = o.T - 0.2
		if o.t > o.T:
			l.remove_at(i)
			continue
		var a := smoothstep(0.0, 0.2, o.t) * (1.0 - smoothstep(o.T - 0.2, o.T, o.t))
		if not o.stay:
			o.p = o.by.pos
		var g := Forest.ground(o.p.x, o.p.y) + Vector3(0, 0.07, 0)
		var r: float = o.r * (0.7 + 0.3 * smoothstep(0.0, 0.4, o.t))
		var pts := _pts(o.p, r, 24)
		gm.hoop(pts, g, 0.07, o.col[1], a)
		var inner := PackedVector3Array()
		for q in pts:
			inner.append(g.lerp(q, 0.72))
		gm.hoop(inner, g, 0.045, o.col[0], a)
		for k in 2:      # 兩個反向轉的三角形
			for m in 3:
				var a0: float = o.t * (1.3 if k == 0 else -1.3) + m * TAU / 3.0 + k * 0.5
				var a1 := a0 + TAU / 3.0
				gm.flat(g + Vector3(cos(a0), 0, sin(a0)) * r * 0.72, g + Vector3(cos(a1), 0, sin(a1)) * r * 0.72, 0.03, o.col[k], a)
		if randf() < 0.5:
			var an := randf() * TAU
			world.fx.add(g + Vector3(cos(an), 0, sin(an)) * r, Vector3(0, randf_range(0.8, 1.8), 0), randf_range(0.03, 0.08), 0.7, o.col[1], 0.0, 0.4)

func _marks() -> void:
	var l: Array = _l.mark
	for i in range(l.size() - 1, -1, -1):
		var o: Dictionary = l[i]
		if o.t > o.T:
			l.remove_at(i)
			continue
		if o.t < 0.0:
			continue
		var u: float = o.t / o.T
		if o.k == "line":
			var mid: Vector3 = (o.a + o.b) * 0.5
			var e := smoothstep(0.0, 0.18, u)
			var a: Vector3 = mid.lerp(o.a, e)
			var b: Vector3 = mid.lerp(o.b, e)
			var w: float = o.w * (1.0 - u)
			gm.spindle(a, b, w * 1.6, o.col, 1.0 - u * u)
			gm.spindle(a, b, w * 0.7, Color.WHITE, 1.2 - u)
		elif o.k == "star":      # 蓄滿的那一瞬間：劍尖一道十字光，橫的比直的長
			var g: float = sin(PI * pow(u, 0.45))
			for lay in [[1.0, o.col, 1.0], [0.62, Color.WHITE, 1.5]]:
				for q in [[gm.cam.x, 1.0], [gm.cam.y, 0.62], [(gm.cam.x + gm.cam.y) * 0.7, 0.24], [(gm.cam.x - gm.cam.y) * 0.7, 0.24]]:
					var s: Vector3 = q[0] * q[1] * o.r * g * lay[0]
					gm.spindle(o.p - s, o.p + s, o.r * 0.075 * g * lay[0], lay[1], lay[2])
		elif o.k == "beam":
			var b: Vector3 = o.a.lerp(o.b, smoothstep(0.0, 0.14, u))
			var w: float = o.w * (1.0 - u)
			gm.shaft(o.a, b, w * 1.5, o.col, 1.0 - u * u)
			gm.shaft(o.a, b, w * 0.7, Color.WHITE, 1.2 - u)
			if u < 0.5:      # 出手那一下的亮光
				gm.orb(o.a, (0.15 + o.w * 1.1) * (1.0 - u), o.col, Color.WHITE, 1.0 - 2.0 * u)
		elif o.k == "sweep":
			var f := Vector3(o.d.x, 0, o.d.y)
			var s := Vector3(-o.d.y, 0, o.d.x).rotated(f, o.roll)
			var un := s.cross(f)
			var head := smoothstep(0.0, 0.30, u) * 2.0 - 1.0      # 光從一頭掃到另一頭，再從尾巴收掉
			var tail := smoothstep(0.22, 1.0, u) * 2.0 - 1.0
			var a0: float = -head if o.turn > 0.0 else tail
			var a1: float = -tail if o.turn > 0.0 else head
			var r: float = o.r * (0.92 + 0.12 * u)
			Flare.blade(pm, o.p + f * r * 0.75, f, s, un, r * 1.04, r * 0.50, 0.12, 2.1, tone(o.el[0]), 1.0 - u * u, a0, a1, 22)
		elif o.k == "scar":
			var glow := 1.0 - smoothstep(0.0, 0.55, o.t)
			var dark := 1.0 - smoothstep(o.T * 0.55, o.T, o.t)
			for q in o.l:
				if o.t < q[3]:
					continue
				if not o.has("bare"):
					gm.flat(q[0], q[1], q[2] * 1.7, Color(0.36, 0.29, 0.21), 0.8 * dark)      # 翻起來的土
				gm.flat(q[0] + Vector3(0, 0.01, 0), q[1] + Vector3(0, 0.01, 0), q[2], Color(0.20, 0.155, 0.11) if o.has("bare") else Color(0.13, 0.10, 0.09), dark)
				if glow > 0.0:
					gm.flat(q[0] + Vector3(0, 0.02, 0), q[1] + Vector3(0, 0.02, 0), q[2] * 0.62, o.el[1], 1.1 * glow)
		elif o.k == "bloom":
			var far: float = o.r * (0.28 + 0.62 * (1.0 - pow(1.0 - u, 2.6)))
			for k in o.n:
				var an: float = o.a + k * TAU / o.n
				var f := Vector3(cos(an), 0, sin(an))
				var q: Vector3 = o.p + f * far
				q.y = maxf(q.y, Forest.height(q.x, q.z) + 0.3)
				var s := Vector3(-f.z, 0, f.x)
				var t := (f + Vector3.UP * 0.5).normalized()
				var w: float = minf(o.r * 0.46, far * PI / o.n * 1.5)
				Flare.blade(pm, q, t, s, s.cross(t), w * 1.1, w * 0.62, 0.0, 1.25, tone(o.el[0]), 1.0 - u * u, -1.0, 1.0, 10, k)
		elif o.k == "ring":
			var r: float = o.r * (0.5 + 0.8 * sqrt(u))
			gm.ring(o.p, o.x, o.y, r, r * 0.20 * (1.0 - u), o.col, 1.1 * (1.0 - u))
			gm.ring(o.p, o.x, o.y, r * 0.97, r * 0.07 * (1.0 - u), Color.WHITE, 1.2 * (1.0 - u))
		else:
			var f := Vector3(o.d.x, 0, o.d.y)
			var s := Vector3(-o.d.y, 0, o.d.x).rotated(f, o.tilt)
			Flare.blade(pm, o.p + f * 0.3 * u, f, s, s.cross(f), o.r * (0.85 + 0.25 * u), o.r * 0.42, 0.08, 1.35, o.col, 1.0 - u * u)

## 標記與破甲畫在敵人頭上
func _signs() -> void:
	for e in world.ails.of:
		if not e.alive():
			continue
		var c: Vector3 = e.at() + Vector3(0, e.height + 0.45, 0)
		if world.ails.has(e, "mark"):
			var r := 0.24 + 0.03 * sin(world.time * 8.0)
			for k in 4:
				var a0 := k * PI / 2.0
				var a1 := a0 + PI / 2.0
				gm.line(c + (gm.cam.x * cos(a0) + gm.cam.y * sin(a0)) * r, c + (gm.cam.x * cos(a1) + gm.cam.y * sin(a1)) * r, 0.03, EL.gold[0], 1.0)
			gm.rounds(c, gm.cam.x, gm.cam.y, 0.06, EL.gold[1], 1.0, 4)

func _step_moon(dt: float) -> void:
	if _moon.is_empty():
		return
	_moon.t += dt
	if _moon.t > _moon.T + 0.5:
		_moon = {}
		return
	var a := clampf(_moon.t / 0.5, 0.0, 1.0) * clampf((_moon.T + 0.5 - _moon.t) / 0.5, 0.0, 1.0)
	var p: Vector3 = _moon.by.ground()
	var y: float = _moon.by.input.cam_yaw
	var f := Vector3(sin(y), 0, cos(y))
	var c := p + f * 9.5 + Vector3(0, 2.6 + 1.5 * smoothstep(0.0, 1.0, _moon.t), 0)
	var s := Vector3(-f.z, 0, f.x)
	Flare.moon(pm, c, s, 2.6, Reap.GLOW, a)
