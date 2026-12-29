class_name TouchControls
extends Control
## 觸控搖桿與按鍵，也接鍵盤。把操作寫進本機玩家的 PlayerInput，招式直接告訴 Hero。
## 攻擊鍵只回報「按住與否」，輕擊或重擊由角色依按住的時間判斷。
## 畫面分三層：底下是圓盤與圈，中間是圖示，上面是冷卻秒數與招式名稱。

signal edit_done
signal ordered(what: String)     ## 對同伴下指令

const MOUSE_ID := 1000           ## 把真正的滑鼠當成一根手指
const ORDERS := {"follow": ["跟緊", "follow"], "attack": ["進攻", "attack"], "hold": ["守住", "hold"]}      ## 指令 -> 名稱、圖示
const DARK := Color(0.04, 0.038, 0.034)
## 按鍵：離右下角（負的是離左下角）多遠、離底邊多遠、半徑、固定的圖示、固定的名稱。單位是短邊的 1/420
const HOLD := 0.35                ## 按住幾秒算長按：副手鍵換架式，藥品鍵處理傷口
const BASE := {
	"attack": [74, 74, 46, "atk", ""], "block": [172, 48, 31, "block", ""], "roll": [160, 128, 32, "roll", ""], "jump": [82, 172, 31, "jump", ""],
	"s1": [248, 54, 31, "", ""], "s2": [238, 132, 31, "", ""], "s3": [208, 213, 31, "", ""], "s4": [134, 246, 31, "", ""],
	"core": [300, 204, 35, "", ""], "off": [54, 250, 27, "", ""], "use": [324, 124, 30, "use", "剝取"],
	"order": [-46, 218, 25, "order", "指令"], "item": [-116, 226, 25, "t-tonic", ""], "eye": [-182, 198, 25, "eye", "魔眼"],
}
const TALL := {"core": [300, 221], "use": [324, 330], "order": [-46, 270], "item": [-116, 290], "eye": [-46, 340]}      ## 直向時換位置的按鍵；直向的按鍵都縮小一點，才不會壓到搖桿
const BUTT_ICON := {"dao": "butt-dao", "sword": "butt-sword", "greatsword": "butt-greatsword", "spear": "butt-spear", "dagger": "butt-dagger", "bow": "butt-bow", "fist": "butt-fist", "staff": "butt-staff", "relic": "butt-relic"}      ## 沒拿副手時那顆鍵的圖

var input: PlayerInput
var cam: FollowCamera
var player: Hero
var enabled := true
var editing := false             ## 正在調整按鍵位置
var marks: Array = []            ## 操作提示要圈起來的按鍵
var taps: Array = []             ## 走路時也要按得到的一般按鈕（背包、傷勢、補給處），越前面越優先
var skip: Array = []             ## 不要出現的按鍵（試玩版用）
var gap := 0.0                   ## 最底下那排按鍵之間，從畫面正中往兩邊各空多寬。提示與台詞寫在這裡
var _a := 1.0
var _btn := {}                   ## 名稱 -> {c 圓心, r 半徑}
var _stick_c := Vector2.ZERO
var _stick_r := 60.0
var _stick_v := Vector2.ZERO
var _off_t := -1.0               ## 副手鍵按住幾秒了，負的是沒按
var _item_t := -1.0              ## 藥品鍵按住幾秒了，負的是沒按
var _touch := {}                 ## 觸控編號 -> 用途
var _first := -1                 ## 哪一根手指是引擎會變成滑鼠的那一根，-1 是沒有
var _on := {}                    ## 觸控編號 -> 按著的一般按鈕
var _fs := 12
var _area := Vector2.ZERO
var _sel := ""
var _bar: PanelContainer         ## 調整按鍵時上方那一排
var _hint: Label
var _size: HSlider
var _swap_btn: Button
var _quiet := false              ## 正在把滑桿擺到選到的鍵的大小，不是玩家在拖
var _swap := false               ## 等玩家點要對調的另一顆
var _grab := Vector2.ZERO        ## 手指按在鍵的哪裡，拖的時候不會跳一下
var _undo := []                  ## 開始調整前的 [排法, 濃淡]，取消時放回去
var _keys: Control               ## 所有按鍵畫在這一層，濃淡一起調
var _pen: UiPaint
var _over: Control
var _top: UiPaint
var _under: Control
var _low: UiPaint                ## 每格都可能在動的（搖桿、大招的光圈、蓄力的圈）另外畫，動的時候才不用整排按鍵跟著重畫
var _high: UiPaint
var _glow := false               ## 大招集滿了，要畫光圈
var _live_sig := []
var _sig := []                   ## 上次畫的內容，沒變就不重畫
var _body := ""                  ## 腳邊有屍體可以剝、有東西可以撿，剝取鍵才出現。這裡是鍵上的字，空的就是沒有
var _open := 0.0                 ## 指令選單還開著幾秒

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_keys = Control.new()
	_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_keys)
	_pen = UiPaint.new(_keys)
	_over = Control.new()
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_keys.add_child(_over)
	_top = UiPaint.new(_over)
	_high = UiPaint.new(_over)
	_under = Control.new()
	_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_under.show_behind_parent = true
	_keys.add_child(_under)
	_low = UiPaint.new(_under)
	_fade("key_alpha")
	Game.tuned.connect(_fade)

func _fade(k: String) -> void:
	if k == "key_alpha":
		_keys.modulate.a = Game.ratio(k)

func layout(area: Vector2, fs: int) -> void:
	_fs = fs
	_area = area
	_place()
	if editing:
		_build_bar()

## 算出每顆鍵的位置：先照預設，再套用玩家自訂的
func _place() -> void:
	var area := _area
	var fs := _fs
	_a = minf(minf(area.x, area.y) / 420.0, maxf(area.x, area.y) / 746.0)      # 平板與摺疊機接近正方形，照短邊算會太大
	_stick_c = Vector2(96 * _a, area.y - 96 * _a)
	_stick_r = 62 * _a
	_btn = {}
	var tall := area.x < area.y
	var a := _a * (0.86 if tall else 1.0)
	for k in BASE:
		if k in skip:
			continue
		var e: Array = TALL[k] if tall and TALL.has(k) else BASE[k]
		_btn[k] = {"c": Vector2(area.x - e[0] * a if e[0] > 0 else -e[0] * a, area.y - e[1] * a), "r": BASE[k][2] * a}
	for k in ["stick"] + _btn.keys():
		var v := _placed(k)
		if v.is_empty():
			continue
		var c := Vector2(v[0] * area.x, v[1] * area.y)
		if k == "stick":
			_stick_c = c
			_stick_r = 62 * _a * _scale_of(k)
		else:
			_btn[k].c = c
			_btn[k].r *= _scale_of(k)
	gap = area.x / 2
	for b in _btn.keys().filter(func(k): return k != "use").map(func(k): return _btn[k]) + [{"c": _stick_c, "r": _stick_r}]:
		if b.c.y + b.r > area.y - 95 * fs / 12.0:
			gap = minf(gap, absf(b.c.x - area.x / 2) - b.r)
	gap -= 12 * fs / 12.0
	_sig = []
	_live_sig = []

# ---------- 調整按鍵 ----------
const NAMES := {"stick": "搖桿", "attack": "攻擊", "block": "格擋", "roll": "翻滾", "jump": "跳躍", "s1": "招式一", "s2": "招式二", "s3": "招式三", "s4": "招式四",
	"core": "核心技能", "off": "副手", "use": "剝取", "order": "指令", "item": "藥品", "eye": "魔眼"}
const SMALL := 0.6               ## 按鍵大小可以調的倍率
const LARGE := 1.8

func start_edit() -> void:
	editing = true
	_sel = "attack"
	_swap = false
	_undo = [Game.settings.layout.duplicate(true), int(Game.settings.key_alpha)]
	release_all()
	_build_bar()

func _build_bar() -> void:
	if _bar != null:
		_bar.queue_free()
	var tall := _area.x < _area.y
	var u := _fs / 12.0
	_bar = PanelContainer.new()
	_bar.add_theme_stylebox_override("panel", UiTheme.skin("win", maxi(1, int(u)), int(5 * u)))
	var v := VBoxContainer.new()
	_bar.add_child(v)
	_hint = UiTheme.label("", UiTheme.LIT, false)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_hint)
	var g := GridContainer.new()
	g.columns = 1 if tall else 2
	g.add_theme_constant_override("h_separation", int(14 * u))
	v.add_child(g)
	_size = UiTheme.slider(_fs, SMALL * 100, LARGE * 100, 100, _resize)
	g.add_child(UiTheme.slide_row("大小", _fs, _size, 3.0))
	g.add_child(UiTheme.slide_row("濃淡", _fs, UiTheme.slider(_fs, Game.RANGES.key_alpha[0], Game.RANGES.key_alpha[1], Game.settings.key_alpha, func(n): Game.tune("key_alpha", n)), 3.0))
	var b := GridContainer.new()
	b.columns = 3 if tall else 6
	v.add_child(b)
	_swap_btn = UiTheme.choice("對調", _fs, _swap, _ask_swap)
	b.add_child(_swap_btn)
	for e in [["左右相反", _mirror], ["還原這顆", _reset_one], ["全部重設", _reset_layout], ["取消", _cancel_edit], ["完成", _finish_edit]]:
		b.add_child(UiTheme.button(e[0], _fs, e[1]))
	for k in b.get_children():
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_bar)
	var w := minf(_area.x - 16 * u, 44.0 * _fs)
	_bar.custom_minimum_size.x = w
	_bar.reset_size()
	_bar.position = Vector2((_area.x - w) / 2, 6 * u)
	_show_sel()

## 選到的鍵變了、或位置變了：更新說明和大小滑桿
func _show_sel() -> void:
	if _bar == null:
		return
	_quiet = true
	_size.value = _scale_of(_sel) * 100.0
	_quiet = false
	_swap_btn.button_pressed = _swap
	var named := Heroes.teach(player.who, NAMES[_sel]) if player != null else String(NAMES[_sel])
	var say := "選到：%s。拖曳可以移動" % named
	if _swap:
		say = "點另一顆鍵，和「%s」交換位置" % named
	elif not _clash().is_empty():
		say = "紅圈的鍵疊在一起，會按錯"
	_hint.text = say

## 疊在一起的鍵
func _clash() -> Array:
	var l: Array = []
	var all: Array = ["stick"] + _btn.keys()
	for i in all.size():
		for j in i:
			if _center_of(all[i]).distance_to(_center_of(all[j])) < (_radius_of(all[i]) + _radius_of(all[j])) * 0.94:
				l.append_array([all[i], all[j]])
	return l

## 直拿和橫拿的按鍵分開記，不然轉個方向會互相壓到
func _side(k: String) -> String:
	return "tall " + k if _area.x < _area.y else k

## 玩家自訂過的位置與大小：[x 比例, y 比例, 倍率]。沒調過或存檔壞掉就是空的
func _placed(k: String) -> Array:
	var v = Game.settings.layout.get(_side(k))
	return v if v is Array and v.size() == 3 and v.all(func(n): return n is float or n is int) else []

func _store(k: String, c: Vector2, scale: float) -> void:
	_store_all({k: [c, scale]})

## 名稱 -> [圓心, 倍率]。整顆都要留在畫面裡，也不能躲到上方那排按鈕底下
func _store_all(to: Dictionary) -> void:
	var d: Dictionary = Game.settings.layout.duplicate(true)
	for k in to:
		var f := clampf(to[k][1], SMALL, LARGE)
		var edge := Vector2.ONE * _radius_of(k) / _scale_of(k) * f
		var c: Vector2 = to[k][0].clamp(edge, _area - edge)
		if _bar != null and _bar.get_rect().grow(edge.x).has_point(c):
			c.y = _bar.get_rect().end.y + edge.x
		d[_side(k)] = [c.x / _area.x, c.y / _area.y, f]
	Game.settings.layout = d
	_place()
	_show_sel()

func _scale_of(k: String) -> float:
	var v := _placed(k)
	return 1.0 if v.is_empty() else clampf(v[2], SMALL, LARGE)

func _center_of(k: String) -> Vector2:
	return _stick_c if k == "stick" else _btn[k].c

func _radius_of(k: String) -> float:
	return _stick_r if k == "stick" else _btn[k].r

func _resize(n: int) -> void:
	if not _quiet:
		_store(_sel, _center_of(_sel), n / 100.0)

func _ask_swap() -> void:
	_swap = not _swap and _sel != "stick"      # 搖桿比按鍵大得多，換過去一定會疊到
	_show_sel()

## 兩顆鍵交換位置，大小也跟著位置走，整體的排法不變
func _swap_with(k: String) -> void:
	var a := _sel
	var ra := _radius_of(a)
	var rb := _radius_of(k)
	_swap = false
	_store_all({a: [_center_of(k), rb / (ra / _scale_of(a))], k: [_center_of(a), ra / (rb / _scale_of(k))]})

## 左右對翻，給慣用左手的人
func _mirror() -> void:
	var to := {}
	for k in ["stick"] + _btn.keys():
		var c := _center_of(k)
		to[k] = [Vector2(_area.x - c.x, c.y), _scale_of(k)]
	_store_all(to)

func _forget(keys: Array) -> void:
	var d: Dictionary = Game.settings.layout.duplicate(true)
	for k in keys:
		d.erase(_side(k))
	Game.settings.layout = d
	_swap = false
	_place()
	_show_sel()

func _reset_one() -> void:
	_forget([_sel])

func _reset_layout() -> void:
	_forget(["stick"] + _btn.keys())

func _cancel_edit() -> void:
	Game.settings.layout = _undo[0]
	Game.tune("key_alpha", _undo[1])
	_place()
	_finish_edit()

func _finish_edit() -> void:
	editing = false
	if _bar != null:
		_bar.queue_free()
		_bar = null
	Game.set_setting("layout", Game.settings.layout)
	edit_done.emit()

func _edit_pointer(id: int, pressed: bool, p: Vector2) -> void:
	if not pressed:
		_touch.erase(id)
		return
	if _bar.get_rect().has_point(p) or not _touch.is_empty():      # 上方的按鈕自己處理；一次只拖一顆
		return
	var best := ""
	var bd := 1e9
	for k in ["stick"] + _btn.keys():
		var d := p.distance_to(_center_of(k))
		if d < _radius_of(k) * 1.3 and d < bd:
			bd = d
			best = k
	if best == "":
		return
	if _swap:
		if best != "stick" and best != _sel:
			_swap_with(best)
		return
	_sel = best
	_grab = _center_of(best) - p
	_touch[id] = "edit"
	_show_sel()

# ---------- 輸入 ----------
func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:      # 引擎只把最先按下的那根手指變成滑鼠，一般按鈕只認滑鼠：左手推著搖桿時，右手就點不到
		if ev.pressed and _first < 0:
			_first = ev.index
		elif ev.pressed and enabled and input != null:
			_on[ev.index] = _tap_at(ev.position)
		elif not ev.pressed:
			var b = _on.get(ev.index)
			_on.erase(ev.index)
			if ev.index == _first:
				_first = -1
			elif b != null and enabled and not ev.canceled and _tap_at(ev.position) == b:
				_pointer(ev.index, false, _local(ev.position))
				b.pressed.emit()
				return
	if input == null or (not enabled and not editing):
		return
	if editing:
		if ev is InputEventScreenTouch:
			_edit_pointer(ev.index, ev.pressed, _local(ev.position))
		elif ev is InputEventScreenDrag and _touch.get(ev.index, "") == "edit":
			_store(_sel, _local(ev.position) + _grab, _scale_of(_sel))
		elif ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION and ev.button_index == MOUSE_BUTTON_LEFT:
			_edit_pointer(MOUSE_ID, ev.pressed, _local(ev.position))
		elif ev is InputEventMouseMotion and ev.device != InputEvent.DEVICE_ID_EMULATION and _touch.get(MOUSE_ID, "") == "edit":
			_store(_sel, _local(ev.position) + _grab, _scale_of(_sel))
		return
	if ev is InputEventScreenTouch:
		_pointer(ev.index, ev.pressed, _local(ev.position))
	elif ev is InputEventScreenDrag:
		_moved(ev.index, _local(ev.position), ev.relative)
	elif ev is InputEventMouse and ev.device == InputEvent.DEVICE_ID_EMULATION:
		pass      # 觸控自動產生的滑鼠事件只給選單按鈕用，這裡不重複處理
	elif ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			_pointer(MOUSE_ID, ev.pressed, _local(ev.position))
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam.zoom(0.92)
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam.zoom(1.08)
	elif ev is InputEventMouseMotion:
		if _touch.has(MOUSE_ID):
			_moved(MOUSE_ID, _local(ev.position), ev.relative)
	elif ev is InputEventKey and not ev.echo:
		_key(ev.keycode, ev.pressed)

func _key(code: int, pressed: bool) -> void:
	var k := KeyMap.find(code)
	var at := ["follow", "advance", "hold"].find(k)
	if at >= 0 and pressed and _crew():
		ordered.emit(ORDERS.keys()[at])
	if not BASE.has(k) or k in skip:
		return
	if pressed:
		_press(k)
	else:
		_let_go(k)

## 手指底下的一般按鈕，沒有就是 null
func _tap_at(p: Vector2) -> BaseButton:
	for b in taps:
		if b.is_visible_in_tree() and not b.disabled and Rect2(Vector2.ZERO, b.size).has_point(b.get_global_transform_with_canvas().affine_inverse() * p):
			return b
	return null

func _local(p: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * p

## 有沒有聽自己指令的同伴
func _crew() -> bool:
	return player != null and not player.world.buddies.is_empty()

## 現在看得到、按得到的鍵
func _shown(k: String) -> bool:
	return editing or (k != "use" or _body != "") and (k != "order" or _crew()) and (k != "eye" or player == null or player.can_eye()) and not _under_orders(k)

## 指令選單打開時，被選項蓋到的鍵先收起來
func _under_orders(k: String) -> bool:
	if _open > 0.0 and k != "order":
		for i in ORDERS.size():
			if _order_c(i).distance_to(_btn[k].c) < _btn.order.r + _btn[k].r:
				return true
	return false

## 指令選單第 i 個選項的圓心：從指令鍵往畫面中央排開
func _order_c(i: int) -> Vector2:
	var b: Dictionary = _btn.order
	return b.c + Vector2((1.0 if b.c.x < _area.x / 2 else -1.0) * b.r * 2.5 * (i + 1), 0)

## 按鍵 k 上面是哪一招
func art_at(k: String) -> String:
	match k:
		"core": return player.core_id()
		"off": return "off:" + player.off_id()
		"s1", "s2", "s3", "s4": return player.profile.growth.slots()[int(k[1]) - 1]
	return ""

func _press(k: String) -> void:
	match k:
		"attack":
			input.attack = true
			input.tapped = true
		"block": input.block = true
		"core": input.ult = true
		"roll": input.roll = 0.28
		"jump": input.jump = 0.22
		"eye": input.eye = 0.28
		"item": _item_t = 0.0
		"use": input.use = 0.28
		"off":
			if player != null and not player.poses().is_empty():      # 學了架式：放開才出副手，按久一點是換架式
				_off_t = 0.0
			else:
				input.swap = 0.28
		"order": _open = 0.0 if _open > 0.0 else 4.0
		_:
			input.art = int(k[1]) - 1
			input.held = input.art

func _let_go(k: String) -> void:
	match k:
		"attack": input.attack = false
		"block": input.block = false
		"core": input.ult = false
		"off":
			if _off_t >= 0.0:
				input.swap = 0.28
			_off_t = -1.0
		"item":
			if _item_t >= 0.0 and not input.tend:
				input.item = 0.28
			_item_t = -1.0
			input.tend = false
		"s1", "s2", "s3", "s4":
			if input.held == int(k[1]) - 1:      # 放開的是最後按下的那一顆
				input.held = -1

## 一根手指按下或放開。每根手指從按下到放開只做一件事
func _pointer(id: int, pressed: bool, p: Vector2) -> void:
	if not pressed:
		var was: String = _touch.get(id, "")
		_touch.erase(id)
		if was == "stick":
			_stick_v = Vector2.ZERO
		_let_go(was)
		return
	var use := "cam"
	for k in _btn:
		if p.distance_to(_btn[k].c) < _btn[k].r * 1.12 and _shown(k):
			use = k
	if _open > 0.0:
		for i in ORDERS.size():
			if p.distance_to(_order_c(i)) < _btn.order.r * 1.2:
				use = "pick"
				_open = 0.0
				ordered.emit(ORDERS.keys()[i])
	if use == "cam" and p.distance_to(_stick_c) < _stick_r * 2.0 and not _touch.values().has("stick"):
		use = "stick"
	_touch[id] = use
	if use == "stick":
		_set_stick(p)
	elif _btn.has(use):
		_press(use)

func _moved(id: int, p: Vector2, rel: Vector2) -> void:
	var use: String = _touch.get(id, "")
	if use == "stick":
		_set_stick(p)
	elif use == "cam":
		# 換算成與螢幕解析度無關的距離；單次跳太遠的當作雜訊丟掉
		var d := rel / _a
		if d.length() < 80.0:
			cam.drag(d)

func _set_stick(p: Vector2) -> void:
	var d := (p - _stick_c) / _stick_r
	if d.length() > 1.0:
		d = d.normalized()
	_stick_v = d

func release_all() -> void:
	_touch.clear()
	if _first >= 0:      # 左手還按著搖桿時開了選單：當作那根手指已經放開，下一根手指才會變成滑鼠，選單裡的按鈕才點得到
		var up := InputEventScreenTouch.new()
		up.index = _first
		up.canceled = true
		_first = -1
		Input.parse_input_event(up)
	_off_t = -1.0
	_item_t = -1.0
	_open = 0.0
	_stick_v = Vector2.ZERO
	if input != null:
		input.attack = false
		input.block = false
		input.ult = false
		input.tend = false
		input.held = -1
		input.move = Vector2.ZERO

func _process(dt: float) -> void:
	if input == null:
		return
	_open = maxf(0.0, _open - dt) if _crew() else 0.0
	if _off_t >= 0.0:
		_off_t += dt
		if _off_t > HOLD:
			_off_t = -1.0
			input.pose = 0.28
	if _item_t >= 0.0:
		_item_t += dt
		if _item_t > HOLD:
			input.tend = true
	var held := func(id: String) -> float: return float(Input.is_key_pressed(KeyMap.code(id)))
	var kb := Vector2(held.call("right") - held.call("left"), held.call("up") - held.call("down"))
	var v := Vector2(_stick_v.x, -_stick_v.y)
	if kb != Vector2.ZERO:
		v = kb.normalized()
	input.move = v if enabled and not editing else Vector2.ZERO
	if visible and player != null:
		_refresh()

# ---------- 畫面 ----------
## 有東西變了才重畫
func _refresh() -> void:
	var p := player
	var g: Growth = p.profile.growth
	var near = null if not p.alive() else p.body_at if p.state == "carve" else p.world.hand_near(p)
	_body = "" if near == null else Forage.ACT[near.kind] if near is Forage else NAMES.use
	var sig := [_touch.values(), editing, _sel, _body, _open > 0.0, p.world.buddies[0].order if _crew() else "", g.main, p.off_id(), p.core_id(), g.slots().hash(), p.charge if p.state in ["heal", "tend", "carve"] else float(p.charge > 0.0), p.charge_stage, int(p.ult), ceili(p.mp / 4.0), p.st > 0.0, p.art,
		p.buffs.has("flow"), p.buffs.has("read"), p.ammo(), p.profile.count("tonic"), p.state, p.wounds.plan(true), p.eye_on, p.eye_lock > 0.0, p.can_eye(), marks, Engine.get_process_frames() / 3 if not marks.is_empty() else 0]
	for k in p.cds:
		sig.append(ceili(p.cds[k][0] * 10.0))
	var bar := p.hold_bar()      # 按住中的進度，還有第二段可以點的招
	sig.append_array([input.held, input.ult, roundi(bar.get("k", -1.0) * 50.0), bar.get("full", false)])
	for id in g.slots() + [p.core_id()]:
		var re := _again(id)
		if not re.is_empty():
			sig.append_array([id, Engine.get_process_frames() / 3])
	if sig != _sig:
		_sig = sig
		_paint()
		_live_sig = []
	var live := [_stick_v, p.charge, p.charge_stage, Engine.get_process_frames() / 3 if _glow else 0]
	if live != _live_sig:
		_live_sig = live
		_paint_live()

func _paint_live() -> void:
	var a := _a
	var p := player
	_low.begin()
	_high.begin()
	_low.disc(_stick_c, _stick_r, Color(DARK, 0.30))
	_low.ring(_stick_c, _stick_r, 1.25 * a, Color(UiTheme.GOLD, 0.45))
	var kc := _stick_c + _stick_v * _stick_r * 0.62
	_low.disc(kc, 23 * a, Color(DARK, 0.72))
	_low.ring(kc, 23 * a, 1.25 * a, Color(UiTheme.GOLD, 0.8))
	_low.ring(kc, 17 * a, 1.0 * a, Color(UiTheme.GOLD, 0.3))
	if _glow:      # 集滿了，一圈一圈發光
		var wave := fmod(Time.get_ticks_msec() * 0.001, 1.2) / 1.2
		_low.ring(_btn.core.c, _btn.core.r + 9.0 * wave * a, 2.5 * a, Color(UiTheme.LIT, 0.9 * (1.0 - wave)))
	if _btn.has("attack") and _shown("attack") and p.state != "carve" and (p.charge > 0.0 or p.charge_stage > 0):
		_high.ring(_btn.attack.c, _btn.attack.r - 4 * a, 3 * a, UiTheme.LIT, p.charge)

## 這一招放出去的東西還在、或是連續的招放開之後還來得及接，可以再點一下：回傳它的 recast（見 Holds），不能就是空的
func _again(id: String) -> Dictionary:
	if id == "" or id.begins_with("off:"):
		return {}
	var a := player.spec(id)
	if not a.has("recast") or not player.renew(a):
		return {}
	return {} if a.recast.get("how", "") != "" and player.pressing(id) else a.recast      # 按著的時候它自己會接，不用再提醒

## 這一招現在特別值得按：拔刀免蓄勢，或格擋後變強的招
func _hot(id: String) -> bool:
	if id == "" or id.begins_with("off:"):
		return false
	var a := player.def_of(id)
	return a.has("read") and player.buffs.has("read") or a.tag.has("iai") and player.buffs.has("flow")

func _paint() -> void:
	var a := _a
	var pen := _pen
	pen.begin()
	_top.begin()
	_glow = false
	if editing:
		if _sel == "stick":
			pen.ring(_stick_c, _stick_r + 4 * a, 2 * a, UiTheme.LIT)
		for k in _clash():
			pen.ring(_center_of(k), _radius_of(k) + 7 * a, 2.5 * a, UiTheme.RED)
	var wave := fmod(Time.get_ticks_msec() * 0.001, 1.2) / 1.2
	for k in marks:
		if k == "stick" or _btn.has(k):
			pen.ring(_center_of(k), (_stick_r if k == "stick" else float(_btn[k].r)) + (2.0 + 16.0 * wave) * a, 4 * a, Color(UiTheme.LIT, 1.0 - wave))
	for k in _btn:
		if _shown(k):
			_button(k, wave)
	if _open > 0.0:      # 指令選單
		var now: String = player.world.buddies[0].order
		for i in ORDERS.size():
			var id: String = ORDERS.keys()[i]
			_disc(_order_c(i), _btn.order.r, ORDERS[id][1], ORDERS[id][0], id == now, UiTheme.LIT if id == now else UiTheme.INK)

## 一顆圓鍵：底、圖示、金屬框、下面的字。weak 是現在不能用，core 是核心技能的粗框
func _disc(c: Vector2, r: float, pic: String, name: String, on: bool, col: Color, weak: bool = false, core: bool = false) -> void:
	if UiTheme.has_pic("hud-" + pic):
		pic = "hud-" + pic
	var gray := Color(0.46, 0.46, 0.48, 0.80)
	_pen.icon("_plate", c, r, Color(1, 1, 1, 0.45 if pic == "" else 0.92))
	if UiTheme.has_pic(pic):
		_pen.icon(pic, c, r, gray if weak else Color.WHITE)
	elif pic != "":
		_pen.icon(pic, c, r * 0.66, col)
	_pen.icon("_ringc" if core else "_ring", c, r * 1.05, gray if weak else (Color(1.25, 1.2, 1.05) if on else Color.WHITE))
	if name != "":
		_top.text(c + Vector2(0, r + _fs * 0.95), name, _fs, col, true)

func _button(k: String, wave: float) -> void:
	var a := _a
	var pen := _pen
	var p := player
	var c: Vector2 = _btn[k].c
	var r: float = _btn[k].r
	var id := art_at(k)
	var pic: String = BASE[k][3]
	var name: String = BASE[k][4]
	var melee: bool = p.wdef().type == "melee"
	var on: bool = _touch.values().has(k) or id != "" and p.art == id
	var weak := false
	var fill := -1.0
	match k:
		"attack":
			pic = "atk-" + p.weapon_id()
			if not melee:
				name = "%d 支" % p.ammo()
				weak = p.ammo() <= 0
		"block":
			weak = not melee
			if p.has_shield():
				pic = "w-shield"
		"item":
			var todo: Array = p.wounds.plan(true)
			name = "蜜鹽角 %d" % p.profile.count("tonic")
			weak = p.profile.count("tonic") <= 0
			if p.state == "tend":
				name = Wounds.DEFS[p.tending[0]].act + "中"
				pic = "t-" + p.tending[1]
				weak = false
			elif not todo.is_empty():      # 有傷要處理：旁邊掛上要用的那一件，缺的是暗的
				var at := c + Vector2(r, -r) * 0.86
				pen.icon("hud-t-" + (todo[1] if todo[1] != "" else Wounds.DEFS[todo[0]].fix[0]), at, r * 0.62, Color.WHITE if todo[1] != "" else Color(0.5, 0.5, 0.5, 0.8))
				_top.ring(at, r * 0.62, 1.6 * a, UiTheme.LIT if todo[1] != "" else UiTheme.RED)
			fill = p.charge if p.state in ["heal", "tend"] else -1.0
		"eye":
			on = on or p.eye_on
			fill = p.mp / 100.0
			weak = p.eye_lock > 0.0 or p.mp < 12.0 and not p.eye_on
		"use":
			name = _body if _body != "" else name
			fill = p.charge if p.state == "carve" else -1.0
		"order":
			if _crew() and _open <= 0.0:
				pic = ORDERS[p.world.buddies[0].order][1]
				name = ORDERS[p.world.buddies[0].order][0]
		"off":
			pic = Arts.OFFS[p.off_id()].icon if p.off_id() != "" else BUTT_ICON[p.weapon_id()]
			name = Arts.OFFS[p.off_id()].name if p.off_id() != "" else Arts.BUTT[p.weapon_id()][0]
			weak = p.blocked(id) != ""
		"core":
			pic = id
			name = "" if id == "" else Arts.name_of(p.profile.growth.main, id)
			fill = p.ult / p.core_cost() if p.ult < p.core_cost() else -1.0
			weak = fill >= 0.0 or id != "" and p.blocked(id) != ""
		"s1", "s2", "s3", "s4":
			pic = id
			name = "空" if id == "" else Arts.name_of(p.profile.growth.main, id)
			weak = id == "" or p.blocked(id) != ""
	var hot := _hot(id)
	if hot:
		weak = false
	var slot: bool = k == "core" or k in ["s1", "s2", "s3", "s4"]
	var holdy: bool = slot and p.touch_of(id) != ""      # 按住、放開才出手的招
	var again := _again(id) if slot else {}      # 第二段可以點了
	if not again.is_empty():
		name = again.get("name", "再點一下")
		weak = p.blocked(id) != ""
		fill = -1.0
	var col := Color(UiTheme.DIM, 0.5) if weak else (UiTheme.LIT if k == "core" or on else UiTheme.INK)
	_disc(c, r, pic, name, on, col, weak, k == "core")
	if k == "core" and again.is_empty():
		_glow = fill < 0.0 and id != "" and not weak
	if fill >= 0.0:
		_top.ring(c, r - 2.4 * a, 2.5 * a, UiTheme.LIT if k != "eye" else UiTheme.BLUE, fill)
	if k == "attack" and p.state != "carve" and (p.charge > 0.0 or p.charge_stage > 0):
		for i in p.charge_max:      # 蓄力段數：每段一格，蓄滿的點亮
			var pc := c + Vector2((i - (p.charge_max - 1) / 2.0) * 15 * a, -r - 10 * a)
			pen.diamond(pc, Vector2(5, 5) * a, DARK)
			pen.diamond(pc, Vector2(3.6, 3.6) * a, UiTheme.LIT if i < p.charge_stage else Color("4a4232"))
	if hot:
		pen.ring(c, r + 3.5 * a, 2.5 * a, UiTheme.LIT)
	if editing and k == _sel:
		pen.ring(c, r + 4 * a, 2 * a, UiTheme.LIT)
	if not again.is_empty():      # 亮框一圈一圈往外，外圈是還剩多久
		pen.ring(c, r + (4.0 + 7.0 * wave) * a, 2.5 * a, Color(UiTheme.LIT, 0.95 * (1.0 - wave)))
		_top.ring(c, r + 3.5 * a, 3 * a, UiTheme.LIT, clampf(p.buffs[again.buff] / again.T, 0.0, 1.0))
	var bar := p.hold_bar() if slot and id != "" and (p.pressing(id) or k == "core" and p.state == "iai") else {}
	if not bar.is_empty():      # 按住中：外圈是蓄了多少、還能撐多久
		_top.ring(c, r + 3.5 * a, 3.5 * a, Color(DARK, 0.7))
		_top.ring(c, r + 3.5 * a, 3 * a, UiTheme.LIT if bar.full else UiTheme.GOLD, bar.k)
	if p.cds.has(id) and not hot and again.is_empty():
		var cd: Array = p.cds[id]
		_top.disc(c, r - 1.5 * a, Color(0.02, 0.02, 0.02, 0.62))
		_top.ring(c, r - 2.2 * a, 2.5 * a, UiTheme.GOLD, 1.0 - cd[0] / cd[1])
		_top.text(c + Vector2(0, _fs * (0.3 if holdy else 0.5)), "%.1f" % cd[0] if cd[0] < 3.0 else str(ceili(cd[0])), _fs * 3 / 2, UiTheme.INK, true)
	if holdy:      # 「長按」兩個字壓在圖示的下緣。放在鍵外面會蓋到隔壁鍵的名字，鍵的位置又是玩家自己擺的
		var z := maxi(9, roundi(_fs * 0.92))
		var at := c + Vector2(0, r * 0.62)
		var box := Rect2(at - Vector2(z * 1.35, z * 0.68), Vector2(z * 2.7, z * 1.36))
		_top.rect(box, Color(DARK, 0.9))
		_top.rect(Rect2(box.position, Vector2(box.size.x, 1.2 * a)), UiTheme.GOLD)
		_top.rect(Rect2(box.position + Vector2(0, box.size.y - 1.2 * a), Vector2(box.size.x, 1.2 * a)), UiTheme.GOLD)
		_top.text(at + Vector2(0, z * 0.37), Holds.BADGE, z, UiTheme.LIT, true)
