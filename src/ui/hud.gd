class_name Hud
extends Control
## 戰鬥中的資訊：羅盤、生命、魔力、角色旁的耐力條、敵人與頭目血條、飄字、對話、提示。全部用 UiPaint 直接畫。

var view: PixelView
var world: GameWorld
var player: PlayerActor
var fs := 12
var fps_text := ""
var hurt := 0.0                  ## 受傷泛紅，交給調色著色器
var _floats: Array = []
var _banner := ""
var _banner_t := 0.0
var _say := ["", ""]
var _say_t := 0.0
var _say_q: Array = []
var _lag := {}                   ## 血條上慢慢追上的白色殘量
var _sta_a := 0.0
var _boss = null
var _boss_a := 0.0
var _hp_lag := 100.0
var _time := 0.0
var _title := ""
var _title_t := 0.0
var _pen: UiPaint
var cine := 0.0                  ## 大招的電影黑邊，介面同時淡出
var move_a := 0.0                ## 招式名稱
var hint := ""                   ## 操作提示，由 Coach 給

const GOLD := Color("d9a441")
const FRAME := Color("0d0b0a")
const BLUE := Color("5aa9e6")
const CREAM := Color("f6ecd0")

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pen = UiPaint.new(self)

func reset() -> void:
	_floats.clear()
	_say_q.clear()
	_say_t = 0.0
	_banner_t = 0.0
	_lag.clear()
	hurt = 0.0

func add_float(pos: Vector3, text: String, kind: String) -> void:
	if kind.begins_with("#"):      # 連打的累加數字：同一個目標只有一個，後來的蓋掉前面的
		var key := kind.trim_suffix("!")
		var done := kind.ends_with("!")
		for f in _floats:
			if f.get("id", "") == key and f.k == "n":
				f.merge({"p": pos, "s": text, "k": "y" if done else "n", "t": 0.0 if done else 0.12, "b": 0.0}, true)
				return
		_floats.append({"p": pos, "s": text, "k": "y" if done else "n", "t": 0.12, "b": 0.0, "x": 0.0, "id": key})
		return
	var n := 0
	for f in _floats:      # 同一處疊著的往上錯開
		if f.p.distance_to(pos) < 0.5 and f.t < 0.35:
			n += 1
	_floats.append({"p": pos + Vector3(0, n * 0.28, 0), "s": text, "k": kind, "t": 0.0, "b": 0.0, "x": randf_range(-0.25, 0.25)})

func banner(text: String, secs: float = 2.5) -> void:
	_banner = text
	_banner_t = secs

func zone(text: String) -> void:
	_title = text
	_title_t = 3.2

func speak(who: String, text: String) -> void:
	_say_q.append([who, text])

func set_boss(b) -> void:
	if b != null:
		_boss = b

func flash() -> void:
	hurt = 1.0

func step(dt: float) -> void:
	_time += dt
	for f in _floats:
		f.t += dt
		f.b += dt
	_floats = _floats.filter(func(f): return f.t < 1.0)
	_banner_t -= dt
	_title_t -= dt
	hurt = maxf(0.0, hurt - dt * 2.4)
	_say_t -= dt
	if _say_t <= 0.0 and _say_q.size() > 0:
		_say = _say_q.pop_front()
		_say_t = 2.2 + _say[1].length() * 0.11
	var full: bool = player.st >= player.profile.max_st() - 0.5
	_sta_a = move_toward(_sta_a, 0.0 if full else 1.0, dt * (1.6 if full else 8.0))
	_boss_a = move_toward(_boss_a, 1.0 if world.boss != null else 0.0, dt * 1.5)
	_hp_lag = maxf(player.hp, _hp_lag - dt * 34.0)
	for e in world.enemies:
		var k: int = e.id
		_lag[k] = maxf(e.hp, _lag.get(k, e.hp) - dt * e.max_hp * 0.45)
	_paint()

# ---------- 小工具 ----------
## 有黑邊的字
func _ink(pos: Vector2, s: String, col: Color, z: int = 0, center: bool = false, a: float = 1.0) -> float:
	return _pen.text(pos, s, fs if z == 0 else z, col, center, a)

func _icon(name: String, c: Vector2, px: float, col: Color, a: float = 1.0) -> void:
	_pen.icon(name, c, px, col, a)

## 有金色尖端的血條
func _bar(r: Rect2, k: float, lag: float, col: Color, a: float = 1.0, tips: bool = true) -> void:
	var u := fs / 12.0
	if tips:
		var h := r.size.y
		for x in [r.position.x, r.end.x]:
			var c := Vector2(x, r.position.y + h / 2)
			_pen.diamond(c, Vector2(h * 1.15, h * 0.95), Color(FRAME, a))
			_pen.diamond(c, Vector2(h * 0.72, h * 0.55), Color(GOLD, a))
	_pen.rect(r.grow(2 * u), Color(FRAME, a))
	_pen.rect(r, Color(0.20, 0.13, 0.12, a))
	_pen.rect(Rect2(r.position, Vector2(r.size.x * clampf(lag, 0, 1), r.size.y)), Color(CREAM, 0.9 * a))
	var w := r.size.x * clampf(k, 0, 1)
	_pen.rect(Rect2(r.position, Vector2(w, r.size.y)), Color(col, a))
	_pen.rect(Rect2(r.position, Vector2(w, maxf(1.0, r.size.y * 0.32))), Color(col.lightened(0.32), a))

func _paint() -> void:
	_pen.begin()
	if player == null or world == null:
		return
	if cine > 0.0:
		var h := size.y * 0.105 * smoothstep(0.0, 1.0, cine)
		_pen.rect(Rect2(0, 0, size.x, h), Color(0.01, 0.01, 0.02))
		_pen.rect(Rect2(0, size.y - h, size.x, h), Color(0.01, 0.01, 0.02))
	if move_a > 0.0:      # 直書的招式名稱
		var z := fs * 5
		var x := size.x * 0.15
		var y0 := size.y * 0.34
		for i in 3:
			_ink(Vector2(x + (1.0 - move_a) * fs * (i - 1), y0 + i * z * 1.12), "次元斬"[i], Color(0.93, 0.96, 1.0), z, true, move_a)
		_pen.rect(Rect2(x - z * 0.72, y0 - z * 0.9, 2.0 * fs / 12.0, z * 3.3 * move_a), Color(0.80, 0.83, 0.88, move_a))
	_draw_floats()
	if cine > 0.35:
		return
	_draw_enemies()
	_draw_stamina()
	_draw_allies()
	_draw_status()
	_draw_compass()
	_draw_boss()
	_draw_words()

# ---------- 世界裡的東西 ----------
func _draw_enemies() -> void:
	var u := fs / 12.0
	for e in world.enemies:
		if not e.alive() or e.boss:
			continue
		var d: float = e.pos.distance_to(player.pos)
		if d > 26.0 or not (e.hp < e.max_hp or not e.state in ["roam", "sleep"]):
			continue
		var pr: Array = view.project(e.head_pos())
		if not pr[1]:
			continue
		var p: Vector2 = pr[0]
		var k := clampf(1.25 - d * 0.03, 0.55, 1.0)
		var bw := 46.0 * u * k
		_bar(Rect2((p + Vector2(-bw / 2, 0)).round(), Vector2(bw, roundf(5 * u * k))), e.hp / e.max_hp, _lag.get(e.id, e.hp) / e.max_hp, UiTheme.RED if not e.warning() else Color("ff8a2a"))
		if e.warning():
			_ink(p + Vector2(0, -7 * u), "！", UiTheme.YELLOW, fs * 2, true)
		if e.stun_state():
			_stars(p + Vector2(0, -8 * u), 14 * u)
	if _boss != null and _boss.alive() and _boss.stun_state():
		var pr: Array = view.project(_boss.head_pos())
		if pr[1]:
			_stars(pr[0], 30 * u)

func _stars(c: Vector2, r: float) -> void:
	for i in 4:
		var a := _time * 4.2 + i * TAU / 4
		_icon("star", c + Vector2(cos(a) * r, sin(a) * r * 0.34), maxf(1.0, roundf(fs / 16.0)) * (1.0 if sin(a) > 0.0 else 0.75), UiTheme.YELLOW)

## 耐力：角色旁邊的直立小條，滿了就淡出
func _draw_stamina() -> void:
	if _sta_a <= 0.01 or not player.alive():
		return
	var u := fs / 12.0
	var pr: Array = view.project(player.ground() + Vector3(0, 1.05, 0))
	if not pr[1]:
		return
	var h := 40.0 * u
	var w := 6.0 * u
	var c: Vector2 = pr[0] + Vector2(34 * u, -h / 2)
	var k: float = clampf(player.st / player.profile.max_st(), 0, 1)
	var low := player.st < 16.0
	_pen.rect(Rect2(c, Vector2(w, h)).grow(2 * u), Color(FRAME, 0.9 * _sta_a))
	_pen.rect(Rect2(c, Vector2(w, h)), Color(0.24, 0.20, 0.12, _sta_a))
	var col := UiTheme.RED if low and fmod(_time, 0.3) < 0.15 else UiTheme.YELLOW
	_pen.rect(Rect2(c + Vector2(0, h * (1.0 - k)), Vector2(w, h * k)), Color(col, _sta_a))
	_pen.rect(Rect2(c + Vector2(0, h * (1.0 - k)), Vector2(w * 0.35, h * k)), Color(col.lightened(0.45), _sta_a))

## 名字後面標出同伴正在進攻或守住
func _order_of(p) -> String:
	for b in world.buddies:
		if b.me == p and b.order != "follow":
			return "　" + TouchControls.ORDERS[b.order][0]
	return ""

func _draw_allies() -> void:
	var u := fs / 12.0
	for p in world.players:
		if p == player:
			continue
		var pr: Array = view.project(p.ground() + Vector3(0, 1.95 if p.alive() else 0.9, 0))
		if not pr[1]:
			continue
		var c: Vector2 = pr[0]
		if p.alive():
			if p.pos.distance_to(player.pos) < 24.0:
				_ink(c, p.tag + _order_of(p), Color("9fd8ff"), 0, true, 0.9)
				if p.hp < p.profile.max_hp():
					_bar(Rect2(c + Vector2(-16 * u, 4 * u), Vector2(32 * u, 3 * u)), p.hp / p.profile.max_hp(), 0.0, Color("6cc26a"), 0.9, false)
		else:
			_ink(c + Vector2(0, -16 * u), p.tag + " 倒地", UiTheme.RED, 0, true)
			_pen.ring(c, 11 * u, 5 * u, Color(FRAME, 0.8))
			_pen.ring(c, 11 * u, 3 * u, UiTheme.GREEN, p.aid)
			if p.pos.distance_to(player.pos) < 1.7:
				_ink(c + Vector2(0, 26 * u), "扶起中", UiTheme.GREEN, 0, true)
	if player.state == "dead" and world.net != null:
		_ink(size * Vector2(0.5, 0.62), "等待同伴扶起", UiTheme.YELLOW, fs * 2, true)

func _draw_floats() -> void:
	for f in _floats:
		var up: float = 1.0 - pow(1.0 - minf(1.0, f.t * 1.8), 3.0)
		var pr: Array = view.project(f.p + Vector3(f.x * up, up * 0.75, 0))
		if not pr[1]:
			continue
		var col: Color = {"y": UiTheme.YELLOW, "d": Color("c9c0a8"), "g": UiTheme.GREEN}.get(f.k, CREAM)
		# 字級固定，彈出的放大用變形做。字級每格都變的話，每次都要重新產生字型貼圖，手機會卡
		_pen.text(pr[0], f.s, fs * 3 / 2 if f.k in ["y", "n"] else fs, col, true, clampf((1.0 - f.t) * 3.0, 0, 1), Color("0d0b0a"), 1.0 + 0.6 * maxf(0.0, 1.0 - f.b * 9.0))

# ---------- 固定在畫面上的東西 ----------
func _draw_status() -> void:
	var u := fs / 12.0
	var S := size
	var pf := player.profile
	var x := 14 * u
	var y := 12 * u
	var w := minf(170 * u, S.x * 0.25)
	_bar(Rect2(x, y, w, 9 * u), player.hp / pf.max_hp(), _hp_lag / pf.max_hp(), UiTheme.RED)
	_bar(Rect2(x, y + 17 * u, w * 0.62, 4 * u), player.mp / 100.0, 0.0, BLUE, 1.0, false)
	_pen.rect(Rect2(x, y + 25 * u, w * 0.62, 2 * u), Color(FRAME, 0.7))
	_pen.rect(Rect2(x, y + 25 * u, w * 0.62 * clampf(float(pf.xp) / Skills.xp_need(pf.level), 0, 1), 2 * u), UiTheme.OLIVE)
	var wd := player.wdef()
	var line := "Lv.%d　%s" % [pf.level, wd.name]
	if wd.has("ammo"):
		line += "　%s %d" % [Items.name_of(wd.ammo), pf.count(wd.ammo)]
		if wd.type == "gun" and not player.is_loaded():
			line += "（未裝填）"
	elif player.has_shield():
		line += "＋盾"
	_ink(Vector2(x, y + 42 * u), line, CREAM)
	var over := pf.over() > 0.0
	var pack := "負重 %d／%d" % [pf.weight(), Items.CAP] + ("　太重了" if over else "")
	if Village.inside(player.pos):
		pack += "　" + Contracts.coin(pf.coin)
	_ink(Vector2(x, y + 57 * u), pack, UiTheme.RED if over else UiTheme.DIM)
	if pf.attr_pts > 0 or pf.skill_pts > 0:
		_ink(Vector2(x, y + 72 * u), "背包裡有未分配的點數", UiTheme.YELLOW)
	if world.net != null:
		_ink(Vector2(x, y + 87 * u), world.net.label(), Color("9fd8ff"))
	if Game.settings.get("fps", true) and fps_text != "":
		_ink(Vector2(x, S.y - 5 * u), fps_text, Color(UiTheme.DIM, 0.8))

func _yaw_to(v: Vector2) -> float:
	return angle_difference(player.input.cam_yaw, atan2(v.x, v.y))

## 上方羅盤：刻度、方位字、目標與敵人
func _draw_compass() -> void:
	var u := fs / 12.0
	var W := minf(size.x * 0.34, 330 * u)
	var c := Vector2(size.x / 2, 15 * u)
	var span := 1.35      # 羅盤涵蓋的半角（弧度）
	_pen.rect(Rect2(c.x - W / 2, c.y - 7 * u, W, 14 * u), Color(FRAME, 0.50))
	_pen.rect(Rect2(c.x - W / 2, c.y + 6.5 * u, W, 1 * u), Color(CREAM, 0.35))
	var yaw := player.input.cam_yaw
	for i in 24:
		var a := i * TAU / 24.0
		var d := -angle_difference(yaw, a)
		if absf(d) > span:
			continue
		var x := c.x + d / span * W / 2
		var fade := 1.0 - pow(absf(d) / span, 3.0)
		if i % 6 == 0:
			_ink(Vector2(x, c.y + 4 * u), ["北", "西", "南", "東"][i / 6], CREAM, 0, true, fade)
		else:
			var h := (4.0 if i % 3 == 0 else 2.0) * u
			_pen.rect(Rect2(x - 0.5 * u, c.y + 6 * u - h, 1 * u, h), Color(CREAM, 0.6 * fade))
	for e in world.enemies:
		if not e.alive() or e.state == "sleep" or absf(e.y - player.y) > 8.0:
			continue
		var v: Vector2 = e.pos - player.pos
		if v.length() > 28.0 or (e.state == "roam" and v.length() > 18.0):
			continue
		var d := -_yaw_to(v)
		var x := c.x + clampf(d / span, -1, 1) * W / 2
		var r := (3.0 if e.state != "roam" else 2.0) * u
		_pen.diamond(Vector2(x, c.y), Vector2(r, r), UiTheme.RED if e.state != "roam" else Color(0.7, 0.35, 0.3))
	for p in world.players:
		if p != player and p.pos.distance_to(player.pos) < 90.0:
			var x := c.x + clampf(-_yaw_to(p.pos - player.pos) / span, -1, 1) * W / 2
			_pen.disc(Vector2(x, c.y), 2.5 * u, Color("8fd0ff"))
	var m = world.quest.marker()
	if m != null:
		var v := Vector2(m.x, m.z) - player.pos
		var x := c.x + clampf(-_yaw_to(v) / span, -1, 1) * W / 2
		_icon("diamond", Vector2(x, c.y), maxf(1.0, roundf(fs / 14.0)), UiTheme.YELLOW)
		# 世界中的指標
		var pr: Array = view.project(m)
		if pr[1] and v.length() > 5.0:
			_icon("diamond", pr[0] + Vector2(0, sin(_time * 3.0) * 3 * u), maxf(1.0, roundf(fs / 16.0)), UiTheme.YELLOW, 0.9)
			_ink(pr[0] + Vector2(0, 20 * u), "%d 公尺" % roundi(v.length()), UiTheme.YELLOW, 0, true, 0.9)
	if _boss_a <= 0.0:
		_ink(Vector2(c.x, c.y + 23 * u), world.quest.title(), CREAM, 0, true, 0.92)

func _draw_boss() -> void:
	if _boss_a <= 0.0 or _boss == null:
		return
	var u := fs / 12.0
	var W := minf(size.x * 0.42, 420 * u)
	var y := 42 * u
	_ink(Vector2(size.x / 2, y), _boss.name, CREAM, 0, true, _boss_a)
	_bar(Rect2(size.x / 2 - W / 2, y + 7 * u, W, 8 * u), _boss.hp / _boss.max_hp, _lag.get(_boss.id, 0.0) / _boss.max_hp, Color("c5382b"), _boss_a)
	var pk: float = clampf(_boss.poise / 260.0, 0, 1)
	_pen.rect(Rect2(size.x / 2 - W / 2, y + 19 * u, W, 2 * u), Color(FRAME, 0.8 * _boss_a))
	_pen.rect(Rect2(size.x / 2 - W / 2 * pk, y + 19 * u, W * pk, 2 * u), Color(UiTheme.YELLOW, _boss_a))

func _draw_words() -> void:
	var u := fs / 12.0
	var S := size
	if _title_t > 0.0 and _boss_a <= 0.0:
		var a := clampf(minf((3.2 - _title_t) * 2.0, _title_t), 0, 1)
		var w := UiPaint.width(_title, fs * 3)
		_ink(Vector2(S.x / 2, S.y * 0.34), _title, CREAM, fs * 3, true, a)
		var lw := w * 0.75
		_pen.rect(Rect2(S.x / 2 - lw / 2 * a, S.y * 0.34 + 9 * u, lw * a, 2 * u), Color(GOLD, a))
	if _banner_t > 0.0:
		_ink(Vector2(S.x / 2, S.y * (0.25 if _title_t <= 0.0 else 0.44)), _banner, UiTheme.YELLOW, fs * 2, true, clampf(_banner_t * 2.0, 0, 1))
	if hint != "":
		var w := UiPaint.width(hint, fs)
		var c := Vector2(S.x / 2, S.y - 50 * u)
		_pen.rect(Rect2(c.x - w / 2 - 10 * u, c.y - 16 * u, w + 20 * u, 24 * u), Color(FRAME, 0.80))
		_pen.rect(Rect2(c.x - w / 2 - 10 * u, c.y + 8 * u, w + 20 * u, 2 * u), GOLD)
		_ink(c, hint, UiTheme.YELLOW, 0, true)
	if _say_t > 0.0:
		var s: String = _say[1]
		var w := UiPaint.width(s, fs) + UiPaint.width(_say[0], fs) + 26 * u
		var p := Vector2(S.x / 2 - w / 2, S.y - 24 * u)
		var a := clampf(_say_t * 3.0, 0, 1)
		_pen.rect(Rect2(p + Vector2(-8 * u, -15 * u), Vector2(w + 16 * u, 22 * u)), Color(FRAME, 0.72 * a))
		var x := _ink(p, _say[0], Color("9fd8ff"), 0, false, a)
		_ink(p + Vector2(x + 12 * u, 0), s, CREAM, 0, false, a)
