class_name Hud
extends Control
## 戰鬥中的資訊：羅盤、生命、魔力、角色旁的耐力條、敵人與頭目血條、飄字、對話、提示。全部用 UiPaint 直接畫。

var view: PixelView
var world: GameWorld
var player: Hero
var fs := 12
var fps_text := ""
var hurt := 0.0                  ## 受傷泛紅，交給調色著色器
var _floats: Array = []
var _banner := ""
var _banner_t := 0.0
var _news: Array = []            ## 排隊等著說的：[種類, 文字, 幾秒]
var _say := ["", ""]
var _say_t := 0.0
var _say_q: Array = []
var _lag := {}                   ## 血條上慢慢追上的白色殘量
var _sta_a := 0.0
var _boss = null
var _boss_a := 0.0
var _st_lag := 0.0
var _hp_lag := 100.0
var _top := 1.0                  ## 生命條的外框畫到幾成：受傷吃掉上限時，框慢慢縮短
var _time := 0.0
var _title := ""
var _title_t := 0.0
var _pen: UiPaint
var wound_at := Rect2()          ## 受傷圖示畫在哪裡，點下去開傷勢頁
var cine := 0.0                  ## 大招的電影黑邊，介面同時淡出
var move_a := 0.0                ## 招式名稱
var hint := ""                   ## 操作提示，由 Coach 給
var quiet := false               ## 有面板打開，地名、公告、對話先不畫
var touch: TouchControls         ## 提示與台詞要避開按鍵
var _low := true                 ## 提示與台詞放在最底下，按鍵之間。放不下（直拿、平板）就放在左上角那幾行字下面
var _end := 0.0                  ## 左上角那幾行字的底與右邊
var _wide := 0.0
var _life_end := 0.0             ## 血條畫到哪裡為止
var _folds := {}                 ## 換行的結果，同一句話只算一次

const GOLD := UiTheme.GOLD
const FRAME := Color(0.030, 0.028, 0.025)
const BLUE := Color("6ba3c4")
const GEM := Color("b89cf0")
const CREAM := UiTheme.INK
const BLOOD := Color("b5382e")
const RIM := Color("8f7444")     ## 血條外框的古銅色
const HOT := Color("ff8a2a")
const ALLY := Color("9fd0e8")
const SMALL := Color("b8ad98")   ## 小傷
const LIGHT := Color("e8c27a")   ## 中傷
const GRAVE := Color("ea4a3a")   ## 重傷
const HELD := Color("a9b795")    ## 穩住的重傷

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pen = UiPaint.new(self)

func reset() -> void:
	_floats.clear()
	_say_q.clear()
	_say_t = 0.0
	_banner_t = 0.0
	_news.clear()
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
		_floats.append({"p": pos, "s": text, "k": "y" if done else "n", "t": 0.12, "b": 0.0, "x": 0.0, "o": 0.0, "id": key})
		return
	_floats.append({"p": pos, "s": text, "k": kind, "t": 0.0, "b": 0.0, "x": randf_range(-1.0, 1.0), "o": 0.0})

## 升級、熟練度、轉職常常同時發生：排隊一句一句說，同一種只留最新的
func news(kind: String, text: String, secs: float = 2.5) -> void:
	_news = _news.filter(func(b): return b[0] != kind)
	_news.append([kind, text, secs])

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
	_low = touch == null or touch.gap >= fs * 9
	var card := _card()
	if not card and not quiet:      # 地名出現的時候、有面板打開的時候，公告先等著
		_banner_t -= dt
	if _banner_t <= 0.0 and not _news.is_empty() and not quiet:
		var b: Array = _news.pop_front()
		banner(b[1], b[2])
	_title_t -= dt
	hurt = maxf(0.0, hurt - dt * 2.4)
	if _low or quiet or not card and _banner_t <= 0.0:
		_say_t -= dt
	if _say_t <= 0.0 and _say_q.size() > 0:
		_say = _say_q.pop_front()
		_say_t = 2.2 + _say[1].length() * 0.11
	var full: bool = player.st >= player.profile.max_st() - 0.5
	_st_lag = maxf(player.st, _st_lag - dt * 60.0)
	_sta_a = move_toward(_sta_a, 0.0 if full else 1.0, dt * (1.6 if full else 8.0))
	_boss_a = move_toward(_boss_a, 1.0 if world.boss != null else 0.0, dt * 1.5)
	_hp_lag = maxf(player.hp, _hp_lag - dt * 34.0)
	_top = move_toward(_top, clampf(player.top() / player.profile.max_hp(), 0.05, 1.0), dt * 0.5)
	for e in world.enemies:
		var k: int = e.id
		_lag[k] = maxf(e.hp, _lag.get(k, e.hp) - dt * e.max_hp * 0.45)
	_paint()

## 正在顯示地名
func _card() -> bool:
	return _title_t > 0.0 and _boss_a <= 0.0

# ---------- 小工具 ----------
## 有黑邊的字
func _ink(pos: Vector2, s: String, col: Color, z: int = 0, center: bool = false, a: float = 1.0) -> float:
	return _pen.text(pos, s, fs if z == 0 else z, col, center, a)

## 條的外框：陰影、古銅邊、深色的底
func _shell(r: Rect2, u: float, a: float = 1.0) -> void:
	_pen.rect(r.grow(2.0 * u), Color(0.0, 0.0, 0.0, 0.34 * a))
	_pen.gloss(r.grow(1.0 * u), Color(RIM, a))
	_pen.rect(r, Color(0.052, 0.044, 0.040, 0.96 * a))

## 橫條：底、慢慢追上的淡色殘量、有光澤的填色
func _bar(r: Rect2, k: float, lag: float, col: Color, a: float = 1.0) -> void:
	_shell(r, fs / 12.0, a)
	_pen.rect(Rect2(r.position, Vector2(r.size.x * clampf(lag, 0, 1), r.size.y)), Color(CREAM, 0.75 * a))
	_pen.gloss(Rect2(r.position, Vector2(r.size.x * clampf(k, 0, 1), r.size.y)), Color(col, a))

## 條兩端的菱形
func _stud(c: Vector2, half: Vector2, a: float = 1.0) -> void:
	_pen.diamond(c, half * 1.7, Color(FRAME, 0.9 * a))
	_pen.diamond(c, half, Color(UiTheme.GOLD, a))

## 直接寫在場景上的一行字，底下墊一條兩頭淡出的暗帶
func _plaque(c: Vector2, s: String, col: Color, a: float = 1.0, z: int = 0) -> void:
	var n := fs if z == 0 else z
	var w := UiPaint.width(s, n) + n * 5.0
	_pen.fade(Rect2(c.x - w / 2, c.y - n * 1.05, w, n * 1.5), Color(FRAME, 0.62 * a))
	_ink(c, s, col, z, true, a)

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
	_draw_hold()
	if cine > 0.35:
		return
	_draw_enemies()
	_draw_stamina()
	_draw_allies()
	_draw_status()
	_draw_compass()
	_draw_boss()
	if not quiet:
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
		_bar(Rect2((p + Vector2(-bw / 2, 0)).round(), Vector2(bw, roundf(5 * u * k))), e.hp / e.max_hp, _lag.get(e.id, e.hp) / e.max_hp, BLOOD if not e.warning() else HOT)
		if e.warning() and not Guard.on:
			_ink(p + Vector2(0, -7 * u), "！", UiTheme.LIT, fs * 2, true)
		if e.stun_state():
			_stars(p + Vector2(0, -8 * u), 14 * u)
	if _boss != null and _boss.alive() and _boss.stun_state():
		var pr: Array = view.project(_boss.head_pos())
		if pr[1]:
			_stars(pr[0], 30 * u)

func _stars(c: Vector2, r: float) -> void:
	for i in 4:
		var a := _time * 4.2 + i * TAU / 4
		var k := (3.6 if sin(a) > 0.0 else 2.6) * fs / 12.0
		_pen.diamond(c + Vector2(cos(a) * r, sin(a) * r * 0.34), Vector2(k, k * 1.4), UiTheme.LIT)

## 耐力：角色旁邊的直立小條，滿了就淡出
func _draw_stamina() -> void:
	if _sta_a <= 0.01 or not player.alive():
		return
	var u := fs / 12.0
	var pr: Array = view.project(player.ground() + Vector3(0, 1.05, 0))
	if not pr[1]:
		return
	var h := 40.0 * u
	var w := 4.0 * u
	var c: Vector2 = pr[0] + Vector2(34 * u, -h / 2)
	var k: float = clampf(player.st / player.profile.max_st(), 0, 1)
	var low: bool = player.st < 16.0 or player.broke
	_shell(Rect2(c, Vector2(w, h)), u, _sta_a)
	_stud(c + Vector2(w / 2, -1 * u), Vector2(2.6, 2.6) * u, _sta_a)
	var col := UiTheme.RED if low and fmod(_time, 0.3) < 0.15 else UiTheme.LIT
	if Guard.on:      # 擋一下掉了多少，留一小段給人看
		var was: float = clampf(_st_lag / player.profile.max_st(), 0, 1)
		_pen.rect(Rect2(c + Vector2(0, h * (1.0 - was)), Vector2(w, h * was)), Color(HOT, 0.85 * _sta_a))
	_pen.rect(Rect2(c + Vector2(0, h * (1.0 - k)), Vector2(w, h * k)), Color(col, _sta_a))

## 按著招式鍵的時候，畫面下方正中的那一條：蓄了多少、還能撐多久、可以放開了沒有。手指會蓋住按鍵，所以另外畫在看得到的地方；
## 位置固定（主角騰空、敵人頭上跳數字的時候才不會疊在一起），在提示與對話的上面
func _draw_hold() -> void:
	var b := player.hold_bar()
	if b.is_empty() or not player.alive():
		return
	var u := fs / 12.0
	var w := 150.0 * u
	var h := 8.0 * u
	var c := Vector2(size.x / 2 - w / 2, minf(size.y * 0.79, size.y - 78 * u))
	var ready: bool = b.full and not b.drain      # 可以放開了：整條發亮、一閃一閃
	var pulse := 0.5 + 0.5 * sin(_time * 14.0)
	if ready:
		_pen.rect(Rect2(c, Vector2(w, h)).grow((2.5 + 2.0 * pulse) * u), Color(UiTheme.LIT, 0.45 + 0.45 * pulse))
	_bar(Rect2(c, Vector2(w, h)), b.k, 0.0, UiTheme.LIT if b.full else GOLD)
	var z := roundi(fs * 1.25)
	var tw := UiPaint.width(b.cue, z)
	_pen.rect(Rect2(size.x / 2 - tw / 2 - 8 * u, c.y - z * 1.42, tw + 16 * u, z * 1.3), Color(FRAME, 0.55))
	_ink(Vector2(size.x / 2, c.y - z * 0.42), b.cue, UiTheme.LIT if b.full else CREAM, z, true)

## 名字後面標出同伴正在進攻或守住
func _order_of(p) -> String:
	for b in world.buddies:
		if b.me == p and b.order != "follow":
			return "　" + TouchControls.ORDERS[b.order][0]
	return ""

## 這一點是不是落在左上角的血條與職業上。同伴貼著鏡頭站的時候，名字會飄到那裡，兩邊的字疊在一起
func _on_status(c: Vector2) -> bool:
	var u := fs / 12.0
	return c.y < 64 * u and c.x < maxf(_wide, _life_end) + 24 * u

func _draw_allies() -> void:
	var u := fs / 12.0
	for p in world.players:
		if p == player:
			continue
		var pr: Array = view.project(p.ground() + Vector3(0, p.body.tall if p.alive() else 0.9, 0))
		if not pr[1]:
			continue
		var c: Vector2 = pr[0]
		if p.alive():
			if p.pos.distance_to(player.pos) < 24.0 and not _on_status(c):
				_ink(c, p.tag + _order_of(p), ALLY, 0, true, 0.9)
				if p.hp < p.profile.max_hp():
					_bar(Rect2(c + Vector2(-16 * u, 4 * u), Vector2(32 * u, 3 * u)), p.hp / p.profile.max_hp(), 0.0, UiTheme.GREEN, 0.9)
		else:
			_ink(c + Vector2(0, -16 * u), p.tag + " 倒地", UiTheme.RED, 0, true)
			_pen.ring(c, 11 * u, 5 * u, Color(FRAME, 0.8))
			_pen.ring(c, 11 * u, 3 * u, UiTheme.GREEN, p.aid)
			if p.pos.distance_to(player.pos) < 1.7:
				_ink(c + Vector2(0, 26 * u), "扶起中", UiTheme.GREEN, 0, true)
	if player.state == "dead" and world.net != null:
		_ink(size * Vector2(0.5, 0.62), "等待同伴扶起", UiTheme.LIT, fs * 2, true)

## 傷害數字往上飄。從下面升上來的把上面的往上頂（o 是頂高了多少像素），連續命中才不會疊成一團
func _draw_floats() -> void:
	var l: Array = []
	for f in _floats:
		var pr: Array = view.project(f.p)
		if pr[1]:
			var up: float = 1.0 - pow(1.0 - minf(1.0, f.t * 1.8), 3.0)
			var z: int = fs * 3 / 2 if f.k in ["y", "n", "r"] else fs
			var w := UiPaint.width(f.s, z)
			l.append([f, Rect2(pr[0].x + f.x * up * fs - w / 2, pr[0].y - up * 3.0 * fs - f.o - z, w, z)])
	l.sort_custom(func(a, b): return a[1].end.y > b[1].end.y)
	var put: Array = []      # 排好的位置，低的在前。由低往高碰一遍就好，頂上去之後不會再碰到更低的
	for e in l:
		var f: Dictionary = e[0]
		var r: Rect2 = e[1]
		for q in put:
			if r.intersects(q):
				r.position.y = q.position.y - r.size.y
		put.insert(put.bsearch_custom(r, func(a, b): return a.position.y > b.position.y), r)
		f.o += e[1].position.y - r.position.y
		if f.o > fs * 4:      # 頂到太高的快點消失
			f.t = maxf(f.t, 0.8)
		var col: Color = {"y": UiTheme.LIT, "d": Color("c9c0a8"), "g": UiTheme.GREEN, "r": HOT}.get(f.k, CREAM)
		# 字級固定，彈出的放大用變形做。字級每格都變的話，每次都要重新產生字型貼圖，手機會卡
		_pen.text(r.position + Vector2(0, r.size.y * 0.85), f.s, int(r.size.y), col, false, clampf((1.0 - f.t) * 3.0, 0, 1), FRAME, 1.0 + 0.6 * maxf(0.0, 1.0 - f.b * 9.0))

# ---------- 固定在畫面上的東西 ----------
## 左上角：武器徽章（外圈是經驗，下面是等級）、生命、魔力，再來是受傷與幾行字
func _draw_status() -> void:
	var u := fs / 12.0
	var S := size
	var pf := player.profile
	var roomy := S.x > 560 * u      # 直拿時中間的目標與頭目血條會碰到，不放徽章，字往下讓一行
	var x := (11 if roomy else 14) * u
	var y := 11 * u
	var bx := x
	if roomy:
		_pen.fade(Rect2(0, 3 * u, 250 * u, 56 * u), Color(FRAME, 0.46), true)
		_draw_badge(Vector2(x + 20 * u, y + 20 * u), u)
		bx += 48 * u
	var w := minf(168 * u, S.x * (0.25 if roomy else 0.21))
	_draw_life(Rect2(bx, y + 4 * u, w, 10 * u), u)
	_life_end = bx + w
	var mr := Rect2(bx, y + 19 * u, w * 0.66, 4 * u)
	_bar(mr, player.mp / 100.0, 0.0, BLUE)
	if player.weapon_id() == "relic":      # 魔石：滿的亮，正在充的那一格慢慢填滿
		var most := int(player.gem_max())
		var step := w * 0.66 / most
		for i in most:
			var fill := clampf(player.gems - i, 0.0, 1.0)
			_bar(Rect2(bx + i * step, y + 26.5 * u, step - 3 * u, 3 * u), fill, 0.0, GEM if fill >= 1.0 else GEM.darkened(0.45))
	_wide = 0.0 if roomy else bx + w      # 公告要讓開多寬。有徽章時公告在血條和職業那一行的下面，只要讓開更底下的
	var l := _status_lines()
	if roomy:
		_ink(Vector2(bx, y + 42 * u), l[0][0], l[0][1])
		_end = y + 42 * u
		l = l.slice(1)
		y += 59 * u
	else:
		y += 58 * u
	wound_at = Rect2()
	if not player.wounds.all().is_empty():
		_draw_wounds(x, y + (1 if roomy else 0) * u, u)
		y += 52 * u
		_end = y - 15 * u
	for e in l:
		_wide = maxf(_wide, x + _ink(Vector2(x, y), e[0], e[1]))
		_end = y
		y += 15 * u
	if Game.settings.get("fps", true) and fps_text != "":
		_ink(Vector2(14 * u, S.y - 5 * u), fps_text, Color(UiTheme.DIM, 0.8))

## 武器徽章：外圈是角色經驗，下面的小牌子是等級
func _draw_badge(c: Vector2, u: float) -> void:
	var pf := player.profile
	_pen.disc(c, 23 * u, Color(0.0, 0.0, 0.0, 0.36))
	_pen.ring(c, 20.5 * u, 2.5 * u, Color(FRAME, 0.95))
	_pen.ring(c, 20.5 * u, 1.5 * u, UiTheme.GOLD, clampf(float(pf.xp) / Skills.xp_need(pf.level), 0.0, 1.0))
	_pen.icon("hud-" + Arts.W[pf.growth.main].icon, c, 17.5 * u, Color.WHITE)
	_pen.icon("_ring", c, 19.5 * u, Color.WHITE)
	_ink(c + Vector2(0, 24 * u), str(pf.level), UiTheme.LIT, 0, true)

## 生命條。受傷吃掉上限時外框跟著縮短，縮掉的那一段只留一條細細的暗軌，看得出原本有多長。
## 淡紅的一段是還緩得回來，或正在慢慢補的
func _draw_life(r: Rect2, u: float) -> void:
	var pf := player.profile
	var most := pf.max_hp()
	var mid := r.position.y + r.size.y / 2.0
	var full := r.end.x
	if _top < 0.995:
		_pen.rect(Rect2(r.position.x + r.size.x * _top, mid - 2 * u, r.size.x * (1.0 - _top), 4 * u), Color(0.0, 0.0, 0.0, 0.40))
		_pen.rect(Rect2(r.position.x + r.size.x * _top, mid - 1 * u, r.size.x * (1.0 - _top), 2 * u), Color("5c2a24"))
		_pen.diamond(Vector2(full, mid), Vector2(3, 3) * u, Color("8a4a3c"))
	r.size.x *= _top
	var hp: float = clampf(player.hp / most / _top, 0.0, 1.0)
	var beat := 0.0
	if player.alive() and player.hp < player.top() * 0.25:      # 快沒命了，慢慢地一亮一暗
		beat = 0.5 + 0.5 * sin(_time * 7.0)
		_pen.rect(r.grow(3.0 * u), Color(GRAVE, 0.40 * beat))
	_shell(r, u)
	_pen.rect(Rect2(r.position, Vector2(r.size.x * clampf(_hp_lag / most / _top, 0.0, 1.0), r.size.y)), Color(CREAM, 0.7))
	var back: float = clampf((player.hp + player.hot + (0.0 if player.wounds.clotted() else player.wounds.fresh)) / most / _top, 0.0, 1.0)
	if player.alive() and back > hp:
		_pen.gloss(Rect2(r.position.x + r.size.x * hp, r.position.y, r.size.x * (back - hp), r.size.y), Color("a8766c"))
	_pen.gloss(Rect2(r.position, Vector2(r.size.x * hp, r.size.y)), BLOOD.lerp(GRAVE, beat))
	if hp > 0.01 and hp < 0.995:
		_pen.rect(Rect2(r.position.x + r.size.x * hp - 1 * u, r.position.y, 1 * u, r.size.y), Color(1.0, 0.80, 0.70, 0.85))
	_stud(Vector2(r.end.x + 1 * u, mid), Vector2(3.4, 5.0) * u)
	var cap := roundi(player.top())
	var text := "%d／%d" % [maxi(0, ceili(player.hp)), cap]
	_ink(Vector2(r.end.x - UiPaint.width(text, fs) - 7 * u, r.end.y - 0.5 * u), text, CREAM if _top > 0.995 else LIGHT)

static func wound_col(w: Wounds, k: String) -> Color:
	return HELD if w.held(k) else [SMALL, LIGHT, GRAVE][w.lv(k) - 1]

const BIG := 4                   ## 受傷的大圖示最多畫幾個，再多的縮小

## 受傷的圖示：黃圈是 II 級，紅圈是 III 級，灰綠是穩住了，下面寫名字和級數，重的排前面；
## I 級多半會自己好，縮小放在後面，不寫字。不顯示還有多久會變
func _draw_wounds(x: float, y: float, u: float) -> void:
	var w := player.wounds
	var hurt: Array = []
	for n in [Wounds.GRAVE, Wounds.MID, Wounds.SMALL]:
		hurt.append_array(Wounds.DEFS.keys().filter(func(k): return w.lv(k) == n))
	var big: int = mini(BIG, hurt.filter(func(k): return w.lv(k) > Wounds.SMALL).size())
	var at := x
	for i in hurt.size():
		var k: String = hurt[i]
		var col := wound_col(w, k)
		if i < big:
			var wide: float = maxf(44 * u, UiPaint.width(w.title(k), fs) + 8 * u)
			var c := Vector2(at + wide / 2.0 - 5 * u, y + 6 * u)
			_pen.disc(c, 18.5 * u, Color(FRAME, 0.72))
			_pen.icon("hud-" + w.icon(k), c, 15 * u, Color.WHITE)
			_pen.ring(c, 16 * u, 2.4 * u, col)
			_ink(c + Vector2(0, 29 * u), w.title(k), col, 0, true)
			at += wide
		else:
			var c := Vector2(at + 11 * u, y + 6 * u)
			_pen.disc(c, 11.5 * u, Color(FRAME, 0.6))
			_pen.icon("hud-" + w.icon(k), c, 9.5 * u, Color(0.85, 0.85, 0.85, 0.9))
			_pen.ring(c, 10 * u, 1.2 * u, Color(col, 0.8))
			at += 26 * u
	wound_at = Rect2(x, y - 12 * u, at - x, 50 * u)
	_wide = maxf(_wide, wound_at.end.x)

## 左上角的幾行字：[內容, 顏色]
func _status_lines() -> Array:
	var pf := player.profile
	var g := pf.growth
	var d: Dictionary = Arts.W[g.main]
	var arms: String = d.name + ("＋" + Arts.OFFS[pf.off()].name if pf.off() != "" else "")
	var job := Arts.job_name(g.main, g.job())
	if job != "" and size.x > 560 * fs / 12.0:      # 旁邊的徽章已經是武器的圖，只寫職業與副手
		arms = job + ("　" + Arts.OFFS[pf.off()].name if pf.off() != "" else "")
	elif job != "":
		arms = job + "　" + arms
	var l := [[arms, CREAM]]
	if player.buffs.is_empty():      # 有增益時讓位給它。橫拿時第六行就會碰到按鍵
		l.append_array(_more_lines())
	if world.net != null:
		l.append([world.net.label(), ALLY])
	for k in player.buffs:
		l.append(["%s　%d 秒" % [Arts.BUFF[k].name, ceili(player.buffs[k])], UiTheme.LIT])
	return l.slice(0, 4 if player.wounds.all().is_empty() else 2)

func _more_lines() -> Array:
	var pf := player.profile
	var over := pf.over() > 0.0
	var l := [["%s熟練 %d" % ["" if size.x > 560 * fs / 12.0 else "等級 %d　" % pf.level, pf.growth.lv()], UiTheme.BODY]]
	l.append(["負重 %d／%d%s" % [pf.weight(), Items.CAP, "　太重了" if over else ("　" + Contracts.coin(pf.coin) if Land.safe(player.pos) else "")], UiTheme.RED if over else UiTheme.BODY])
	var free: Array = []
	if pf.attr_pts > 0:
		free.append("屬性點 %d" % pf.attr_pts)
	if pf.growth.left() > 0:
		free.append("技能點 %d" % pf.growth.left())
	if pf.growth.job() < 0 and pf.growth.lv() >= Arts.GATE[1]:
		free.append("可以選職業")
	if not free.is_empty():
		l.append(["未用：" + "　".join(free), UiTheme.LIT])
	return l

func _yaw_to(v: Vector2) -> float:
	return angle_difference(player.input.cam_yaw, atan2(v.x, v.y))

## 上方羅盤：刻度、方位字、目標與敵人
func _draw_compass() -> void:
	var u := fs / 12.0
	var W := minf(size.x * 0.34, 330 * u)
	var c := Vector2(size.x / 2, 15 * u)
	var span := 1.35      # 羅盤涵蓋的半角（弧度）
	_pen.fade(Rect2(c.x - W / 2, c.y - 8 * u, W, 16 * u), Color(FRAME, 0.66))
	_pen.fade(Rect2(c.x - W / 2, c.y - 8 * u, W, 1 * u), Color(RIM, 0.55))
	_pen.fade(Rect2(c.x - W / 2, c.y + 7 * u, W, 1 * u), Color(RIM, 0.95))
	_stud(Vector2(c.x, c.y + 7.5 * u), Vector2(2.6, 2.6) * u)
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
		_pen.diamond(Vector2(x, c.y), Vector2(r, r), UiTheme.RED if e.state != "roam" else Color(0.6, 0.32, 0.28))
	for p in world.players:
		if p != player and p.pos.distance_to(player.pos) < 90.0:
			var x := c.x + clampf(-_yaw_to(p.pos - player.pos) / span, -1, 1) * W / 2
			_pen.disc(Vector2(x, c.y), 2.5 * u, ALLY)
	var m = world.quest.marker()
	if m != null:
		var v := Vector2(m.x, m.z) - player.pos
		var x := c.x + clampf(-_yaw_to(v) / span, -1, 1) * W / 2
		_pen.diamond(Vector2(x, c.y), Vector2(5, 6) * u, UiTheme.LIT)
		# 世界中的指標
		var pr: Array = view.project(m)
		if pr[1] and v.length() > 5.0:
			_pen.diamond(pr[0] + Vector2(0, sin(_time * 3.0) * 3 * u), Vector2(6, 8) * u, Color(FRAME, 0.8))
			_pen.diamond(pr[0] + Vector2(0, sin(_time * 3.0) * 3 * u), Vector2(4.4, 6.0) * u, Color(UiTheme.LIT, 0.95))
			_ink(pr[0] + Vector2(0, 20 * u), "%d 公尺" % roundi(world.quest.away if world.quest.away >= 0.0 else v.length()), UiTheme.LIT, 0, true, 0.9)
	if _boss_a <= 0.0:
		_plaque(Vector2(c.x, c.y + 24 * u), world.quest.title(), CREAM)

func _draw_boss() -> void:
	if _boss_a <= 0.0 or _boss == null:
		return
	var u := fs / 12.0
	var W := minf(size.x * 0.42, 420 * u)
	var y := 42 * u
	_plaque(Vector2(size.x / 2, y), _boss.name, UiTheme.LIT, _boss_a)
	var r := Rect2(size.x / 2 - W / 2, y + 8 * u, W, 7 * u)
	_bar(r, _boss.hp / _boss.max_hp, _lag.get(_boss.id, 0.0) / _boss.max_hp, BLOOD, _boss_a)
	for x in [r.position.x - 1 * u, r.end.x + 1 * u]:
		_stud(Vector2(x, r.position.y + r.size.y / 2.0), Vector2(4.5, 6.5) * u, _boss_a)
	var pk: float = clampf(_boss.poise / 260.0, 0, 1)
	_pen.rect(Rect2(size.x / 2 - W / 2 * pk, y + 19 * u, W * pk, 1.5 * u), Color(UiTheme.LIT, _boss_a))

## 換行後的每一行。行數不變的前提下各行盡量一樣長，最後一行才不會只剩一個字
func _fold(s: String, z: int, w: float) -> Array:
	var k := [s, z, int(w)]
	if not _folds.has(k):
		if _folds.size() > 12:
			_folds.clear()
		var l := WrapLabel.fold(s, UiTheme.font, z, w).split("\n")
		var m := UiPaint.width(s, z) / l.size()
		while l.size() > 1 and m < w:
			var t := WrapLabel.fold(s, UiTheme.font, z, m).split("\n")
			if t.size() == l.size():
				l = t
				break
			m += z * 0.5
		_folds[k] = Array(l).map(func(t): return t.lstrip(" 　"))
	return _folds[k]

## 一段話，太長就換行，底下墊半透明黑。y 是第一行的位置（放最底下時是最後一行，往上疊），回傳下一段話的位置
func _speech(y: float, w: float, who: String, s: String, col: Color, a: float = 1.0) -> float:
	var u := fs / 12.0
	var l := _fold(who + "　" + s if who != "" else s, fs, w)
	var wide := 0.0
	for t in l:
		wide = maxf(wide, UiPaint.width(t, fs))
	var h := (l.size() - 1) * 15 * u
	var top := y - h if _low else y
	var x := (size.x - wide) / 2
	_pen.rect(Rect2(x - 9 * u, top - 15 * u, wide + 18 * u, h + 22 * u), Color(FRAME, 0.74 * a))
	for e in [top - 15 * u, top + h + 6 * u]:
		_pen.fade(Rect2(x - 9 * u, e, wide + 18 * u, 1 * u), Color(GOLD if who == "" else RIM, a))
	if who == "":
		_stud(Vector2(size.x / 2, top + h + 6.5 * u), Vector2(2.6, 2.6) * u, a)
	for i in l.size():
		var at := Vector2(x, top + i * 15 * u)
		var t: String = l[i]
		if i == 0 and who != "":
			at.x += _ink(at, who, ALLY, 0, false, a)
			t = t.substr(who.length())
		_ink(at, t, col, 0, false, a)
	return top - 26 * u if _low else top + h + 26 * u

func _draw_words() -> void:
	var u := fs / 12.0
	var S := size
	if _card():
		var a := clampf(minf((3.2 - _title_t) * 2.0, _title_t), 0, 1)
		var w := UiPaint.width(_title, fs * 3)
		_plaque(Vector2(S.x / 2, S.y * 0.34), _title, CREAM, a, fs * 3)
		var lw := w * 1.5
		_pen.fade(Rect2(S.x / 2 - lw / 2 * a, S.y * 0.34 + 13 * u, lw * a, 1.5 * u), Color(GOLD, a))
		_stud(Vector2(S.x / 2, S.y * 0.34 + 13.7 * u), Vector2(4, 4) * u, a)
	elif _banner_t > 0.0:
		var y := maxf(S.y * 0.25, 76 * u if _low else _end + 34 * u)
		for t in _fold(_banner, fs * 2, S.x - (_wide + 12 * u if _low else 12 * u) * 2):
			_ink(Vector2(S.x / 2, y), t, UiTheme.LIT, fs * 2, true, clampf(_banner_t * 2.0, 0, 1))
			y += 28 * u
	if _low:
		var y := S.y - 50 * u
		if _say_t > 0.0:
			y = minf(y, _speech(S.y - 24 * u, touch.gap * 2 if touch != null else S.x * 0.6, _say[0], _say[1], CREAM, clampf(_say_t * 3.0, 0, 1)))
		if hint != "":
			_speech(y, touch.gap * 2 if touch != null else S.x * 0.6, "", hint, UiTheme.LIT)
	elif not _card() and _banner_t <= 0.0:
		var y := _end + 26 * u
		if hint != "":
			y = _speech(y, S.x - 44 * u, "", hint, UiTheme.LIT)
		if _say_t > 0.0:
			_speech(y, S.x - 44 * u, _say[0], _say[1], CREAM, clampf(_say_t * 3.0, 0, 1))
