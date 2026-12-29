extends Node
## 進入點：組裝畫面、世界、介面，管理遊戲流程（標題 → 冒險 → 結局）。
## 手機直拿時，把整個畫面轉 90 度當橫向用。

var screen_c: SubViewportContainer
var screen: SubViewport
var ui: Control
var view: PixelView
var world: GameWorld
var cam := FollowCamera.new()
var input := PlayerInput.new()
var player: Hero
var touch: TouchControls
var hud: Hud
var coach := Coach.new()
var pack_page: PackPage
var board_page: BoardPage
var _here := ""                  ## 目前所在地的名字，走到別處才跳出地名
var act_btn: Button              ## 站在公告欄或補給處前面才出現
var menu: Menu
var update_page: UpdatePage
var loader := Preloader.new()
var bag_btn: TextureButton
var wound_btn := Button.new()    ## 蓋在受傷圖示上，點了看傷勢
var page: Control                ## 標題、結算等覆蓋畫面
var page_kind := ""
var _redraw: Callable            ## 版面變了，用這個把現在的畫面重排一次
var net: NetRoom
var playing := false
var _orbit := 0.0
var _fps_t := 0.0
var _fps_n := 0
var _fs := 12
var _area := Vector2.ZERO
var first_map := "tsukika"       ## 新的旅程從哪張地圖開始。自動測試會改成獵場村
var map_btn := Button.new()      ## 蓋在羅盤上，點了看地圖
var _relook := false             ## 正在換場景畫風
var _travel = null               ## 換場景中：畫面全黑時要做的事，回傳到了之後要顯示的地名
var _warm: Array = []
var _warm_n := 0
var _peeks: Array = []           ## 標題時要先畫一次的礦坑：[站在哪裡, 往哪裡看]
var _mood_t := 0.0

func _ready() -> void:
	SceneLook.choose(Game.settings.look)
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
	view = _make_view()
	ui.add_child(view)
	world = _make_world()
	view.world.add_child(world)
	player = world.add_player(Game.local_profile(), input)
	_meet(player.who)
	hud = _make_hud()
	hud.view = view
	hud.world = world
	hud.player = player
	ui.add_child(hud)
	touch = TouchControls.new()
	touch.input = input
	touch.cam = cam
	touch.player = player
	ui.add_child(touch)
	hud.touch = touch
	bag_btn = TextureButton.new()
	bag_btn.ignore_texture_size = true
	bag_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	bag_btn.texture_normal = UiTheme.tex("hud-bag")
	var rim := TextureRect.new()      # 和戰鬥按鍵同一種金屬框
	rim.texture = UiTheme.tex("_ring")
	rim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rim.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -2)
	bag_btn.add_child(rim)
	bag_btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bag_btn.pressed.connect(_open_menu)
	ui.add_child(bag_btn)
	wound_btn.flat = true
	wound_btn.focus_mode = Control.FOCUS_NONE
	wound_btn.pressed.connect(_open_menu.bind("wound"))
	ui.add_child(wound_btn)
	map_btn.flat = true
	map_btn.focus_mode = Control.FOCUS_NONE
	map_btn.pressed.connect(_open_menu.bind("map"))
	ui.add_child(map_btn)
	menu = _make_menu()
	menu.closed.connect(_close_menu)
	menu.request_fullscreen.connect(_fullscreen)
	menu.request_layout_edit.connect(func(): menu.visible = false; bag_btn.visible = false; touch.start_edit())
	menu.request_title.connect(func(): menu.visible = false; _show_title())
	menu.request_buddy.connect(_set_buddy)
	menu.request_ride.connect(_ride)
	menu.request_pitch.connect(_pitch)
	pack_page = PackPage.new()
	pack_page.quest = world.quest
	pack_page.done.connect(_on_packed)
	board_page = BoardPage.new()
	board_page.world = world
	board_page.request_buddy.connect(_set_buddy)
	board_page.closed.connect(func(): touch.enabled = true)
	board_page.picked.connect(_on_picked)
	act_btn = _btn("補給處", _act)
	act_btn.visible = false
	ui.add_child(act_btn)
	touch.taps = [act_btn, wound_btn, map_btn, bag_btn]
	ui.add_child(pack_page)
	ui.add_child(board_page)
	touch.ordered.connect(func(what): Sfx.play("ui"); world.order(what))
	touch.edit_done.connect(func(): bag_btn.visible = playing; touch.enabled = true)
	ui.add_child(menu)
	update_page = UpdatePage.new()
	ui.add_child(update_page)
	update_page.settled.connect(_on_prepared)
	loader.finished.connect(_on_prepared)
	add_child(loader)
	net = NetRoom.new(self)
	add_child(net)
	world.float_text.connect(hud.add_float)
	world.message.connect(hud.banner)
	world.spoke.connect(hud.speak)
	world.finished.connect(_on_finished)
	world.player_event.connect(_on_player_event)
	world.boss_state.connect(hud.set_boss)
	world.travel_asked.connect(_on_travel)
	Game.settings_changed.connect(_layout)
	Game.tuned.connect(func(k): if k == "cam_dist": cam.refit())
	get_tree().root.size_changed.connect(_layout)
	world.settle_folk()
	world.reset()
	_set_zone(false)
	cam.step(0.0, player, view.cam, 0.0, true)
	_layout()
	_warm_up()
	_show_title()
	update_page.check()
	_confirm_boot()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dev"):
			var d: Node = load("res://tools/dev_driver.gd").new()
			d.main = self
			d.arg = a
			add_child(d)

# 招式試玩版（src/trial）換掉這幾樣和標題的字，其他沿用
func _make_world() -> GameWorld:
	return GameWorld.new(_saved_map(Game.quest_save))

func _make_view() -> PixelView:
	return PixelView.new()

## 地圖的遠近從哪裡量起：決定哪些草木要擺出來、畫多細
func _eye() -> Vector3:
	return view.cam.global_position

func _make_hud() -> Hud:
	return Hud.new()

func _make_menu() -> Menu:
	return Menu.new()

## 標題畫面真的畫出來幾格了，才算這份更新能用
func _confirm_boot() -> void:
	for i in 10:
		await get_tree().process_frame
	Updater.confirm_boot()

## 標題畫面時先把所有著色器各畫一次，避免第一次出現時卡頓。同一支著色器，單獨畫、一批一起畫、投影子各算一種，用到哪種就要畫哪種。
## 這些小片要留到檔案全部讀完：沒有人拿著的著色器會被引擎丟掉，用到時又要重做一次
func _warm_up() -> void:
	var i := 0
	for s in ["ring", "blob", "ghost", "after", "flare", "particle", "flat", "ray", "water", "fall", "cascade", "cave", "char_rig", "outline_rig", "arm", "arm_line", "rift_pane", "rift_shade", "rift_field", "gloom", "glow", "slash", "blaze", "skin", "skin_line", "skin_top", "after_skin", "rift_shade_skin"]:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.003
		m.mesh = q
		var mt := ShaderMaterial.new()
		mt.shader = SceneLook.shader(s) if s == "cave" else load("res://shaders/%s.gdshader" % s)
		if s == "gloom":      # 只要編譯，不要真的壓暗標題畫面
			mt.set_shader_parameter("k", 0.0)
		m.material_override = mt
		m.position = Vector3(-0.3 + i * 0.05, 0, -1.0)
		if not s in ["skin", "char_rig", "arm"]:      # 會投影子的只有身體和武器
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.cam.add_child(m)
		_warm.append(m)
		i += 1
	for s in ["rift_tear", "particle"]:      # 次元斬的刀痕、火花與塵土
		var n := _warm_many(_warm[0].mesh, 0.1, true)
		n.material_override = ShaderMaterial.new()
		n.material_override.shader = load("res://shaders/%s.gdshader" % s)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for mt in ModelLib.make_mats():      # 飛刀、魔導具、從天上落下的長槍：一次畫好幾把
		_warm_many(ModelLib.mesh("dagger"), 0.15, false).material_override = mt
	for e in ["torch", "crystalA", "support"]:
		_warm_many(ModelLib.env(e, e == "support", true), 0.2, true)
	for s in ["ui", "calm_now", "calm_past"]:      # 體力條與按鍵、減少閃光
		var c := ColorRect.new()
		c.size = Vector2.ONE
		c.material = ShaderMaterial.new()
		c.material.shader = load("res://shaders/%s.gdshader" % s)
		ui.add_child(c)
		_warm.append(c)
	var box := Panel.new()      # 選單的框
	box.size = Vector2.ONE
	box.add_theme_stylebox_override("panel", UiTheme.skin(UiTheme.SKIN.keys()[0], 1))
	ui.add_child(box)
	_warm.append(box)
	for at in [Cave.START, Cave.ARENA]:
		for k in 4:
			_peeks.append([at, k * PI / 2])

func _warm_many(mesh: Mesh, x: float, tint: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = tint
	mm.use_colors = tint
	mm.mesh = mesh
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.002), Vector3.ZERO))      # 沒設的話全部是零，等於沒畫
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.position = Vector3(x, 0.1, -1.0)
	view.cam.add_child(n)
	_warm.append(n)
	return n

## 畫一次礦坑的一個方向，不顯示出來。燈光不同，要用的著色器也不同，只在戶外畫過不算
func _peek() -> void:
	var e: Array = _peeks.pop_front()
	var was := view.cam.global_transform
	_set_zone(true)
	view.cam.global_transform = Transform3D(Basis(Vector3.UP, e[1]), Vector3(e[0].x, Cave.height(e[0].x, e[0].y) + 1.6, e[0].y))
	view.cam.force_update_transform()
	RenderingServer.force_draw(false)
	_set_zone(false)
	view.cam.global_transform = was

func _warm_show(yes: bool) -> void:
	for m in _warm:
		m.visible = yes

## 前四格在戶外畫，讀完檔案再到礦坑畫，都畫過才收掉
func _step_warm() -> void:
	if _warm_n < 4:
		_warm_n += 1
		if _warm_n == 4:
			world.rift.clear()
			_warm_show(false)
	elif loader.done and page_kind == "title" and not _peeks.is_empty():
		_warm_show(true)
		_peek()
		_warm_show(false)
		if _peeks.is_empty():
			for m in _warm:
				m.queue_free()
			_warm.clear()
			_on_prepared()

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
	UiTheme.warm(_fs)
	var u := _fs / 12.0
	view.short_px = int(Game.settings.px)
	view.fit(_area)
	cam.fov = view.base_fov()
	hud.fs = _fs
	act_btn.custom_minimum_size = Vector2(_fs * 9, _fs * 3)
	act_btn.size = act_btn.custom_minimum_size
	act_btn.position = Vector2(_area.x / 2 - act_btn.size.x / 2, minf(_area.y * 0.62, _area.y - 134 * u))
	touch.layout(_area, _fs)
	update_page.layout(_area, _fs)
	bag_btn.size = Vector2.ONE * 34 * u
	bag_btn.position = Vector2(_area.x - 46 * u, 10 * u)
	Sfx.refresh()
	if page != null:      # 版面變了，開著的畫面照新的大小重排
		_redraw.call()
	if menu.visible:
		menu.open(player.profile, _fs)
	for q in [pack_page, board_page]:
		if q.visible:
			q.refit(_fs)

## 收掉現在的畫面，連同開著的面板與調整按鍵：連線時世界不會停，結算或房主重新開始時面板可能還開著
func _clear_page() -> void:
	for q in [menu, pack_page, board_page]:
		q.visible = false
	if touch.editing:
		touch._finish_edit()
	if page != null:
		page.queue_free()
		page = null
	page_kind = ""
	update_page.allowed = false

## 覆蓋畫面：大標、說明、按鈕
func _overlay(kind: String, head: String, sub: String, lines: Array, buttons: Array, dim: float = 0.3) -> VBoxContainer:
	_clear_page()
	page_kind = kind
	var u := _fs / 12.0
	page = Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(UiTheme.BG, dim)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_child(bg)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", int(7 * u))
	if kind == "net":      # 整頁的內容鋪滿畫面，標題列在最上面
		bg.color.a = 0.0
		var whole := UiTheme.full_page(_fs)
		var col := VBoxContainer.new()
		whole.add_child(col)
		var right := buttons.map(func(b):
			var k := _btn(b[0], b[1])
			k.custom_minimum_size = Vector2(_fs * 5, _fs * 2.6)
			return k)
		UiTheme.title_bar(col, head, sub, _fs, right)
		cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(cc)
		cc.add_child(v)
		for s in lines:
			_line(v, s, _fs, UiTheme.BODY, 0)
		page.add_child(whole)
		ui.add_child(page)
		return v
	page.add_child(cc)
	var frame := PanelContainer.new()      # 字一律放在面板上，不直接壓在場景上
	frame.add_theme_stylebox_override("panel", UiTheme.skin("win", maxi(1, _fs / 12), int(12 * u)))
	cc.add_child(frame)
	frame.add_child(v)
	_line(v, head, _fs * 3, UiTheme.INK, 0)
	v.add_child(UiTheme.rule(_fs))
	if sub != "":
		_line(v, sub, _fs, Hud.GOLD, 2)
	for s in lines:
		_line(v, s, _fs, UiTheme.BODY, 2)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(10 * u))
	v.add_child(row)
	for b in buttons:
		var k := _btn(b[0], b[1])
		k.custom_minimum_size.x = minf(_fs * 9, (_area.x * 0.94 - 10 * u * (buttons.size() - 1)) / buttons.size())      # 直拿時三顆排一列要窄一點
		row.add_child(UiTheme.primary(k, _fs) if b == buttons[0] else k)
	ui.add_child(page)
	return v

func _btn(text: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(_fs * 9, _fs * 3.2)
	btn.pressed.connect(func(): Sfx.play("ui"); cb.call())
	return btn

func _line(v: Control, s: String, z: int, col: Color, outline: int) -> WrapLabel:
	var l := WrapLabel.new(s)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", z)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Hud.FRAME)
	l.add_theme_constant_override("outline_size", int(outline * _fs / 12.0))
	l.custom_minimum_size.x = minf(_area.x * 0.8, _fs * 34)
	v.add_child(l)
	return l

func _show_title() -> void:
	playing = false
	act_btn.visible = false
	world.settle()
	hud.reset()
	Sfx.duck(1.0)
	touch.visible = false
	hud.visible = false
	bag_btn.visible = false
	net.leave()
	if player.pos.x > Cave.X0:
		world.reset()
		_set_zone(false)
	Sfx.mood("title")
	_title_scene()
	_clear_page()
	page_kind = "title"
	_redraw = _show_title
	var u := _fs / 12.0
	page = Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	var g := Gradient.new()      # 左側壓暗，標題與按鈕放在那一邊
	g.colors = PackedColorArray([Color(UiTheme.BG, 0.86), Color(UiTheme.BG, 0.50), Color(UiTheme.BG, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.34, 0.62])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	var bg := TextureRect.new()
	bg.texture = gt
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(bg)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	v.offset_left = _area.x * 0.07
	v.add_theme_constant_override("separation", int(6 * u))
	page.add_child(v)
	var w := clampf(_area.x * 0.46, _fs * 16.5, _fs * 27.0)      # 最窄也要放得下四個大字
	for e in _title_lines():
		var l := _line(v, e[0], e[1], e[2], e[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.custom_minimum_size.x = w
		if e[1] == _fs * 4:      # 遊戲名稱底下一條中間有菱形的細線
			var o := Control.new()
			o.custom_minimum_size = Vector2(_fs * 16, 8 * u)
			o.draw.connect(func():
				var c := Vector2(_fs * 8, 4 * u)
				o.draw_rect(Rect2(0, c.y - u / 2, _fs * 16, u), Color(UiTheme.GOLD, 0.45))
				o.draw_colored_polygon(PackedVector2Array([c - Vector2(4 * u, 0), c - Vector2(0, 4 * u), c + Vector2(4 * u, 0), c + Vector2(0, 4 * u)]), UiTheme.GOLD))
			v.add_child(o)
	var sp := Control.new()
	sp.custom_minimum_size.y = 6 * u
	v.add_child(sp)
	if not prepared():
		_title_progress(v, w)
		ui.add_child(page)
		update_page.show_on_top()
		return
	var box := GridContainer.new()
	box.columns = _title_cols()
	v.add_child(box)
	for e in _title_buttons():
		var b := _btn(e[0], e[1])
		b.disabled = e[1] == _show_net and not net.link.usable()
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size = Vector2(_fs * (16 if box.columns < 3 else 13), _fs * 2.7)
		if box.get_child_count() == 0:
			UiTheme.primary(b, _fs)
			b.custom_minimum_size.y = _fs * 3.4
		box.add_child(b)
	ui.add_child(page)
	update_page.show_on_top()

## 檔案都讀進來、都畫過一次、也查過有沒有新版了，才能開始
func prepared() -> bool:
	return loader.done and _peeks.is_empty() and update_page.ready_to_play

func _on_prepared() -> void:
	if prepared() and page_kind == "title":
		_show_title()

## 準備到幾成了
func _loaded() -> float:
	return loader.ratio() * (1.0 - 0.01 * _peeks.size())

## 還沒準備好的時候，按鈕的位置放進度
func _title_progress(v: Control, w: float) -> void:
	var l := _line(v, "", _fs, UiTheme.BODY, 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size.x = w
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.custom_minimum_size = Vector2(_fs * 14, _fs * 0.5)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bar.add_theme_stylebox_override("background", UiTheme.box(UiTheme.PANEL, UiTheme.FINE, 1, 0))
	bar.add_theme_stylebox_override("fill", UiTheme.box(UiTheme.GOLD, UiTheme.GOLD, 0, 0))
	v.add_child(bar)
	var tick := func():
		var r := _loaded()
		bar.value = r
		var say := "檢查更新中" if r >= 1.0 else "載入遊戲檔案 %d%%" % (r * 100)
		if l.say != say:
			l.tell(say)
	tick.call()
	get_tree().process_frame.connect(tick)
	page.tree_exiting.connect(func(): get_tree().process_frame.disconnect(tick))

func _title_lines() -> Array:      # [文字, 字級, 顏色, 描邊]
	return [["L U N E X I A　　試玩版 v%s" % Game.VERSION, _fs, Hud.GOLD, 2], ["露涅希亞", _fs * 4, UiTheme.INK, 3], [Voyages.MAPS[world.land.id].line, _fs, UiTheme.BODY, 2]]

## 標題的按鈕排幾欄
func _title_cols() -> int:
	return 2 if _area.x > _area.y and _area.y < _fs * (12.5 + 3.2 * _title_buttons().size()) else 1

func _title_buttons() -> Array:
	var l := [["開始冒險", _set_out]]
	if not Game.quest_save.is_empty():
		l = [["繼續冒險", func(): _start(false, Game.quest_save)], ["重新開始", _set_out]]
	l.append(["角色：%s" % Heroes.name_of(_solo()), _show_heroes.bind(_show_title)])
	l.append(["多人連線（測試中）" if net.link.usable() else "這個版本不能連線", _show_net])
	if not OS.has_feature("android"):      # App 本來就是全螢幕
		l.append(["全螢幕", _fullscreen])
	return l

## 存檔記著人在哪張地圖。0.23 以前只有獵場村
func _saved_map(d: Dictionary) -> String:
	var map: String = first_map if d.is_empty() else Saved.text(d, "map", "hunt")
	return map if map in Voyages.MAPS else first_map

## 標題畫面的佈景：選的角色站在營火旁，同伴在另一側。look 是只讓他站出來看看，見 _set_hero
func _title_scene(who: String = _solo(), look: bool = false) -> void:
	_set_hero(who, look)
	if world.buddy_of(world.partner()) == null:
		world.remove_buddies()
		world.add_buddy()
	world.net = null
	var c: Vector2 = world.land.camp
	for e in [[player, c + Vector2(-1.5, -1.0), 3.5], [world.buddies[0].me, c + Vector2(1.5, 0.5), 3.9]]:
		var p: PlayerActor = e[0]
		p.pos = e[1]
		p.yaw = e[2]
		p.dir = p.facing()
		p.warp()
		p.arm(false, true)

func _title_cam(dt: float) -> void:
	_orbit += dt
	if page_kind == "hero":
		_hero_cam()
		return
	var c: Vector2 = world.land.camp
	var k := sin(_orbit * 0.16)
	var from := Land.ground(c.x - 3.3 + 0.35 * k, c.y - 4.4) + Vector3(0, 0.95 + 0.08 * sin(_orbit * 0.23), 0)
	var to := Land.ground(c.x + 1.0, c.y + 1.2) + Vector3(0, 1.35, 0)
	view.cam.position = to + (from - to) * maxf(1.0, player.body.tall / 1.95)      # 高大的站遠一點看，才不會佔滿畫面
	view.cam.position.y = maxf(view.cam.position.y, Land.height(view.cam.position.x, view.cam.position.z) + 0.5)
	view.cam.look_at(to)
	view.cam.fov = view.base_fov() * 0.92

## 單人遊戲用的角色
func _solo() -> String:
	return Heroes.solo(Game.settings.hero)

## 從頭開始。還沒選過角色的先選
func _set_out() -> void:
	if Game.settings.picked:
		_start(false)
	else:
		_show_heroes(_show_title, func(): _start(false), "開始冒險")

## 選角色：左邊挑人（直拿時在下面），站在營火旁的馬上換成那一位。按下 done 才算數，按返回就什麼都不變。
## back 是返回哪裡，go 是選好之後做什麼（沒給就是返回），now 是正在看哪一位
func _show_heroes(back: Callable, go: Callable = back, done: String = "選好了", multi: bool = false, now: String = "") -> void:
	if now == "":
		now = Heroes.valid(Game.settings.hero) if multi else _solo()
	_title_scene(now, true)
	_clear_page()
	page_kind = "hero"
	_redraw = _show_heroes.bind(back, go, done, multi, now)
	_hero_back = back
	var u := _fs / 12.0
	var tall := _area.x < _area.y
	page = Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	var w := minf(_area.x * (0.94 if tall else 0.5), _fs * 26.0)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.skin("win", maxi(1, _fs / 12), int(10 * u)))
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM if tall else Control.PRESET_CENTER_LEFT)
	frame.grow_horizontal = Control.GROW_DIRECTION_BOTH if tall else Control.GROW_DIRECTION_END
	frame.grow_vertical = Control.GROW_DIRECTION_BEGIN if tall else Control.GROW_DIRECTION_BOTH
	frame.offset_left += 0.0 if tall else _area.x * 0.03
	frame.offset_bottom -= _area.y * 0.03 if tall else 0.0
	page.add_child(frame)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(5 * u))
	v.custom_minimum_size.x = w - 20 * u
	frame.add_child(v)
	v.add_child(UiTheme.head("選擇角色", _fs))
	var g := GridContainer.new()
	g.columns = 2
	v.add_child(g)
	for id in Heroes.ORDER:
		if Heroes.DEFS[id].get("multi", false) and not multi:
			g.add_child(Control.new())      # 空著，男女才會各自對齊
			continue
		var b := UiTheme.choice(Heroes.name_of(id), _fs, id == now, _show_heroes.bind(back, go, done, multi, id))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = _fs * (2.3 if _area.y < _fs * 26 else 2.6)
		g.add_child(b)
	var say := UiTheme.label(Heroes.say(now), UiTheme.BODY)
	say.custom_minimum_size.y = _fs * 5.6      # 說明有長有短，換人時按鈕才不會上下跳
	v.add_child(say)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(8 * u))
	v.add_child(row)
	row.add_child(UiTheme.primary(_btn(done, func():
		Game.settings.hero = now
		Game.set_setting("picked", true)
		go.call()), _fs))
	row.add_child(_btn("返回", back))
	for b in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.add_child(page)

var _hero_back: Callable         ## 選角色的畫面按返回要去哪裡

## 選角色時鏡頭繞到哪一側
func _hero_turn() -> float:
	return 0.5 * sin(_orbit * 0.45)

## 選角色時的鏡頭：站在他面前慢慢左右繞，人放在面板以外的地方
func _hero_cam() -> void:
	var tall := _area.x < _area.y
	var high: float = maxf(player.body.tall, 1.95)
	view.cam.fov = view.base_fov() * 0.8
	var half := tan(deg_to_rad(view.cam.fov) / 2.0)
	var far := high / (0.86 if tall else 1.5) / half
	var a := player.yaw + _hero_turn()
	var mid := player.ground() + Vector3(0, high * 0.5, 0)
	view.cam.position = mid + Vector3(sin(a), 0.10, cos(a)) * far
	view.cam.position.y = maxf(view.cam.position.y, Land.height(view.cam.position.x, view.cam.position.z) + 0.4)
	view.cam.look_at(mid)
	if tall:
		view.cam.rotate_object_local(Vector3.RIGHT, -atan(0.48 * half))
	else:
		view.cam.rotate_object_local(Vector3.UP, atan(0.46 * half * _area.x / _area.y))

const NAMES := ["了白", "麥琪", "旅人", "獵手", "劍客", "弓手", "礦工", "斥候"]
var _code := ""

## 連線頁：左邊選名字、角色、開房間；右邊用數字鍵輸入代碼加入（手機瀏覽器叫不出鍵盤，所以自己畫）
func _show_net(note: String = "") -> void:
	_title_scene(Heroes.valid(Game.settings.hero))
	var u := _fs / 12.0
	var v := _overlay("net", "多人連線", "", ["最多四人。一個人開房間，把畫面左上角的四碼代碼告訴同伴，同伴輸入代碼加入。" if note == "" else note], [["返回", _show_title]])
	_redraw = _show_net.bind(note)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var tall := _area.x < _area.y      # 直拿時兩欄靠近一點才放得下
	row.add_theme_constant_override("separation", int((12 if tall else 26) * u))
	v.add_child(row)
	var left := VBoxContainer.new()
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", int(7 * u))
	row.add_child(left)
	var w := Vector2(_fs * (11.5 if tall else 13.0), _fs * 2.7)
	for e in [
		["名字：%s" % player.profile.name, func():
			player.profile.name = NAMES[(NAMES.find(player.profile.name) + 1) % NAMES.size()]
			Game.save_all()
			_show_net(note)],
		["角色：%s" % Heroes.name_of(Game.settings.hero), _show_heroes.bind(_show_net.bind(note), _show_net.bind(note), "選好了", true)],
		["開房間", func(): net.host(); _start(true)]]:
		var b := _btn(e[0], e[1])
		b.custom_minimum_size = w
		left.add_child(b)
	if net.link.can_share():
		var b := _btn("邀請同伴", net.link.share)
		b.custom_minimum_size = w
		left.add_child(b)
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", int(4 * u))
	row.add_child(right)
	var lb := _line(right, "", _fs * 2, UiTheme.LIT, 3)
	lb.custom_minimum_size.x = _fs * 13.4
	var show := func(): lb.tell("代碼 " + " ".join((_code + "____").left(4).split("")))
	show.call()
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", int(4 * u))
	g.add_theme_constant_override("v_separation", int(4 * u))
	right.add_child(g)
	for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "←", "0", "加入"]:
		var b := _btn(k, func():
			if k == "←":
				_code = _code.left(-1)
			elif k == "加入":
				if _code.length() == 4:
					net.join(_code)
					_start(true)
				return
			elif _code.length() < 4:
				_code += k
			show.call())
		b.custom_minimum_size = Vector2(_fs * 4.2, _fs * 2.5)
		g.add_child(b)

## 得到一個隱藏角色，就會他的技能樹。另一個方法是拜他為師，劇情還沒做
func _meet(who: String) -> void:
	if player.profile.growth != null:
		player.profile.growth.teach(who)

## 換主角。這個種族拿不了手上的武器時，順便換一把。look 是只讓他站出來看看：拿的是一份複本，自己的武器和背包都不會動到
func _set_hero(who: String, look: bool = false) -> void:
	if look and player.who == who:
		return
	var pf := Game.local_profile().twin() if look else Game.local_profile()
	pf.play_as(who)
	if player.who == who and player.profile == pf:
		return
	world.remove_player(player)
	player = world.add_player(pf, input, who)
	world.players.erase(player)
	world.players.push_front(player)
	hud.player = player
	touch.player = player
	player.body.near = 0.0      # 自己的主角貼近鏡頭時不要變透明
	player.body.set_near(0.0)
	_meet(who)

func _start(multi: bool, saved: Dictionary = {}) -> void:
	_clear_page()
	hud.reset()
	coach.reset()
	world.remove_buddies()
	if not multi:
		net.leave()
	world.net = net if multi else null
	world.use_map("hunt" if multi else _saved_map(saved))      # 多人連線目前只有獵場村的主線
	_set_hero(Heroes.valid(Game.settings.hero) if multi else _solo())
	if Game.settings.get("buddy", true) and not multi:
		world.add_buddy()
	world.reset()
	if not saved.is_empty():
		world.resume(saved)
		for b in world.buddies:
			b.follow_warp(player.pos, player.yaw)
	elif not multi:
		Game.quest_save = {}
	var inside := player.pos.x > Cave.X0
	_set_zone(inside)
	_travel = null
	view.fade(0.0)
	cam.yaw = player.yaw if not saved.is_empty() else 0.0
	cam.pitch = 0.26
	cam.refit()
	cam.step(0.0, player, view.cam, 0.0, true)
	touch.release_all()
	touch.visible = true
	touch.enabled = true
	hud.visible = true
	bag_btn.visible = true
	playing = true
	_here = world.land.place(player.pos, "")
	hud.zone("廢礦坑" if inside else _here)
	if world.buddy_of(world.partner()) != null and saved.is_empty():
		world.buddy_of(world.partner()).say("start")

func _fullscreen() -> void:
	var w := get_window()
	w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	if Game.settings.landscape:
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)

func _open_menu(t: String = "") -> void:
	if not playing or _travel != null or _at_stall() or page != null and page_kind == "boat":
		return
	touch.release_all()
	touch.enabled = false
	menu.home = Land.safe(player.pos)
	_brief()
	menu.open(player.profile, _fs, t)

## 告訴選單角色現在的樣子：身上的傷、附近有沒有敵人
func _brief() -> void:
	menu.hero = player
	menu.calm = world.nearest_enemy(player.pos, 14.0) == null

## 正在看公告欄或補給處的面板
func _at_stall() -> bool:
	return pack_page.visible or board_page.visible

## 站在哪個可以辦事的地方：board 公告欄、pack 補給處、boat 搭船、post 驛站，都不是就空的。多人連線只有主線，不用挑委託也不能搭船
func _spot() -> String:
	var at: Vector2 = player.pos
	if at.distance_to(world.land.spot("pack", at)) < 2.2:
		return "pack"
	if world.net == null and at.distance_to(world.land.spot("board", at)) < 2.6:
		return "board"
	if world.net == null and at.distance_to(world.land.spot("boat", at)) < 2.6:
		return "boat"
	if world.net == null and world.quest.post_here() != "":
		return "post"
	return ""

func _act() -> void:
	match _spot():
		"pack": _open_pack()
		"board": _open_board()
		"boat": _open_boat()
		"post": _open_menu("map")

## 搭船處：選要去哪一張地圖
func _open_boat() -> void:
	touch.release_all()
	touch.enabled = false
	var here: String = world.land.id
	var lines := []
	var ways := []
	for w in Voyages.WAYS[here]:
		lines.append(w[1])
		ways.append(["前往%s" % Voyages.MAPS[w[0]].name, func(): _clear_page(); _leave(_sail.bind(w[0]))])
	if world.quest.contract != "" and not world.quest.elsewhere():
		lines.append("手上的委託會留著，回到%s再繼續。" % Voyages.MAPS[here].name)
	if Voyages.WAIT.has(here):
		lines.append(Voyages.WAIT[here])
	_overlay("boat", Voyages.MAPS[here].stop, "", lines, ways + [["先不走", _stay]])
	_redraw = _open_boat

func _stay() -> void:
	_clear_page()
	touch.enabled = true

func _sail(map: String) -> String:
	world.sail(map)
	hud.reset()
	if Game.settings.get("buddy", true):
		world.add_buddy()
		world.buddies[-1].follow_warp(player.pos, player.yaw)
	return Voyages.MAPS[map].name

## 搭駕籠到另一處驛站
func _ride(id: String) -> void:
	if world.quest.no_ride() == "":
		menu.visible = false
		_leave(func() -> String:
			world.quest.ride(id)
			return world.land.places[world.quest.post_here()][0])

## 用紮營組在面前搭營地
func _pitch() -> void:
	if world.quest.no_camp() == "":
		menu.visible = false
		_leave(func() -> String:
			world.quest.pitch()
			return "營地", "grab")

## 單人時要不要同伴同行。改了馬上生效
func _set_buddy(on: bool) -> void:
	Game.set_setting("buddy", on)
	if not playing or world.net != null or on == (world.buddy_of(world.partner()) != null):
		return
	if on:
		world.add_buddy()
		world.buddies[-1].follow_warp(player.pos, player.yaw)
	else:
		world.remove_buddy(world.partner())

func _open_board() -> void:
	touch.release_all()
	touch.enabled = false
	board_page.open(player.profile, world.quest.contract, _fs)

func _on_picked(id: String) -> void:
	if id == "":
		world.quest.abandon()
	else:
		world.quest.accept(id)

func _open_pack() -> void:
	touch.release_all()
	touch.enabled = false
	pack_page.open(player.profile, _fs)

func _on_packed(ok: bool) -> void:
	touch.enabled = true
	if ok:
		Sfx.play("grab")
		world.quest.on_packed(player)

func _close_menu() -> void:
	touch.enabled = true

## 手機的返回鍵：一層一層往回退，在標題畫面才關掉遊戲
func go_back() -> void:
	if touch.editing:
		touch._finish_edit()
	elif menu.visible:
		if not menu.back():
			menu.close()
	elif pack_page.visible:
		pack_page._close(false)
	elif board_page.visible:
		board_page._close()
	elif page_kind == "net":
		_show_title()
	elif page_kind == "boat":
		_stay()
	elif page_kind == "hero":
		_hero_back.call()
	elif page_kind == "title":
		Game.save_all()
		get_tree().quit()
	elif playing and page == null:
		_open_menu()

func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KeyMap.code("menu") and playing:
		if menu.visible:
			menu.close()
		else:
			_open_menu()

# ---------- 流程 ----------
func _on_finished(win: bool) -> void:
	await get_tree().create_timer(1.8 if not win else 0.8).timeout
	if not playing or page != null:
		return
	if win and (world.net == null or world.quest.stage == 5):      # 等的時候房主可能已經重新開始了
		Sfx.mood("win")
		_show_over(true)
	elif not win and not player.alive():
		_show_over(false)

## 委託完成或倒下的畫面
func _show_over(win: bool) -> void:
	var pf := player.profile
	var q := world.quest
	if win and q.last.is_empty():      # 連線時進到已經打完的房間
		_overlay("over", "委託完成", "", ["這一場已經打完了。按「再來一次」，大家一起重新開始。"], [["再來一次", _again], ["回到標題", _show_title]])
	elif win:
		var l := ["報酬 %s　　身上共有 %s" % [Contracts.coin(q.last.get("pay", 0)), Contracts.coin(pf.coin)], "討伐 %d　等級 %d　費時 %d 分 %d 秒" % [world.kills, pf.level, int(world.time) / 60, int(world.time) % 60]]
		if q.last.get("name", "") == Contracts.DEFS.source.name:
			l.push_front("巨熊倒下了。礦坑深處的礦脈還在發光，污染沒有結束。")
		_overlay("over", "委託完成", q.last.get("name", ""), l,
			[["再來一次", _again] if world.net != null else ["繼續", _resume_play], ["回到標題", _show_title]])
	else:
		var d := []
		for k in q.lost:
			d.append("%s ×%d" % [Items.name_of(k), q.lost[k]])
		var btns := []
		if q.camped:
			btns.append(["回到營火", _retry.bind(false)])
		if world.net == null:
			btns.append(["回村休養", _retry.bind(true)])
		elif not q.camped:
			btns.append(["重新站起", _retry.bind(false)])
		_overlay("over", "你倒下了", "", ["掉了：" + "、".join(d) if not d.is_empty() else "身上沒有戰利品可掉。", ("%s能把你拖回營火" % Companions.DEFS[world.partner()].name if world.buddy_of(world.partner()) != null else "可以回到營火") + "，外面維持原狀；回村休養可以重新整備，但野獸會補上。" if q.camped and world.net == null else "用掉的補給不會補回來。"],
			btns + [["回到標題", _show_title]], 0.4)
	_redraw = _show_over.bind(win)
	touch.release_all()
	touch.enabled = false

## 連線打完之後再來一次：由房主帶大家一起重新開始
func _again() -> void:
	for b in page.find_children("*", "Button", true, false):
		if b.text == "再來一次":
			b.text = "等房主重新開始"
	net.again()

## 交付完留在村裡，繼續下一趟
func _resume_play() -> void:
	_clear_page()
	Sfx.mood("forest")
	touch.enabled = true

func _retry(home: bool = false) -> void:
	_clear_page()
	view.fade(1.0)
	await get_tree().create_timer(0.4).timeout
	world.retry(home)
	for b in world.buddies:
		b.follow_warp(player.pos, player.yaw)
	_set_zone(player.pos.x > Cave.X0)
	cam.yaw = player.yaw
	cam.step(0.0, player, view.cam, 0.0, true)
	view.fade(0.0)
	hud.reset()
	touch.enabled = true
	if world.net != null and world.quest.stage == 5:      # 倒下的時候同伴交了委託，站起來才看得到結算
		_on_finished(true)

func _on_travel(p, cave: bool) -> void:
	if p != player or _travel != null:
		return
	_leave(func() -> String:
		world.travel(p, cave)
		return "廢礦坑" if cave else world.land.portal_name)

## 換地方：畫面先淡出，全黑的時候做 act，再淡入。act 回傳到了之後要顯示的地名
func _leave(act: Callable, sound: String = "door") -> void:
	_travel = act
	touch.release_all()
	touch.enabled = false
	view.fade(1.0)
	Sfx.play(sound)

func _set_zone(cave: bool) -> void:
	Game.in_cave = cave
	view.set_zone(cave, world.land.reach)
	RenderingServer.global_shader_parameter_set("haze", SceneLook.light("haze")[world.land.id])
	world.land.visible = not cave
	world.cave.visible = cave

## 設定換了場景的畫風：畫面先淡出，全黑的時候換，再淡入。選單開著也照做
func _step_look() -> void:
	if (SceneLook.id != Game.settings.look) != _relook:
		_relook = not _relook
		if _travel == null:
			view.fade(1.0 if _relook else 0.0)
	if _relook and view.is_dark():
		_swap_look()

func _swap_look() -> void:
	SceneLook.choose(Game.settings.look)
	Game.settings.look = SceneLook.id      # 存檔裡是看不懂的名字
	loader.relook()
	world.relook()
	_set_zone(Game.in_cave)

func _on_player_event(p, what: String) -> void:
	if p != player:
		return
	if what == "hurt":
		hud.flash()
		Game.buzz(45)
	elif what == "parry":
		Game.buzz(30)
	elif what == "iai":
		Game.buzz(90)
	elif what == "heavy":
		Game.buzz(18)
	elif what == "level":
		hud.news(what, "升級！等級 %d　可用屬性點 %d" % [p.profile.level, p.profile.attr_pts])
		Sfx.play("level")
	elif what == "skill":
		var g: Growth = p.profile.growth
		hud.news(what, "%s熟練度 %d　可用技能點 %d" % [Arts.W[g.main].name, g.lv(), g.left()])
		Sfx.play("level", 1.2)
	elif what == "job":
		var g: Growth = p.profile.growth
		if g.job() < 0:
			hud.news(what, "%s熟練度 %d，可以選職業了" % [Arts.W[g.main].name, g.lv()], 4.0)
		else:
			hud.news(what, "%s：%s" % [Arts.stage_name(g.main, Arts.stage_at(g.lv())), g.title()], 4.0)
		Sfx.play("level")

## 依狀況換配樂
func _step_mood(dt: float) -> void:
	_mood_t -= dt
	if _mood_t > 0.0:
		return
	_mood_t = 0.4
	var m := "cave" if player.pos.x > Cave.X0 else "forest"
	if world.boss != null:
		m = "boss"
	else:
		for e in world.enemies:
			if e.alive() and not e.state in ["roam", "sleep"] and e.pos.distance_to(player.pos) < 20.0:
				m = "battle"
				_mood_t = 3.0
				break
	Sfx.mood(m)
	# 水聲、火聲依距離
	var p := player.pos
	var water := 0.0
	var fire := 9e9
	if p.x > Cave.X0:
		water = clampf(1.0 - p.distance_to(Cave.FALL) / 30.0, 0.0, 1.0)
		for t in world.fx._torches:
			fire = minf(fire, Vector2(t.x, t.z).distance_to(p) * 1.4)
	else:
		water = world.land.splash_at(p)
		for q in world.quest.hearths():
			fire = minf(fire, p.distance_to(q))
	Sfx.near(water * water, clampf(1.0 - fire / 8.0, 0.0, 1.0))

## 切到別的 App 時放開所有按鍵，免得回來後角色自己一直跑
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		go_back()
	if touch != null and (what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT):
		touch.release_all()

## 操作提示與要亮起來的按鍵。試玩版換成自己的
func _hints(dt: float) -> void:
	coach.step(dt, player)
	hud.hint = coach.text
	touch.marks = coach.marks

# ---------- 每格 ----------
func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_step_warm()
	_step_look()
	if _travel != null and view.is_dark():
		var name: String = _travel.call()
		_travel = null
		_set_zone(player.pos.x > Cave.X0)
		cam.yaw = player.yaw
		cam.pitch = 0.22
		cam.step(0.0, player, view.cam, 0.0, true)
		view.fade(0.0)
		touch.enabled = true
		_here = world.land.place(player.pos, "")
		hud.zone(name)
	var spot := _spot()
	act_btn.visible = spot != "" and playing and page == null and not menu.visible and not _at_stall() and not touch.editing and player.alive()
	if act_btn.visible:
		act_btn.text = {"board": "看公告欄", "pack": "補給處", "boat": Voyages.MAPS[world.land.id].act, "post": "驛站"}[spot]
	var paused: bool = (menu.visible or touch.editing or _at_stall() or page != null and page_kind == "boat") and world.net == null
	if playing and not paused:
		if _travel == null and not _relook:
			world.step(dt)
		net.step(dt)
		cam.step(dt, player, view.cam, world.shake)
		world.clear_view(view.cam.global_position, dt)
		var here := world.land.place(player.pos, _here)
		if here != _here and player.pos.x < Cave.X0:
			_here = here
			if here != "":
				hud.zone(here)
		_hints(dt)
		hud.step(dt)
		_step_mood(dt)
	elif not playing:
		_title_cam(dt)
		world.time += dt
		for p in world.players:
			p.present(dt)
		world.fx.ambient(dt, player)
		world.fx.step(dt)
	world.land.follow(_eye(), player.pos)
	world.fx.cam_basis = view.cam.global_basis
	var g := player.ground()
	RenderingServer.global_shader_parameter_set("player_pos", g)
	var cave := g.x > Cave.X0
	RenderingServer.global_shader_parameter_set("lamp", Vector4(0.42, 0.34, 0.24, 8.0) if cave else Vector4(0, 0, 0, 1))
	Sfx.ear(_ears(g), view.cam.global_basis.x)
	var low := clampf(1.0 - player.hp / (player.profile.max_hp() * 0.3), 0.0, 1.0) if playing else 0.0
	view.look(delta, hud.hurt, low, 1.0 if player.eye_on else 0.0, 0.0 if world.rift.visible else world.punch, world.fxs.rush)      # 次元斬不要色散，刀痕才會是純銀白
	view.rift(world.rift)
	RenderingServer.global_shader_parameter_set("cine", 1.0 if player.state == "iai" and player.iai_p != 1 and (player.t > 0.12 or player.iai_p == 2) else 0.0)
	hud.cine = world.rift.bars
	hud.move_a = world.rift.title
	var cover: bool = menu.visible or _at_stall() or page != null      # 有面板打開時，後面只留場景，按鍵和大字都收起來
	touch.modulate.a = 0.0 if cover else 1.0 - world.rift.bars
	bag_btn.modulate.a = touch.modulate.a
	wound_btn.visible = playing and not cover and not touch.editing and hud.wound_at.has_area()
	wound_btn.position = hud.wound_at.position
	wound_btn.size = hud.wound_at.size
	map_btn.visible = playing and not cover and not touch.editing
	map_btn.position = Vector2(_area.x * 0.5 - _fs * 7.0, 0)
	map_btn.size = Vector2(_fs * 14.0, _fs * 2.8)
	hud.modulate.a = 0.0 if cover and world.net == null else 1.0      # 多人連線時世界不會停，留著血條
	hud.quiet = cover
	bag_btn.disabled = world.rift.bars > 0.3
	_fps_n += 1
	_fps_t += delta
	if _fps_t > 1.0:
		var f := _fps_n / _fps_t
		hud.fps_text = "%d FPS　%d 行" % [roundi(f), view.world_vp.size.y if _area.x > _area.y else view.world_vp.size.x]
		if world.rift.bars <= 0.0:      # 放大招時的影格率不列入畫質調整
			view.auto_tune(f, _fps_t)
		_fps_t = 0.0
		_fps_n = 0

## 耳朵在哪裡：鏡頭與主角之間
func _ears(g: Vector3) -> Vector3:
	return view.cam.global_position.lerp(g, 0.6)
