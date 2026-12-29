extends "res://src/core/main.gd"
## 斜俯視試玩：月霞的一小塊，鏡頭可以和現在的背後鏡頭互換。只在試玩頁用，不匯出到正式版。

class TopQuest extends Quest:      # 沒有委託，也不會存檔
	func reset() -> void:
		contract = ""
		checkpoint = world.land.start
	func title() -> String:
		return ""
	func marker() -> Variant:
		return null

const MAP := "tsukika"
## 地點：名稱、站在哪裡、面向（0 是地圖的上方）、另外放幾隻魔物
const SPOTS := {
	"shrine": ["山中小社", Vector2(92.0, 168.0), 0.0, [["wolf", 101.0, 175.0], ["wolf", 80.0, 169.0], ["bog", 98.0, 158.0], ["bog", 104.0, 160.0], ["boar", 77.0, 159.0]]],
	"wood": ["林中殘兵", Vector2(196.0, 146.0), 0.0, [["bog", 193.0, 155.0], ["bog", 200.0, 157.0], ["crawl", 197.0, 162.0], ["bone", 184.0, 150.0], ["bone", 186.0, 143.0], ["sold", 194.0, 172.0], ["sold", 199.0, 174.0], ["lant", 196.0, 179.0]]],
	"rail": ["吞軌者", Vector2(190.0, 117.0), 0.0, [["rail", 190.0, 130.0]]],
	"home": ["穗月村", Vector2(151.0, 279.0), 0.0, []]}
const FLAT_TILT := 22.0      ## 背後鏡頭時，主角的 2D 圖從多高往下畫（度）
const RANGES := [["近", 0.6], ["中", 1.0], ["遠", 1.6]]
const KIT := {"tonic": 5, "moss": 3, "flask": 1, "splint": 1, "arrow": 30}
const MOODS := {
	"night": {"name": "霧夜", "night": Vector3(0.50, 0.57, 0.63), "mist": Vector3(0.32, 0.37, 0.38), "thick": 0.62, "rich": 0.80, "grey": 0.30, "rise": 1.6, "own": 0.60},
	"dusk": {"name": "黃昏", "night": Vector3(0.98, 0.78, 0.62), "mist": Vector3(0.66, 0.54, 0.46), "thick": 0.46, "rich": 0.45, "grey": 0.12, "rise": 2.0, "own": 0.0},
	"day": {"name": "白天", "night": Vector3(1.0, 1.0, 0.98), "mist": Vector3(0.62, 0.68, 0.70), "thick": 0.28, "rich": 0.0, "grey": 0.05, "rise": 1.2, "own": 0.0}}

var tcam: TopCamera
var tview: TopView
var mood := "night"
var place := "shrine"
var quick := HBoxContainer.new()     ## 右上角的一排：視角、光線、遠近、地點與角色
var omens := Omens.new()
var flat := FlatHero.new()          ## 主角的 2D 畫法
var _taught := {}                   ## 兩種線各提示過幾次
var _keys := {}
var _from := 0
var _cost := 0.0                    ## 這一秒裡，每格從頭到送出繪圖花多久的總和（微秒）
var _cost_n := 0
var prep := TopPrep.new()            ## 標題畫面的準備
var _direct := false                ## 遊戲畫面現在是不是直接送到螢幕

func _ready() -> void:
	Game.settings.buddy = false
	Body.real = true      # 長劍照真實劍術、跑步持在胸前（模型工作台那一套）
	Body.front = true
	Guard.on = true
	Feel.on = true
	Sfx.add("res://assets/haunt")
	NewLook.on = true      # 先給主人看新造型和 2D 畫法，面板可以切回來
	FlatHero.on = true
	Gear.worn = Gear.FULL.duplicate()
	if Game.first_run or not Game.settings.hero in Heroes.ORDER:
		Game.settings.hero = "Q2"
	_kit()
	tcam = TopCamera.new()
	cam = tcam
	super()
	omens.world = world
	world.add_child(omens)
	world.add_child(flat)
	touch.skip = ["order"]
	ui.add_child(quick)
	ui.move_child(quick, menu.get_index())
	for e in ["view", "mood", "range", "more"]:
		_keys[e] = _btn("", _press_quick.bind(e))
		quick.add_child(_keys[e])
	touch.taps.append_array(quick.get_children())
	world.land._sea.material_override.render_priority = 6      # 海面排在陸地後面畫。先畫的話，被整片陸地蓋住的海也要一個像素一個像素算完
	_use_mood()
	_switch(true)
	_warm_n = 9      # 特效的準備改由 TopPrep 排進進度條
	RenderingServer.frame_post_draw.connect(func():
		_cost += Time.get_ticks_usec() - _from
		_cost_n += 1)
	_layout()
	var tests := Array(OS.get_cmdline_user_args()).filter(func(a): return a.begins_with("--top="))
	if tests.is_empty() or tests[0].begins_with("--top=prep"):
		prep.begin(self)
	for a in tests:
		var d: Node = load("res://tools/top_driver.gd").new()
		d.main = self
		d.arg = a.get_slice("=", 1)
		add_child(d)

## 武器全給、招式全會，每一把先配好四招與核心，進去就能打
func _kit() -> void:
	var p := Game.local_profile()
	for w in Arts.CAST:
		p.growth.teach(w)
	for k in Items.GEAR:
		p.bag[k] = 1
	p.growth.free = true
	p.growth.pick("greatsword" if Game.settings.hero == "K2" else "sword")
	p.stash = true

func _make_world() -> GameWorld:
	var w := GameWorld.new(MAP)
	w.quest = TopQuest.new(w)
	return w

func _make_view() -> PixelView:
	tview = TopView.new()
	tview.mood.set_shader_parameter("noise_l", ModelLib.tex("noise"))
	return tview

func _eye() -> Vector3:
	return tcam.focus if tcam.on else super()

func _switch(top: bool) -> void:
	tcam.on = top
	tview.use(top)
	var b := tcam.back()
	RenderingServer.global_shader_parameter_set("top", Vector4(b.x, b.y, b.z, 1.0 if top else 0.0))
	cam.step(0.0, player, view.cam, 0.0, true)
	tview.align()

func _warm_up() -> void:
	pass      # 改由 TopPrep 在讀完檔案之後做。開場就做的話，檔案還沒讀進來，做好的著色器沒有人拿著會被丟掉，之後又要重做一次

## 每一種特效的著色器放一小片在鏡頭前，由 TopPrep 一片一片畫過去，打起來才不會卡一下。斜俯視的鏡頭只看得到幾十公尺外的東西，
## 原本貼在眼前的那些要往外推，這裡另外補上試玩才有的
func warm() -> void:
	super._warm_up()
	for m in _warm.duplicate():      # 礦坑和瀑布的不用準備，這四個地點都沒有，標題可以少等一點
		var mt: ShaderMaterial = m.material_override
		if mt == null or mt.shader.resource_path.get_file().get_basename() in ["cave", "cave_o", "fall"]:
			_warm.erase(m)
			m.free()
	for s in ["haunt", "flat_hero", "omens"]:
		var m := MeshInstance3D.new()
		m.mesh = Haunt._card() if s == "haunt" else _warm[0].mesh
		if s == "omens":
			m.material_override = omens.material_override
		else:
			m.material_override = ShaderMaterial.new()
			m.material_override.shader = load("res://shaders/%s.gdshader" % s)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.cam.add_child(m)
		_warm.append(m)
	for mt in ModelLib.make_mats():      # 魔導具的魔石、一次丟出好幾把的槍：一批一起畫的方塊模型
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ModelLib.mesh("gemon")
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.002), Vector3.ZERO))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = mt
		n.position.z = -1.0
		view.cam.add_child(n)
		_warm.append(n)
	var shade := MeshInstance3D.new()      # 只投影子、沒有材質的那一種（2D 怪物的影子）
	shade.mesh = CapsuleMesh.new()
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	view.cam.add_child(shade)
	shade.position.z = -TopCamera.AWAY + view.cam.near + 1.0
	_warm.append(shade)
	for m in _warm:
		m.position.z -= view.cam.near + 1.0
		m.extra_cull_margin = 100.0

func prepared() -> bool:
	return super() and not prep.on

func _loaded() -> float:
	return prep.ratio if prep.on else super()

func go_back() -> void:
	if not prep.on:
		super()

func _use_mood() -> void:
	var m: Dictionary = MOODS[mood]
	for k in ["night", "mist", "thick", "rich", "grey"]:
		tview.mood.set_shader_parameter(k, m[k])

func _title_cam(dt: float) -> void:
	if not tcam.on:
		super(dt)
		return
	cam.step(dt, player, view.cam, 0.0, true)

## 這盞燈照得到的範圍有沒有碰到畫面。照不到的不送進著色器，每個像素就少算一盞
func _seen(p: Vector3, reach: float) -> bool:
	var v := p - view.cam.global_position
	var b := view.cam.global_basis
	var h := tview.high() * 0.5
	return absf(v.dot(b.y)) < h + reach and absf(v.dot(b.x)) < h * view.world_vp.size.x / view.world_vp.size.y + reach

func _step_lamps() -> void:
	var c := tcam.focus
	var l: Array = []
	var g := player.ground()
	var own: float = MOODS[mood].own      # 主角腰間的提燈，走到沒有燈的地方也看得清楚自己和對手
	if own > 0.0:
		l.append([-1.0, [g + Vector3(0, 1.3, 0), 1.0, Color(1.0, 0.72, 0.42) * own]])
	for e in world.enemies:
		if e is Haunt and e.kind == "lant" and e.alive() and e.pos.distance_to(player.pos) < 22.0:
			l.append([1.0, [e.at() + Vector3(0, 1.5, 0), 1.0, Color(1.0, 0.70, 0.36) * 0.8]])
	for f in get_tree().get_nodes_in_group("firepot"):
		if f.lit():
			l.append([0.5, [f.b + Vector3(0, 0.5, 0), 2.0, Color(1.0, 0.55, 0.22)]])
	for h in world.land._halos:
		var d: float = h[0].distance_to(c)
		if d < 22.0 + 10.0 * tcam.wide:
			l.append([d, h])
	l = l.filter(func(q): return _seen(q[1][0], 14.4 if q[1][1] > 1.5 else 9.6))
	l.sort_custom(func(a, b): return a[0] < b[0])
	var at := PackedVector4Array()
	var col := PackedVector3Array()
	var now := Time.get_ticks_msec() * 0.001
	for i in 14:
		if i < l.size():
			var h: Array = l[i][1]
			var big: float = h[1]
			at.append(Vector4(h[0].x, h[0].y, h[0].z, 9.0 if big > 1.5 else 6.0))
			var q: Color = h[2].lerp(Color(1.0, 0.93, 0.82), 0.35)      # 光暈的顏色拿來照地面太橘
			var s := 1.7 if big > 1.5 else 1.2
			s *= 1.0 - (0.16 if big > 1.5 else 0.048) * (0.5 + 0.5 * sin(now * 9.0 + i * 5.0) * sin(now * 5.3 + i))      # 火光晃得比燈籠多
			col.append(Vector3(q.r, q.g, q.b) * s)
		else:
			at.append(Vector4.ZERO)
			col.append(Vector3.ZERO)
	tview.mood.set_shader_parameter("lamps", at)
	tview.mood.set_shader_parameter("tints", col)
	tview.mood.set_shader_parameter("count", mini(14, l.size()))
	tview.mood.set_shader_parameter("hero", Vector4(g.x, g.y, g.z, MOODS[mood].rise))

func _process(delta: float) -> void:
	_from = Time.get_ticks_usec()
	if prep.on:
		prep.step()
	world.calm = 14.0 * tcam.wide + 8.0 if tcam.on else 48.0
	tview.zoom = tcam.wide
	tcam.high = tview.high()
	world.land.sun.directional_shadow_max_distance = TopCamera.AWAY + tcam.reach(1.0) if tcam.on else 42.0
	super(delta)
	if _fps_t == 0.0 and _cost_n > 0:      # 左下角順便寫每格的程式花多久：幀數掉而這個數字小，就是畫面太重，反過來是程式太重
		hud.fps_text += "　程式 %d 毫秒" % roundi(_cost / _cost_n / 1000.0)
		_cost = 0.0
		_cost_n = 0
	if tcam.on:
		_step_lamps()
		tview.align()
	world.land.sun.layers |= FlatHero.LAYER      # 燈也照圖層分，不加的話小圖裡沒有太陽
	NewLook.step(player.body.rig)
	flat.step(delta, player, view.cam, TopCamera.TILT if tcam.on else deg_to_rad(FLAT_TILT), TopView.per_m() if tcam.on else FlatHero.NEAR_M)
	omens.thin = tcam.on
	omens.step(tcam.back() * 0.5 if tcam.on else Vector3.ZERO, view.cam.global_basis, tview.high() / view.world_vp.size.y * (2.0 if TopView.sharp else 1.0))
	quick.visible = playing and page == null and not menu.visible and not touch.editing
	quick.modulate.a = 1.0 - world.rift.bars

## 斜俯視的鏡頭在 60 公尺外，照原本的算法砍中的聲音會小到聽不見，所以耳朵放在主角身邊
func _ears(g: Vector3) -> Vector3:
	return g + tcam.back() * 2.0 if tcam.on else super(g)

# ---------- 右上角的按鈕 ----------
func _press_quick(k: String) -> void:
	match k:
		"view":
			_switch(not tcam.on)
		"mood":
			mood = MOODS.keys()[(MOODS.keys().find(mood) + 1) % MOODS.size()]
			_use_mood()
		"range":
			var i := RANGES.find_custom(func(r): return is_equal_approx(r[1], tcam.wide))
			tcam.wide = RANGES[(i + 1) % RANGES.size()][1]
			tview.zoom = tcam.wide
			tcam.high = tview.high()
		"more":
			_show_more()
	_name_keys()

func _name_keys() -> void:
	var r := RANGES.filter(func(q): return is_equal_approx(q[1], tcam.wide))
	_keys.view.text = "視角\n" + ("斜俯視" if tcam.on else "背後")
	_keys.mood.text = "光線\n" + MOODS[mood].name
	_keys.range.text = "遠近\n" + (r[0][0] if not r.is_empty() else "中")
	_keys.more.text = "地點\n角色"
	_keys.mood.disabled = not tcam.on      # 背後鏡頭就是正式版現在的樣子
	_keys.range.disabled = not tcam.on

## 遊戲畫面本來先畫在一張圖上，再貼到視窗、再複製到螢幕。手機橫著拿不用轉方向，就直接送到螢幕，少貼一次整個畫面
func _straight() -> void:
	var on := screen_c.rotation == 0.0
	RenderingServer.viewport_attach_to_screen(screen.get_viewport_rid(), Rect2(Vector2.ZERO, _area) if on else Rect2(), DisplayServer.MAIN_WINDOW_ID if on else DisplayServer.INVALID_WINDOW_ID)
	if on != _direct:
		_direct = on
		var root := get_tree().root.get_viewport_rid()
		RenderingServer.viewport_set_parent_viewport(screen.get_viewport_rid(), RID() if on else root)      # 外面那層停掉的話，裡面的要自己獨立才會畫
		RenderingServer.viewport_set_active(root, not on)

func _layout() -> void:
	super()
	_straight()
	if prep.on:
		prep.relay()
	if _keys.is_empty():
		return
	var u := _fs / 12.0
	quick.add_theme_constant_override("separation", int(4 * u))
	var w := minf(_fs * 4.5, (_area.x - 60 * u) / _keys.size() - 4 * u)
	for b in _keys.values():
		b.custom_minimum_size = Vector2(w, _fs * 3.2)
		b.add_theme_font_size_override("font_size", _fs)
	quick.reset_size()
	quick.position = Vector2(bag_btn.position.x - quick.get_combined_minimum_size().x - 8 * u, (8 if _area.x > _area.y else 46) * u)
	_name_keys()

func _show_more() -> void:
	touch.release_all()
	touch.enabled = false
	var wide := _area.x > _area.y
	var v := _overlay("places", "地點與角色", "", [], [["關閉", _close_more]], 0.45)
	var at := GridContainer.new()
	at.columns = SPOTS.size() if wide else 2
	at.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for k in SPOTS:
		at.add_child(_choice(SPOTS[k][0], k == place, _go.bind(k)))
	var who := GridContainer.new()
	who.columns = 4 if wide else 2
	who.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for id in Heroes.ORDER:
		if not Heroes.DEFS[id].get("multi", false):
			who.add_child(_choice(Heroes.name_of(id), id == _solo(), _pick.bind(id)))
	var i := 2
	var rows: Array[Control] = [at, _rule_row(wide), _weight_row(), who, _flat_row(wide)]
	if not wide:      # 橫著拿的時候高度剛好放得下，不夠再多一條線
		rows.insert(3, UiTheme.rule(_fs))
	for g in rows:
		v.add_child(g)
		v.move_child(g, i)
		i += 1
	_redraw = _show_more

## 手機橫著拿只放得下六排，格擋和畫面粗細擠同一排
func _rule_row(wide: bool) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 4 if wide else 2
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for on in [true, false]:
		g.add_child(_choice("格擋：新規則" if on else "格擋：原本", Guard.on == on, func():
			Guard.on = on
			_show_more()))
	for on in [true, false]:
		g.add_child(_choice("畫面：精細" if on else "畫面：像素", TopView.sharp == on, func():
			TopView.sharp = on
			tview.fit(_area)
			_show_more()))
	return g

## 揮擊的快慢，讓主人自己比
func _weight_row() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 3
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for w in Feel.WEIGHTS:
		g.add_child(_choice("揮擊：" + w[0], is_equal_approx(Feel.weight, w[1]), func():
			Feel.weight = w[1]
			_show_more()))
	return g

## 主角穿哪一套、用哪種畫法。新造型只有狼人和米諾陶斯男生有
func _flat_row(wide: bool) -> GridContainer:
	var g := GridContainer.new()
	var both := NewLook.can(_solo())
	g.columns = 4 if wide and both else 2
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if both:
		for on in [true, false]:
			g.add_child(_choice("造型：新做" if on else "造型：原本", NewLook.on == on, func():
				NewLook.on = on
				_show_more()))
	for on in [true, false]:
		g.add_child(_choice("主角：2D 畫法" if on else "主角：3D", FlatHero.on == on, func():
			FlatHero.on = on
			_show_more()))
	return g

func _choice(text: String, on: bool, cb: Callable) -> Button:
	var b := UiTheme.choice(text, _fs, on, cb)
	b.custom_minimum_size = Vector2(_fs * 7.4, _fs * 2.6)
	return b

func _close_more() -> void:
	_clear_page()
	touch.enabled = true

func _pick(id: String) -> void:
	Game.settings.hero = id
	Game.settings.picked = true
	Game.save_soon()
	_set_hero(id)
	_go(place)

# ---------- 流程 ----------
func _title_lines() -> Array:
	return [["露涅希亞", _fs * 4, UiTheme.INK, 3], ["斜俯視試玩", _fs * 3 / 2, UiTheme.GOLD, 2], ["地上的金線擋得住，但是很耗耐力，耐力見底就破防。\n紅線擋不住，要翻滾躲開。\n右上角可以換地點、角色，也能切回現在的背後鏡頭。", _fs, UiTheme.BODY, 2]]

func _title_buttons() -> Array:
	return [["開始", func(): _start(false)], ["全螢幕", _fullscreen]]

func _title_scene(who: String = _solo(), look: bool = false) -> void:
	super(who, look)
	world.remove_buddies()

func _start(multi: bool, saved: Dictionary = {}) -> void:
	super(multi, saved)
	_go(place)

func _go(k: String) -> void:
	_clear_page()
	place = k
	var q: Array = SPOTS[k]
	world._clear_field()
	world.spawn_all()
	for e in q[3]:
		if Haunt.K.has(e[0]) and not Haunt.here():      # 怪物圖不在公開倉庫，沒放進來就只有原本的魔物
			continue
		world.add_enemy(make(e[0], Vector2(e[1], e[2]), world.enemies.size()))
	var pf := player.profile
	for i in Items.PACK:      # 其他補給清空，超重會跑不快
		pf.bag[i] = KIT.get(i, 0)
	pf.changed.emit()
	player.respawn(q[1], q[2])
	player.ult = 100.0
	hud.reset()
	view.fade(0.0)
	cam.yaw = q[2]
	cam.pitch = 0.2
	cam.refit()
	cam.step(0.0, player, view.cam, 0.0, true)
	touch.release_all()
	touch.enabled = true
	_here = world.land.place(player.pos, "")
	hud.zone(q[0])
	_name_keys()

func make(kind: String, p: Vector2, i: int) -> Enemy:
	if not Haunt.K.has(kind):
		return world.make_enemy(kind, p, i)
	return RailBear.new(world, p, i) if kind == "rail" else Haunt.new(world, kind, p, i)

## 倒下就在原地點重來，不掉東西
func _on_finished(win: bool) -> void:
	if win:
		return
	await get_tree().create_timer(1.8).timeout
	if playing and not player.alive():
		_go(place)

func _say_line(k: String, seen: bool, dt: float) -> void:
	_taught[k + "_t"] = _taught.get(k + "_t", 0.0) - dt
	if seen and _taught.get(k, 0) < 4 and _taught[k + "_t"] <= 0.0:
		_taught[k] = _taught.get(k, 0) + 1
		_taught[k + "_t"] = 2.6

func _spot() -> String:
	return ""

## 第一次看到金線、紅線的時候說明，各說四次就不再說
func _hints(dt: float) -> void:
	hud.hint = ""
	if Guard.on and player.alive():
		var red := false
		var gold := false
		for e in world.enemies:
			if e.alive() and e.pos.distance_to(player.pos) < 9.0:
				var o: Dictionary = e.omen()
				red = red or o.get("hard", false)
				gold = gold or not o.is_empty() and not o.hard
		_say_line("red", red, dt)
		_say_line("gold", gold, dt)
		if _taught.get("red_t", 0.0) > 0.0:
			hud.hint = "紅線擋不住，翻滾或走開"
		elif _taught.get("gold_t", 0.0) > 0.0:
			hud.hint = "金線擋得住，但很耗耐力；線長滿的瞬間才按格擋，會彈開攻擊"
	touch.marks = []
