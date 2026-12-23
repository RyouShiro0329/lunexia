class_name PackPage
extends Control
## 補給處：出發前決定要帶多少繃帶與彈藥。背包有負重上限，路上沒有地方補，所以要自己取捨。

signal done(packed: bool)

var profile: PlayerProfile
var _d := {}
var _fs := 12
var _rows := {}
var _head: Label
var _bar: ColorRect
var _bar_w := 0.0

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

func open(p: PlayerProfile, fs: int) -> void:
	profile = p
	_fs = fs
	_d = p.supplies()
	visible = true
	_build()

func _close(ok: bool) -> void:
	if ok:
		profile.set_supplies(_d)
		Game.set_setting("pack", _d.duplicate())
	visible = false
	done.emit(ok)

func _label(text: String, col: Color, w: float = 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", col)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = w
	return l

func _button(text: String, cb: Callable, w: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, _fs * 2.7)
	b.pressed.connect(func(): Sfx.play("ui"); cb.call())
	return b

func _build() -> void:
	for c in get_children():
		c.queue_free()
	_rows.clear()
	var u := _fs / 12.0
	var dim := ColorRect.new()
	dim.color = Color(UiTheme.BG, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	cc.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(6 * u))
	panel.add_child(v)
	_head = _label("", UiTheme.YELLOW)
	v.add_child(_head)
	_bar_w = _fs * 41.0
	var back := ColorRect.new()
	back.color = Color(0.24, 0.20, 0.12)
	back.custom_minimum_size = Vector2(_bar_w, 6 * u)
	v.add_child(back)
	_bar = ColorRect.new()
	_bar.size = Vector2(0, 6 * u)
	back.add_child(_bar)
	for id in Items.PACK:
		var k: String = id
		var e: Dictionary = Items.PACK[k]
		var h := HBoxContainer.new()
		h.add_child(_label(Items.name_of(k), UiTheme.INK, _fs * 5.0))
		h.add_child(_label(e.note, UiTheme.DIM, _fs * 18.0))
		var minus := _button("－", func(): _step(k, -1), _fs * 3.6)
		var num := _label("", UiTheme.INK, _fs * 4.0)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var plus := _button("＋", func(): _step(k, 1), _fs * 3.6)
		var w := _label("", UiTheme.DIM, _fs * 4.0)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for x in [minus, num, plus, w]:
			h.add_child(x)
		_rows[k] = [minus, num, plus, w]
		v.add_child(h)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(_button("全部放下", func(): _load_kit({}), _fs * 6.0))
	var last: Dictionary = Game.settings.get("pack", {})
	if not last.is_empty():
		row.add_child(_button("和上次一樣", func(): _load_kit(last), _fs * 7.0))
	row.add_child(_button("取消", func(): _close(false), _fs * 5.0))
	row.add_child(_button("帶上出發", func(): _close(true), _fs * 7.0))
	v.add_child(row)
	_show()

func _load_kit(d: Dictionary) -> void:
	for k in Items.PACK:
		_d[k] = int(d.get(k, 0))
	_show()

func _step(k: String, s: int) -> void:
	var e: Dictionary = Items.PACK[k]
	var n: int = _d[k]
	n = int(floorf(float(n) / e.step) if s > 0 else ceilf(float(n) / e.step)) * e.step + s * e.step      # 對齊到整把
	var t := _d.duplicate()
	t[k] = clampi(n, 0, e.max)
	if s < 0 or Items.weight(t) <= Items.CAP:
		_d = t
	_show()

func _show() -> void:
	var w := Items.weight(_d)
	_head.text = "整理行囊　　負重 %d／%d" % [w, Items.CAP] + ("　太重了，先放下一些" if w > Items.CAP else "")
	_bar.size.x = _bar_w * clampf(float(w) / Items.CAP, 0.0, 1.0)
	_bar.color = UiTheme.RED if w > Items.CAP else UiTheme.YELLOW
	for k in _rows:
		var e: Dictionary = Items.PACK[k]
		var r: Array = _rows[k]
		r[1].text = str(_d[k])
		r[3].text = "重 %d" % Items.weight({k: _d[k]})
		r[0].disabled = _d[k] <= 0
		r[2].disabled = _d[k] >= e.max or w + e.w > Items.CAP
