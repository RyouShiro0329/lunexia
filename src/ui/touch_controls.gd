class_name TouchControls
extends Control
## 觸控搖桿與按鍵，也接鍵盤。把操作寫進本機玩家的 PlayerInput。
## 攻擊鍵只回報「按住與否」，輕擊或重擊由角色依按住的時間判斷。

var input: PlayerInput
var cam: FollowCamera
var player: PlayerActor
var enabled := true
var _a := 1.0
var _btn := {}                   ## 名稱 -> {c 圓心, r 半徑, label}
var _stick_c := Vector2.ZERO
var _stick_r := 60.0
var _stick_v := Vector2.ZERO
var _touch := {}                 ## 觸控編號 -> 用途
var _fs := 12
var editing := false             ## 正在調整按鍵位置
var _area := Vector2.ZERO
var _sel := ""
var _bar: HBoxContainer

signal edit_done

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func layout(area: Vector2, fs: int) -> void:
	_fs = fs
	_area = area
	_a = min(area.x, area.y) / 420.0
	var a := _a
	_stick_c = Vector2(96 * a, area.y - 96 * a)
	_stick_r = 62 * a
	_btn = {
		"attack": {"c": Vector2(area.x - 68 * a, area.y - 68 * a), "r": 46 * a, "label": "攻擊", "col": Color("b23a28")},
		"block": {"c": Vector2(area.x - 164 * a, area.y - 50 * a), "r": 36 * a, "label": "格擋", "col": Color("857a4f")},
		"roll": {"c": Vector2(area.x - 142 * a, area.y - 134 * a), "r": 36 * a, "label": "翻滾", "col": Color("4f6146")},
		"item": {"c": Vector2(area.x - 50 * a, area.y - 164 * a), "r": 32 * a, "label": "繃帶", "col": Color(UiTheme.BG, 0.85)},
		"swap": {"c": Vector2(area.x - 50 * a, area.y - 238 * a), "r": 30 * a, "label": "換武器", "col": Color(UiTheme.BG, 0.85)},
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
	queue_redraw()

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
		queue_redraw()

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
			KEY_SPACE:
				if ev.pressed: input.roll = 0.28
			KEY_H:
				if ev.pressed: input.item = 0.28
			KEY_Q:
				if ev.pressed: input.swap = 0.28

func _local(p: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * p

## 一根手指按下或放開。每根手指從按下到放開只做一件事
func _pointer(id: int, pressed: bool, p: Vector2) -> void:
	if pressed:
		var use := "cam"
		for k in _btn:
			if p.distance_to(_btn[k].c) < _btn[k].r * 1.15:
				use = k
		if use == "cam" and p.distance_to(_stick_c) < _stick_r * 2.0 and not _touch.values().has("stick"):
			use = "stick"
		_touch[id] = use
		match use:
			"attack": input.attack = true
			"block": input.block = true
			"roll": input.roll = 0.28
			"item": input.item = 0.28
			"swap": input.swap = 0.28
			"stick": _set_stick(p)
	else:
		var use: String = _touch.get(id, "")
		_touch.erase(id)
		match use:
			"attack": input.attack = false
			"block": input.block = false
			"stick": _stick_v = Vector2.ZERO
	queue_redraw()

func _moved(id: int, p: Vector2, rel: Vector2) -> void:
	var use: String = _touch.get(id, "")
	if use == "stick":
		_set_stick(p)
		queue_redraw()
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
	_stick_v = Vector2.ZERO
	if input != null:
		input.attack = false
		input.block = false
		input.move = Vector2.ZERO
	queue_redraw()

func _process(_dt: float) -> void:
	if input == null:
		return
	var kb := Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_S)))
	var v := Vector2(_stick_v.x, -_stick_v.y)
	if kb != Vector2.ZERO:
		v = kb.normalized()
	input.move = v if enabled and not editing else Vector2.ZERO
	if player != null:
		queue_redraw()

func _draw() -> void:
	if not visible:
		return
	var a := _a
	draw_circle(_stick_c, _stick_r, Color(UiTheme.BG, 0.3))
	draw_arc(_stick_c, _stick_r, 0, TAU, 40, Color(UiTheme.BG, 0.6), 3 * a)
	draw_circle(_stick_c + _stick_v * _stick_r * 0.62, 23 * a, UiTheme.OLIVE)
	draw_arc(_stick_c + _stick_v * _stick_r * 0.62, 23 * a, 0, TAU, 24, UiTheme.BG, 3 * a)
	if editing:
		if _sel == "stick":
			draw_arc(_stick_c, _stick_r + 4 * a, 0, TAU, 40, UiTheme.YELLOW, 3 * a)
		var hint := "拖曳按鍵調整位置，點選後可放大縮小"
		var hw := UiTheme.font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x
		draw_rect(Rect2(_area.x / 2 - hw / 2 - _fs * 0.4, _fs * 4.3, hw + _fs * 0.8, _fs * 1.5), Color(UiTheme.BG, 0.9))
		draw_string(UiTheme.font, Vector2(_area.x / 2 - hw / 2, _fs * 5.4), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs, UiTheme.YELLOW)
	var melee := true
	var w := {}
	if player != null:
		w = player.wdef()
		melee = w.type == "melee"
	for k in _btn:
		var b: Dictionary = _btn[k]
		var label: String = b.label
		var col: Color = b.col
		var off := false
		if player != null:
			if k == "attack" and not melee:
				label = "射擊" if (w.type == "bow" or player.is_loaded()) else "裝填"
				if player.ammo() <= 0 and not player.is_loaded():
					off = true
			elif k == "block" and not melee:
				off = true
			elif k == "item":
				label = "繃帶 %d" % player.profile.count("bandage")
				off = player.profile.count("bandage") <= 0
		if off:
			col = Color("3a342a")
		if _touch.values().has(k):
			col = col.lightened(0.3)
		draw_circle(b.c, b.r, col)
		draw_arc(b.c, b.r, 0, TAU, 40, UiTheme.BG, 3 * a)
		if k == "attack" and player != null and (player.charge > 0.0 or player.charge_stage > 0):
			draw_arc(b.c, b.r - 5 * a, -PI / 2, -PI / 2 + TAU * player.charge, 40, UiTheme.YELLOW, 5 * a)
			# 蓄力段數：每段一格，蓄滿的塗黃
			var n := player.charge_max
			for i in n:
				var pc: Vector2 = b.c + Vector2((i - (n - 1) / 2.0) * 16 * a, -b.r - 12 * a)
				draw_rect(Rect2(pc - Vector2(6, 6) * a, Vector2(12, 12) * a), UiTheme.BG)
				draw_rect(Rect2(pc - Vector2(4, 4) * a, Vector2(8, 8) * a), UiTheme.YELLOW if i < player.charge_stage else Color("3a342a"))
		if editing and k == _sel:
			draw_arc(b.c, b.r + 4 * a, 0, TAU, 40, UiTheme.YELLOW, 3 * a)
		var fs := _fs * (2 if k == "attack" and _fs <= 24 else 1)
		var sz := UiTheme.font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(UiTheme.font, b.c + Vector2(-sz.x / 2, fs * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.DIM if off else UiTheme.INK)
