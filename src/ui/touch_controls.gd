class_name TouchControls
extends Control
## 觸控搖桿與按鍵，也接鍵盤。把操作寫進本機玩家的 PlayerInput。
## 攻擊鍵只回報「按住與否」，輕擊或重擊由角色依按住的時間判斷。

var input: PlayerInput
var cam: FollowCamera
var player: PlayerActor
var enabled := true
var _a := 1.0
var _btn := {}                   ## 名稱 -> {c 圓心, r 半徑, col 底色}
var _stick_c := Vector2.ZERO
var _stick_r := 60.0
var _stick_v := Vector2.ZERO
var _touch := {}                 ## 觸控編號 -> 用途
var _fs := 12
var editing := false             ## 正在調整按鍵位置
var _area := Vector2.ZERO
var _sel := ""
var _bar: HBoxContainer
var _pen: UiPaint
var _sig := []                   ## 上次畫的內容，沒變就不重畫
var _body := false               ## 腳邊有屍體可以剝，剝取鍵才出現
var marks: Array = []            ## 操作提示要圈起來的按鍵
var _open := 0.0                 ## 指令選單還開著幾秒
const ORDERS := {"follow": ["跟緊", "follow", Color("3f5244")], "attack": ["進攻", "attack", Color("8e2b20")], "hold": ["守住", "block", Color("5a5540")]}      ## 指令 -> 名稱、圖示、底色

signal edit_done
signal ordered(what: String)     ## 對同伴下指令

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pen = UiPaint.new(self)

func layout(area: Vector2, fs: int) -> void:
	_fs = fs
	_area = area
	_a = min(area.x, area.y) / 420.0
	var a := _a
	_stick_c = Vector2(96 * a, area.y - 96 * a)
	_stick_r = 62 * a
	_btn = {
		"attack": {"c": Vector2(area.x - 74 * a, area.y - 74 * a), "r": 49 * a, "label": "攻擊", "col": Color("8e2b20")},
		"block": {"c": Vector2(area.x - 171 * a, area.y - 50 * a), "r": 35 * a, "label": "格擋", "col": Color("5a5540")},
		"roll": {"c": Vector2(area.x - 158 * a, area.y - 132 * a), "r": 35 * a, "label": "翻滾", "col": Color("3f5244")},
		"jump": {"c": Vector2(area.x - 78 * a, area.y - 169 * a), "r": 35 * a, "label": "跳躍", "col": Color("3b4f63")},
		"eye": {"c": Vector2(area.x - 238 * a, area.y - 102 * a), "r": 31 * a, "label": "魔眼", "col": Color("5b2338")},
		"ult": {"c": Vector2(area.x - 226 * a, area.y - 176 * a), "r": 36 * a, "label": "次元斬", "col": Color("27407e")},
		"item": {"c": Vector2(area.x - 143 * a, area.y - 211 * a), "r": 28 * a, "label": "繃帶", "col": Color("33302a")},
		"use": {"c": Vector2(area.x - 258 * a, area.y - 44 * a), "r": 28 * a, "label": "剝取", "col": Color("6b4a1e")},
		"swap": {"c": Vector2(area.x - 48 * a, area.y - 246 * a), "r": 28 * a, "label": "換武器", "col": Color("33302a")},
		"order": {"c": Vector2(48 * a, area.y - 218 * a), "r": 28 * a, "label": "指令", "col": Color("33302a")},
	}
	# 套用玩家自訂的位置與大小
	var custom: Dictionary = Game.settings.get("layout", {})
	for k in custom:
		var v: Array = custom[k]
		if v.size() != 3:
			continue
		var c := Vector2(float(v[0]) * area.x, float(v[1]) * area.y)
		if k == "stick":
			_stick_c = c
			_stick_r = 62 * a * float(v[2])
		elif _btn.has(k):
			_btn[k].c = c
			_btn[k].r = _btn[k].r * float(v[2])
	if editing:
		_build_bar()
	_sig = []

# ---------- 調整按鍵位置 ----------
func start_edit() -> void:
	editing = true
	_sel = "attack"
	release_all()
	_build_bar()

func _build_bar() -> void:
	if _bar != null:
		_bar.queue_free()
	_bar = HBoxContainer.new()
	_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bar.position.y = 8 * _fs / 12.0
	for e in [["縮小", func(): _scale_sel(0.9)], ["放大", func(): _scale_sel(1.1)], ["全部重設", _reset_layout], ["完成", _finish_edit]]:
		var b := Button.new()
		b.text = e[0]
		b.custom_minimum_size = Vector2(_fs * 4.5, _fs * 2.8)
		b.pressed.connect(e[1])
		_bar.add_child(b)
	add_child(_bar)

func _custom() -> Dictionary:
	return Game.settings.get("layout", {}).duplicate(true)

func _store(k: String, c: Vector2, scale: float) -> void:
	var d := _custom()
	d[k] = [clampf(c.x / _area.x, 0.03, 0.97), clampf(c.y / _area.y, 0.05, 0.95), clampf(scale, 0.6, 1.8)]
	Game.settings.layout = d
	layout(_area, _fs)

func _scale_of(k: String) -> float:
	var v = Game.settings.get("layout", {}).get(k)
	return float(v[2]) if v != null else 1.0

func _center_of(k: String) -> Vector2:
	return _stick_c if k == "stick" else _btn[k].c

func _scale_sel(f: float) -> void:
	if _sel != "":
		_store(_sel, _center_of(_sel), _scale_of(_sel) * f)

func _reset_layout() -> void:
	Game.settings.layout = {}
	layout(_area, _fs)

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
	if p.y < _fs * 4.0:      # 上方那排按鈕交給按鈕自己處理
		return
	var best := ""
	var bd := 1e9
	for k in ["stick"] + _btn.keys():
		var d := p.distance_to(_center_of(k))
		var r: float = _stick_r if k == "stick" else _btn[k].r
		if d < r * 1.3 and d < bd:
			bd = d
			best = k
	if best != "":
		_sel = best
		_touch[id] = "edit"

const MOUSE_ID := 1000           ## 把真正的滑鼠當成一根手指

func _input(ev: InputEvent) -> void:
	if input == null or (not enabled and not editing):
		return
	if editing:
		if ev is InputEventScreenTouch:
			_edit_pointer(ev.index, ev.pressed, _local(ev.position))
		elif ev is InputEventScreenDrag and _touch.get(ev.index, "") == "edit":
			_store(_sel, _local(ev.position), _scale_of(_sel))
		elif ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION and ev.button_index == MOUSE_BUTTON_LEFT:
			_edit_pointer(MOUSE_ID, ev.pressed, _local(ev.position))
		elif ev is InputEventMouseMotion and ev.device != InputEvent.DEVICE_ID_EMULATION and _touch.get(MOUSE_ID, "") == "edit":
			_store(_sel, _local(ev.position), _scale_of(_sel))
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
		match ev.keycode:
			KEY_J: input.attack = ev.pressed
			KEY_K: input.block = ev.pressed
			KEY_R: input.ult = ev.pressed
			KEY_SPACE:
				if ev.pressed: input.jump = 0.22
			KEY_SHIFT:
				if ev.pressed: input.roll = 0.28
			KEY_E:
				if ev.pressed: input.eye = 0.28
			KEY_H:
				if ev.pressed: input.item = 0.28
			KEY_F:
				if ev.pressed: input.use = 0.28
			KEY_Q:
				if ev.pressed: input.swap = 0.28
			KEY_1, KEY_2, KEY_3:
				if ev.pressed and _crew(): ordered.emit(ORDERS.keys()[ev.keycode - KEY_1])

func _local(p: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * p

## 有沒有聽自己指令的同伴
func _crew() -> bool:
	return player != null and not player.world.buddies.is_empty()

## 指令選單第 i 個選項的圓心：從指令鍵往畫面中央排開
func _order_c(i: int) -> Vector2:
	var b: Dictionary = _btn.order
	return b.c + Vector2((1.0 if b.c.x < _area.x / 2 else -1.0) * b.r * 2.35 * (i + 1), 0)

## 一根手指按下或放開。每根手指從按下到放開只做一件事
func _pointer(id: int, pressed: bool, p: Vector2) -> void:
	if pressed:
		var use := "cam"
		for k in _btn:
			if p.distance_to(_btn[k].c) < _btn[k].r * 1.15 and (k != "use" or _body) and (k != "order" or _crew()):
				use = k
		if _open > 0.0:
			for i in ORDERS.size():
				if p.distance_to(_order_c(i)) < _btn.order.r * 1.15:
					use = "pick"
					_open = 0.0
					ordered.emit(ORDERS.keys()[i])
		if use == "cam" and p.distance_to(_stick_c) < _stick_r * 2.0 and not _touch.values().has("stick"):
			use = "stick"
		_touch[id] = use
		match use:
			"attack": input.attack = true
			"block": input.block = true
			"roll": input.roll = 0.28
			"jump": input.jump = 0.22
			"eye": input.eye = 0.28
			"ult": input.ult = true
			"item": input.item = 0.28
			"swap": input.swap = 0.28
			"use": input.use = 0.28
			"order": _open = 0.0 if _open > 0.0 else 4.0
			"stick": _set_stick(p)
	else:
		var use: String = _touch.get(id, "")
		_touch.erase(id)
		match use:
			"attack": input.attack = false
			"block": input.block = false
			"ult": input.ult = false
			"stick": _stick_v = Vector2.ZERO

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
	_open = 0.0
	_stick_v = Vector2.ZERO
	if input != null:
		input.attack = false
		input.block = false
		input.ult = false
		input.move = Vector2.ZERO

func _process(dt: float) -> void:
	if input == null:
		return
	_open = maxf(0.0, _open - dt) if _crew() else 0.0
	var kb := Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_S)))
	var v := Vector2(_stick_v.x, -_stick_v.y)
	if kb != Vector2.ZERO:
		v = kb.normalized()
	input.move = v if enabled and not editing else Vector2.ZERO
	if visible:
		_refresh()

## 畫面上的東西有變才重畫
func _refresh() -> void:
	_body = player != null and player.alive() and (player.state == "carve" or player.world.corpse_near(player) != null)
	var sig := [_body, _open > 0.0, player.world.buddies[0].order if _crew() else "", _stick_v, _touch.values(), editing, _sel, marks, Engine.get_process_frames() / 2 if marks.size() > 0 else 0]
	if player != null:
		sig.append_array([player.profile.weapon(), player.is_loaded(), player.ammo(), player.profile.count("bandage"), roundi(player.mp), player.eye_on, player.eye_lock > 0.0, player.charge, player.charge_stage, int(player.ult), Engine.get_process_frames() / 3 if player.ult >= 100.0 and player.who == "ryohaku" else 0])
	if sig != _sig:
		_sig = sig
		_paint()

func _paint() -> void:
	var a := _a
	var pen := _pen
	pen.begin()
	# 搖桿：像羅盤的外圈
	pen.disc(_stick_c, _stick_r, Color(UiTheme.BG, 0.26))
	pen.ring(_stick_c, _stick_r, 2 * a, Color(UiTheme.INK, 0.30))
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2)
		var half := Vector2(3, 1.5) * a if i % 2 == 0 else Vector2(1.5, 3) * a
		pen.rect(Rect2(_stick_c + d * (_stick_r - 6 * a) - half, half * 2.0), Color(UiTheme.INK, 0.55))
	var kc := _stick_c + _stick_v * _stick_r * 0.62
	pen.disc(kc, 24 * a, Color(UiTheme.BG, 0.65))
	pen.disc(kc, 19 * a, Color(UiTheme.OLIVE, 0.85))
	pen.ring(kc, 24 * a, 2 * a, Color(UiTheme.INK, 0.6))
	if editing:
		if _sel == "stick":
			pen.ring(_stick_c, _stick_r + 4 * a, 3 * a, UiTheme.YELLOW)
		var hint := "拖曳按鍵調整位置，點選後可放大縮小"
		var hw := UiPaint.width(hint, _fs)
		pen.rect(Rect2(_area.x / 2 - hw / 2 - _fs * 0.4, _fs * 4.3, hw + _fs * 0.8, _fs * 1.5), Color(UiTheme.BG, 0.9))
		pen.text(Vector2(_area.x / 2 - hw / 2, _fs * 5.4), hint, _fs, UiTheme.YELLOW, false, 1.0, Color.TRANSPARENT)
	for k in marks:
		var wave := fmod(Time.get_ticks_msec() * 0.001, 1.1) / 1.1
		pen.ring(_center_of(k), (_stick_r if k == "stick" else float(_btn[k].r)) + (2.0 + 16.0 * wave) * a, 4 * a, Color(UiTheme.YELLOW, 1.0 - wave))
	var melee := true
	var w := {}
	if player != null:
		w = player.wdef()
		melee = w.type == "melee"
	for k in _btn:
		if k == "ult" and player != null and player.who != "ryohaku":
			continue
		if (k == "use" and not _body or k == "order" and not _crew()) and not editing:
			continue
		var b: Dictionary = _btn[k]
		var icon: String = "rift" if k == "ult" else k
		var label := ""
		var off := false
		var fill := -1.0
		if player != null:
			if k == "attack" and not melee:
				icon = "bow"
				label = "" if (w.type == "bow" or player.is_loaded()) else "裝填"
				if player.ammo() <= 0 and not player.is_loaded():
					off = true
			elif k == "block" and not melee:
				off = true
			elif k == "item":
				label = str(player.profile.count("bandage"))
				off = player.profile.count("bandage") <= 0
			elif k == "order":
				var o: Array = ORDERS[player.world.buddies[0].order if _crew() else "follow"]
				icon = o[1] if _open <= 0.0 else "order"
				label = o[0] if _open <= 0.0 else "指令"
			elif k == "use":
				label = "剝取"
				if player.state == "carve":
					fill = player.charge
			elif k == "ult":
				fill = player.ult / 100.0
				off = player.ult < 100.0
			elif k == "eye":
				fill = player.mp / 100.0
				off = player.eye_lock > 0.0 or (player.mp < 12.0 and not player.eye_on)
		var on: bool = _touch.values().has(k) or (k == "eye" and player != null and player.eye_on)
		var col: Color = b.col
		if off:
			col = Color("2a2620")
		pen.disc(b.c, b.r, Color(UiTheme.BG, 0.62))
		pen.disc(b.c, b.r - 4 * a, Color(col.lightened(0.25) if on else col, 0.80))
		pen.ring(b.c, b.r, 2 * a, Color(UiTheme.INK, 0.75 if on else 0.38))
		if k == "ult" and not off and player != null:      # 滿了會一圈一圈發光
			var wave := fmod(Time.get_ticks_msec() * 0.001, 1.4) / 1.4
			pen.ring(b.c, b.r + 9.0 * wave * a, 3 * a, Color(0.62, 0.80, 1.0, 0.9 * (1.0 - wave)))
			pen.disc(b.c, b.r - 4 * a, Color(0.36, 0.55, 1.0, 0.35 + 0.15 * sin(Time.get_ticks_msec() * 0.005)))
		if fill >= 0.0:
			pen.ring(b.c, b.r - 3 * a, 4 * a, Color("6fb7ee") if not off else UiTheme.DIM, fill)
		if k == "attack" and player != null and player.state != "carve" and (player.charge > 0.0 or player.charge_stage > 0):
			pen.ring(b.c, b.r - 5 * a, 5 * a, UiTheme.YELLOW, player.charge)
			var n := player.charge_max      # 蓄力段數：每段一格，蓄滿的塗黃
			for i in n:
				var pc: Vector2 = b.c + Vector2((i - (n - 1) / 2.0) * 16 * a, -b.r - 12 * a)
				pen.rect(Rect2(pc - Vector2(6, 6) * a, Vector2(12, 12) * a), UiTheme.BG)
				pen.rect(Rect2(pc - Vector2(4, 4) * a, Vector2(8, 8) * a), UiTheme.YELLOW if i < player.charge_stage else Color("3a342a"))
		if editing and k == _sel:
			pen.ring(b.c, b.r + 4 * a, 3 * a, UiTheme.YELLOW)
		pen.icon(icon, b.c, maxf(1.0, roundf(b.r * 1.05 / 14.0)), UiTheme.DIM if off else (Color("ff5a5a") if k == "eye" and on else UiTheme.INK.darkened(0.12)))
		if label != "":
			var lw := UiPaint.width(label, _fs)
			var lp: Vector2 = b.c + (Vector2(b.r * 0.62, b.r * 0.80) if k == "item" else Vector2(-lw / 2, b.r + _fs * 0.9))
			pen.rect(Rect2(lp + Vector2(-_fs * 0.2, -_fs * 0.9), Vector2(lw + _fs * 0.4, _fs * 1.15)), Color(UiTheme.BG, 0.85))
			pen.text(lp, label, _fs, UiTheme.DIM if off else UiTheme.INK, false, 1.0, Color.TRANSPARENT)
	if _open > 0.0:      # 指令選單
		var now: String = player.world.buddies[0].order
		for i in ORDERS.size():
			var id: String = ORDERS.keys()[i]
			var o: Array = ORDERS[id]
			var c := _order_c(i)
			var r: float = _btn.order.r
			pen.disc(c, r, Color(UiTheme.BG, 0.75))
			pen.disc(c, r - 4 * a, Color(o[2], 0.92))
			pen.ring(c, r, 2 * a, UiTheme.YELLOW if id == now else Color(UiTheme.INK, 0.6))
			pen.icon(o[1], c, maxf(1.0, roundf(r * 1.05 / 14.0)), UiTheme.INK)
			var lw := UiPaint.width(o[0], _fs)
			var lp := c + Vector2(-lw / 2, r + _fs * 0.9)
			pen.rect(Rect2(lp + Vector2(-_fs * 0.2, -_fs * 0.9), Vector2(lw + _fs * 0.4, _fs * 1.15)), Color(UiTheme.BG, 0.85))
			pen.text(lp, o[0], _fs, UiTheme.INK, false, 1.0, Color.TRANSPARENT)
