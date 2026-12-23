extends TouchControls
## 試作（可丟棄）：四招＋核心＋副手鍵的操作。半透明近黑底、暗金細線。

const Look := preload("res://src/trial/look.gd")
const Arts := preload("res://src/trial/arts.gd")
const FIX := {"attack": "atk", "block": "block", "roll": "roll", "jump": "jump"}
var book
var _pics: Control               ## 圖示畫在形狀上面、冷卻秒數下面
var _over: Control
var _top: UiPaint

func _init() -> void:
	super()
	_pics = Control.new()
	_pics.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pics.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_pics.z_index = 1
	_pics.draw.connect(_draw_pics)
	add_child(_pics)
	_over = Control.new()
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.z_index = 2
	add_child(_over)
	_top = UiPaint.new(_over)

func layout(area: Vector2, fs: int) -> void:
	_fs = fs
	_area = area
	_a = min(area.x, area.y) / 420.0
	var a := _a
	_stick_c = Vector2(96 * a, area.y - 96 * a)
	_stick_r = 62 * a
	_btn = {}
	for e in [["attack", 74, 74, 46], ["block", 172, 48, 31], ["roll", 160, 128, 32], ["jump", 82, 172, 31],
		["s1", 248, 54, 31], ["s2", 238, 132, 31], ["s3", 208, 208, 31], ["s4", 134, 246, 31],
		["core", 300, 204, 35], ["off", 54, 250, 27], ["order", 9999, 9999, 1]]:
		_btn[e[0]] = {"c": Vector2(area.x - e[1] * a, area.y - e[2] * a), "r": e[3] * a, "col": Color.BLACK, "label": ""}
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

func _crew() -> bool:
	return false

func art_at(k: String) -> String:
	if k == "core":
		return book.core
	if k == "off":
		return "off:" + book.off if book.off != "" else ""
	return book.slots()[int(k.substr(1)) - 1] if k.length() == 2 and k[0] == "s" else ""

func _input(ev: InputEvent) -> void:
	if not editing and enabled and ev is InputEventKey and not ev.echo:
		match ev.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4:
				if ev.pressed: _fire_key("s%d" % (ev.keycode - KEY_0))
				return
			KEY_R:
				_core(ev.pressed)
				return
			KEY_Q:
				if ev.pressed: _fire_key("off")
				return
			KEY_E, KEY_H, KEY_F:
				return
	super(ev)

func _fire_key(k: String) -> void:
	var id := art_at(k)
	if k == "off" and id != "":
		player.press_off()
	elif id != "":
		player.press(id)
	else:
		player._say("這一格是空的", "d")

func _core(on: bool) -> void:
	if not on:
		input.ult = false
	elif book.core == "rift":      # 次元斬要按住蓄力，用原本的按法
		input.ult = true
	else:
		_fire_key("core")

func _pointer(id: int, pressed: bool, p: Vector2) -> void:
	if not pressed:
		if _touch.get(id, "") == "core":
			input.ult = false
		super(id, false, p)
		return
	var use := "cam"
	for k in _btn:
		if p.distance_to(_btn[k].c) < _btn[k].r * 1.12:
			use = k
	if use == "cam" and p.distance_to(_stick_c) < _stick_r * 2.0 and not _touch.values().has("stick"):
		use = "stick"
	_touch[id] = use
	match use:
		"attack": input.attack = true
		"block": input.block = true
		"roll": input.roll = 0.28
		"jump": input.jump = 0.22
		"core": _core(true)
		"stick": _set_stick(p)
		"cam": pass
		_: _fire_key(use)

func _refresh() -> void:
	_body = false
	var sig := [_stick_v, _touch.values(), editing, _sel, book.core, book.slots().hash(), book.off, player.charge, player.charge_stage, player.is_loaded(), int(player.ult), int(player.mp / 4.0), player.art, player.buffs.has("flow"), player.buffs.has("read")]
	for k in player.cds:
		sig.append(ceili(player.cds[k][0] * 10.0))
	if sig != _sig:
		_sig = sig
		_paint()
		_pics.queue_redraw()

func _paint() -> void:
	var a := _a
	var pen := _pen
	pen.begin()
	_top.begin()
	pen.disc(_stick_c, _stick_r, Color(0.04, 0.038, 0.034, 0.30))
	pen.ring(_stick_c, _stick_r, 1.25 * a, Color(Look.GOLD, 0.45))
	var kc := _stick_c + _stick_v * _stick_r * 0.62
	pen.disc(kc, 23 * a, Color(0.04, 0.038, 0.034, 0.72))
	pen.ring(kc, 23 * a, 1.25 * a, Color(Look.GOLD, 0.8))
	pen.ring(kc, 17 * a, 1.0 * a, Color(Look.GOLD, 0.3))
	if editing:
		if _sel == "stick":
			pen.ring(_stick_c, _stick_r + 4 * a, 2 * a, Look.LIT)
		var hint := "拖曳按鍵調整位置，點選後可放大縮小"
		var hw := UiPaint.width(hint, _fs)
		pen.rect(Rect2(_area.x / 2 - hw / 2 - _fs * 0.4, _fs * 4.3, hw + _fs * 0.8, _fs * 1.5), Look.BG)
		pen.text(Vector2(_area.x / 2 - hw / 2, _fs * 5.4), hint, _fs, Look.LIT, false, 1.0, Color.TRANSPARENT)
	for k in _btn:
		if k == "order":
			continue
		var b: Dictionary = _btn[k]
		var id := art_at(k)
		var core: bool = k == "core"
		var on: bool = _touch.values().has(k) or id != "" and player.art == id
		var line := Color(Look.LIT if core else Look.GOLD, 0.95 if on or core else 0.62)
		pen.disc(b.c, b.r, Color(Look.SEL if on else Color(0.04, 0.038, 0.034), 0.80 if on else 0.62))
		pen.ring(b.c, b.r - 0.6 * a, (1.6 if core else 1.2) * a, line)
		if core:
			pen.ring(b.c, b.r - 4.5 * a, 1.0 * a, Color(Look.GOLD, 0.45))
			if player.ult < 100.0:
				pen.ring(b.c, b.r - 2.6 * a, 2.5 * a, Look.LIT, player.ult / 100.0)
		if k == "attack" and (player.charge > 0.0 or player.charge_stage > 0):
			pen.ring(b.c, b.r - 4 * a, 3 * a, Look.LIT, player.charge)
			for i in player.charge_max:
				var pc: Vector2 = b.c + Vector2((i - (player.charge_max - 1) / 2.0) * 15 * a, -b.r - 10 * a)
				pen.diamond(pc, Vector2(5, 5) * a, Color(0.04, 0.038, 0.034))
				pen.diamond(pc, Vector2(3.6, 3.6) * a, Look.LIT if i < player.charge_stage else Color("4a4232"))
		var hot: bool = id == "iai" and player.buffs.has("flow") or id == "s-ripo" and player.buffs.has("read")
		if hot:
			pen.ring(b.c, b.r + 3.5 * a, 2.5 * a, Look.LIT)
		if editing and k == _sel:
			pen.ring(b.c, b.r + 4 * a, 2 * a, Look.LIT)
		if player.cds.has(id) and not hot:
			var cd: Array = player.cds[id]
			_top.disc(b.c, b.r - 1.5 * a, Color(0.02, 0.02, 0.02, 0.62))
			_top.ring(b.c, b.r - 2.2 * a, 2.5 * a, Look.GOLD, 1.0 - cd[0] / cd[1])
			var s := "%.1f" % cd[0] if cd[0] < 3.0 else str(ceili(cd[0]))
			_top.text(b.c + Vector2(0, _fs * 0.5), s, _fs * 3 / 2, Look.INK, true)
		var name := ""
		if k in ["s1", "s2", "s3", "s4", "core"]:
			name = Arts.name_of(id) if id != "" else "空"
		elif k == "off" and id != "":
			name = Arts.OFFS[book.off].name
		elif k == "attack" and player.wdef().type in ["gun", "crossbow"] and not player.is_loaded():
			name = "裝填"
		if name != "":
			_top.text(b.c + Vector2(0, b.r + _fs * 0.95), name, _fs, Look.LIT if core else Look.INK, true)

func _draw_pics() -> void:
	for k in _btn:
		if k == "order":
			continue
		var b: Dictionary = _btn[k]
		var id := art_at(k)
		var pic := ""
		if FIX.has(k):
			pic = FIX[k]
			if k == "attack" and player.wdef().type != "melee":
				pic = "aim"
			elif k == "block" and book.off == "shield":
				pic = "w-shield"
		elif k == "off":
			pic = Arts.OFFS[book.off].icon if id != "" else ""
		else:
			pic = id
		if pic == "":
			continue
		var weak: bool = id != "" and player.blocked(id) != "" or k == "block" and player.wdef().type != "melee"
		Look.icon(_pics, pic, b.c, b.r * (0.66 if k == "attack" else 0.72), Color(Look.DIM, 0.45) if weak else (Look.LIT if k == "core" else Look.INK))
