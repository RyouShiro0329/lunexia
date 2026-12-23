extends "res://src/core/main.gd"
## 試作（可丟棄）：招式試玩版的進入點。地圖、戰鬥、畫面都是正式版的，只換掉主角、按鍵、選單與流程。

const Look := preload("res://src/trial/look.gd")
const Book := preload("res://src/trial/book.gd")
const TrialWorld := preload("res://src/trial/world.gd")
const TrialHud := preload("res://src/trial/hud.gd")
const TrialTouch := preload("res://src/trial/touch.gd")
const TrialMenu := preload("res://src/trial/menu.gd")

var book := Book.new()
var quick := HBoxContainer.new()     ## 右上角：武器、技能、試招場
var _auto_off := false

func _ready() -> void:
	UiTheme.font = preload("res://src/trial/serif.woff2")
	quick.alignment = BoxContainer.ALIGNMENT_END
	super()
	ui.add_child(quick)
	ui.move_child(quick, menu.get_index())
	for e in [["weapon", "武器"], ["skill", "技能"], ["field", "試招場"]]:
		quick.add_child(_btn(e[1], _open_tab.bind(e[0])))
	quick.add_child(_btn("重擺", func(): _go(world.field)))
	menu.go.connect(_go)
	_layout()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--trial="):
			var d: Node = load("res://tools/trial_driver.gd").new()
			d.main = self
			d.arg = a.get_slice("=", 1)
			add_child(d)

func _make_world() -> GameWorld:
	var w := TrialWorld.new()
	w.book = book
	return w

func _make_hud() -> Hud:
	return TrialHud.new()

func _make_touch() -> TouchControls:
	var t := TrialTouch.new()
	t.book = book
	return t

func _make_menu() -> Menu:
	var m := TrialMenu.new()
	m.book = book
	m.world = world
	return m

func _layout() -> void:
	super()
	ui.theme = Look.make(_fs)
	var u := _fs / 12.0
	for b in quick.get_children():
		b.custom_minimum_size = Vector2(_fs * 4.0, _fs * 2.5)
	quick.reset_size()
	quick.position = Vector2(_area.x - quick.get_combined_minimum_size().x - 10 * u, 8 * u)
	if menu.visible:
		menu._fs = _fs
		menu._build()

func _show_title() -> void:
	playing = false
	touch.visible = false
	hud.visible = false
	bag_btn.visible = false
	quick.visible = false
	world.rift.clear()
	Sfx.mood("title")
	_title_scene()
	_clear_page()
	page_kind = "title"
	page = Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dark := Color(0.03, 0.03, 0.026)      # 左邊暗、往右漸漸透出場景
	var bg := Polygon2D.new()
	var x1 := _area.x * 0.34
	var x2 := _area.x * 0.62
	bg.polygon = PackedVector2Array([Vector2.ZERO, Vector2(x1, 0), Vector2(x2, 0), Vector2(x2, _area.y), Vector2(x1, _area.y), Vector2(0, _area.y)])
	bg.polygons = [PackedInt32Array([0, 1, 4, 5]), PackedInt32Array([1, 2, 3, 4])]
	bg.vertex_colors = PackedColorArray([Color(dark, 0.84), Color(dark, 0.72), Color(dark, 0.0), Color(dark, 0.0), Color(dark, 0.72), Color(dark, 0.84)])
	page.add_child(bg)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	v.offset_left = _area.x * 0.06
	v.add_theme_constant_override("separation", int(6 * _fs / 12.0))
	page.add_child(v)
	var w := _area.x * 0.39
	for e in [["露涅希亞", _fs * 4, Look.INK], ["招式試玩版（試作）", _fs * 3 / 2, Look.GOLD], ["武器全給，技能全部學會，隨便換、隨便試。\n招式的名稱、數值、動作都還沒定案。\n這裡的紀錄和平常玩的版本完全分開。", _fs, Look.BODY]]:
		var l := _line(v, e[0], e[1], e[2], 2)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.custom_minimum_size.x = w
	for e in [["開始試招", func(): _start(false)], ["全螢幕", _fullscreen]]:
		var b := _btn(e[0], e[1])
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size = Vector2(_fs * 11, _fs * 2.7)
		v.add_child(b)
	ui.add_child(page)

func _start(_multi: bool, _saved: Dictionary = {}) -> void:
	_clear_page()
	hud.reset()
	world.remove_buddies()
	world.net = null
	world.reset()
	touch.visible = true
	touch.enabled = true
	hud.visible = true
	quick.visible = true
	bag_btn.visible = false
	playing = true
	_go(world.field)

func _go(f: String) -> void:
	world.go(f)
	_set_zone(f == "bear")
	hud.reset()
	view.fade(0.0)
	cam.yaw = 0.0
	cam.pitch = 0.26
	cam.dist = 5.6
	cam.step(0.0, player, view.cam, 0.0, true)
	touch.release_all()
	touch.enabled = true
	_home = false

func _open_tab(t: String) -> void:
	if not playing:
		return
	touch.release_all()
	touch.enabled = false
	menu.show_tab(t, player.profile, _fs)

func _open_menu() -> void:
	_open_tab(menu.tab if menu.tab != "bag" else "weapon")

func _set_buddy(_on: bool) -> void:
	pass

func _spot() -> String:
	return ""

func _on_travel(_p, _cave: bool) -> void:
	pass

func _on_finished(_win: bool) -> void:
	pass

func _process(delta: float) -> void:
	coach.text = ""
	coach.marks = []
	super(delta)
	quick.modulate.a = 1.0 - world.rift.bars
	quick.visible = playing and not menu.visible and not touch.editing
	touch.visible = playing and not menu.visible
	hud.visible = touch.visible
