extends Node
## 進入點：組裝畫面、世界、介面，管理遊戲流程（標題 → 戰鬥 → 結算）。
## 手機直拿時，把整個畫面轉 90 度當橫向用。

var screen_c: SubViewportContainer
var screen: SubViewport
var ui: Control
var view: PixelView
var world: GameWorld
var cam := FollowCamera.new()
var input := PlayerInput.new()
var player: PlayerActor
var touch: TouchControls
var hud: Hud
var menu: Menu
var bag_btn: Button
var title: Control
var over: Control
var update_bar: UpdateBar
var playing := false
var _orbit := 0.0
var _fps_t := 0.0
var _fps_n := 0
var _fs := 12
var _area := Vector2.ZERO

func _ready() -> void:
	screen_c = SubViewportContainer.new()
	screen_c.stretch = true
	add_child(screen_c)
	screen = SubViewport.new()
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	screen.handle_input_locally = true
	screen_c.add_child(screen)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(ui)
	view = PixelView.new()
	ui.add_child(view)
	world = GameWorld.new()
	view.world.add_child(world)
	player = world.add_player(Game.local_profile(), input)
	hud = Hud.new()
	hud.view = view
	hud.world = world
	hud.player = player
	ui.add_child(hud)
	touch = TouchControls.new()
	touch.input = input
	touch.cam = cam
	touch.player = player
	ui.add_child(touch)
	bag_btn = Button.new()
	bag_btn.text = "背包"
	bag_btn.pressed.connect(_open_menu)
	ui.add_child(bag_btn)
	menu = Menu.new()
	menu.closed.connect(_close_menu)
	menu.request_fullscreen.connect(_fullscreen)
	menu.request_layout_edit.connect(func(): menu.visible = false; bag_btn.visible = false; touch.start_edit())
	touch.edit_done.connect(func(): bag_btn.visible = playing; touch.enabled = true)
	ui.add_child(menu)
	update_bar = UpdateBar.new()
	ui.add_child(update_bar)
	world.float_text.connect(hud.add_float)
	world.finished.connect(_on_finished)
	world.player_event.connect(_on_player_event)
	Game.settings_changed.connect(_layout)
	get_tree().root.size_changed.connect(_layout)
	world.reset()
	cam.step(0.0, player, view.cam, 0.0, true)
	_layout()
	_show_title()
	update_bar.updater.check()
	_confirm_boot()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dev"):
			var d: Node = load("res://tests/dev_driver.gd").new()
			d.main = self
			d.arg = a
			add_child(d)

## 標題畫面真的畫出來幾格了，才算這份更新能用
func _confirm_boot() -> void:
	for i in 10:
		await get_tree().process_frame
	Updater.confirm_boot()

# ---------- 版面 ----------
func _layout() -> void:
	var win := Vector2(get_tree().root.size)
	var rot: bool = Game.settings.landscape and win.x < win.y and DisplayServer.is_touchscreen_available()
	_area = Vector2(win.y, win.x) if rot else win
	screen_c.rotation = PI / 2 if rot else 0.0
	screen_c.position = Vector2(win.x, 0) if rot else Vector2.ZERO
	screen_c.size = _area
	_fs = UiTheme.font_size(_area)
	ui.theme = UiTheme.make(_fs)
	var u := _fs / 12.0
	view.short_px = int(Game.settings.px)
	view.fit(_area)
	hud.fs = _fs
	update_bar.layout(_area, _fs)
	touch.layout(_area, _fs)
	bag_btn.size = Vector2(_fs * 4.2, _fs * 2.6)
	bag_btn.position = Vector2(_area.x - bag_btn.size.x - 8 * u, 8 * u)
	if title != null:      # 版面變了，標題畫面重排
		_show_title()

func _overlay(head: String, lines: Array, buttons: Array) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(UiTheme.BG, 0.55)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(bg)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(cc)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(v)
	var h := Label.new()
	h.text = head
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", _fs * 3)
	h.add_theme_color_override("font_color", UiTheme.YELLOW)
	v.add_child(h)
	for s in lines:
		var l := Label.new()
		l.text = s
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		l.custom_minimum_size.x = minf(_area.x * 0.8, _fs * 34)
		v.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for b in buttons:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(_fs * 9, _fs * 3.2)
		btn.pressed.connect(b[1])
		row.add_child(btn)
	ui.add_child(c)
	update_bar.show_on_top()
	return c

func _show_title() -> void:
	if title != null:
		title.queue_free()
	playing = false
	touch.visible = false
	hud.visible = false
	bag_btn.visible = false
	title = _overlay("露涅希亞", ["Lunexia　試玩版 v%s" % Game.VERSION, "北大陸，氏族聯盟的針葉林獵場。冒險者公會委託：討伐六頭污染野豬。攻擊鍵點一下輕擊，按住蓄力、放開重擊；格擋鍵抓準時機可以反擊。背包裡可以換武器、分配能力點與學技能。"],
		[["全螢幕開始", func(): _start(true)], ["直接開始", func(): _start(false)]])

func _start(full: bool) -> void:
	update_bar.allowed = false
	if full:
		_fullscreen()
	if title != null:
		title.queue_free()
		title = null
	if over != null:
		over.queue_free()
		over = null
	world.reset()
	cam.yaw = 0.0
	cam.pitch = 0.34
	cam.step(0.0, player, view.cam, 0.0, true)
	touch.release_all()
	touch.visible = true
	touch.enabled = true
	hud.visible = true
	bag_btn.visible = true
	playing = true

func _fullscreen() -> void:
	var w := get_window()
	w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	if Game.settings.landscape:
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)

func _open_menu() -> void:
	if not playing:
		return
	touch.release_all()
	touch.enabled = false
	menu.open(player.profile, _fs)

func _close_menu() -> void:
	touch.enabled = true

func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_TAB and playing:
		if menu.visible:
			menu.close()
		else:
			_open_menu()

func _on_finished(win: bool) -> void:
	await get_tree().create_timer(1.6).timeout
	if not playing:
		return
	if win:
		Sfx.play("level")
	touch.release_all()
	touch.enabled = false
	var pf := player.profile
	over = _overlay("委託完成" if win else "你倒下了", ["討伐 %d/%d　等級 %d　獠牙 %d　豬皮 %d" % [world.kills, world.enemies.size(), pf.level, pf.count("tusk"), pf.count("hide")], "等級、點數與戰利品會保留。"],
		[["再來一次", func(): _start(false)]])

func _on_player_event(p, what: String) -> void:
	if p != player:
		return
	if what == "hurt":
		hud.flash()
	elif what == "level":
		hud.banner("升級！等級 %d" % p.profile.level)
		Sfx.play("level")

# ---------- 每格 ----------
func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if playing and not menu.visible and not touch.editing:
		world.step(dt)
		cam.step(dt, player, view.cam, world.shake)
		hud.step(dt)
	elif not playing:
		_orbit += dt
		cam.yaw = sin(_orbit * 0.15) * 0.5
		cam.step(dt, player, view.cam, 0.0, true)
		world.fx.step(0.0)
	view.sync_cameras()
	world.fx.cam_basis = view.cam.global_basis
	RenderingServer.global_shader_parameter_set("player_pos", player.ground())
	_fps_n += 1
	_fps_t += delta
	if _fps_t > 1.0:
		hud.fps_text = "%d FPS" % roundi(_fps_n / _fps_t)
		_fps_t = 0.0
		_fps_n = 0
