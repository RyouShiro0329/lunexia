extends "res://src/core/main.gd"
## 招式試玩版的進入點。地圖、戰鬥、介面都是正式版的，只換掉流程：沒有委託，武器全給，直接進試招場。
## 這一輪的主角是雙手劍・魔劍士的新技能樹，第一次開就拿好、配好。

const TrialWorld := preload("res://src/trial/world.gd")
const TrialHud := preload("res://src/trial/hud.gd")
const TrialMenu := preload("res://src/trial/menu.gd")

var quick := HBoxContainer.new()     ## 右上角：武器、技能、試招場
var swap: Button                     ## 切換次元斬的新舊版
var tone: Button                     ## 切換重做版的收尾聲
var _tone := 0

func _ready() -> void:
	var p := Game.local_profile()
	for k in Items.GEAR:
		p.bag[k] = 1
	if Game.first_run or p.old:
		for w in Arts.ORDER:
			p.growth.data[w] = Growth.fresh(w).merged({"lv": Arts.MAX_LV}, true)
	p.growth.touch()
	quick.alignment = BoxContainer.ALIGNMENT_END
	super()
	touch.skip = ["item", "eye", "order", "use"]
	ui.add_child(quick)
	ui.move_child(quick, menu.get_index())
	swap = _btn("次元斬：新", _swap)      # 只在拿刀、核心是次元斬時出現
	ui.add_child(swap)
	ui.move_child(swap, menu.get_index())
	tone = _btn("收尾聲：1", _next_tone)
	ui.add_child(tone)
	ui.move_child(tone, menu.get_index())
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
	return TrialWorld.new()

func _make_hud() -> Hud:
	return TrialHud.new()

func _make_menu() -> Menu:
	var m := TrialMenu.new()
	m.world = world
	return m

func _layout() -> void:
	super()
	var u := _fs / 12.0
	for b in quick.get_children():
		b.custom_minimum_size = Vector2(_fs * 4.0, _fs * 2.5)
	quick.reset_size()
	quick.position = Vector2(_area.x - quick.get_combined_minimum_size().x - 10 * u, 8 * u)
	if tone == null:
		return
	swap.custom_minimum_size = Vector2(_fs * 7.0, _fs * 2.5)
	swap.reset_size()
	swap.position = Vector2(_area.x - swap.size.x - 10 * u, 12 * u + _fs * 2.5)
	tone.custom_minimum_size = swap.custom_minimum_size
	tone.reset_size()
	tone.position = swap.position + Vector2(0, swap.size.y + 4 * u)

func _title_lines() -> Array:
	return [["露涅希亞", _fs * 4, UiTheme.INK, 3], ["招式試玩版（試作）", _fs * 3 / 2, UiTheme.GOLD, 2], ["這一輪試刀的次元斬：按住核心鍵蓄力，放開就斬。\n右上角可以隨時切換重做版和原本的。\n重做版按得越久範圍越大，「收尾聲」可以換三種。", _fs, UiTheme.BODY, 2]]

func _title_cols() -> int:
	return 2 if _area.x > _area.y else 1

func _title_buttons() -> Array:
	var l := [["試刀・次元斬", _rift.bind(true)], ["試魔劍士・月牙", _moon.bind(0)]]
	if not Game.first_run:
		l.append(["照上次的繼續", func(): _start(false)])
	return l + [["全螢幕", _fullscreen]]

## 熟練度 150，照一條路線配好點數就開打
func _moon(side: int) -> void:
	menu.profile = player.profile
	menu.moon(side, Arts.MAX_LV)
	_start(false)

## 拿刀、選好會次元斬的職業就開打
func _rift(on: bool) -> void:
	var g: Growth = player.profile.growth
	player.profile.equip("dao")
	g.free = true
	g.of("dao").job = maxi(0, Arts.node("dao", "rift").job)
	g.of("dao").off = ""
	g.touch()
	g.set_core("rift")
	world.neo = on
	_start(false)

func _swap() -> void:
	if player.state != "iai":
		world.neo = not world.neo
		world.message.emit("次元斬換成%s" % ("重做版" if world.neo else "原本的"), 1.4)

## 換下一種收尾聲，按下去就先放一次給人聽
func _next_tone() -> void:
	if player.state == "iai":
		return
	_tone = (_tone + 1) % RiftNeo.ENDS.size()
	world.rift.boom = RiftNeo.ENDS[_tone][0]
	Sfx.play(world.rift.boom)
	world.message.emit("收尾聲 %d：%s" % [_tone + 1, RiftNeo.ENDS[_tone][1]], 1.4)

func _show_title() -> void:
	quick.visible = false
	super()

func _start(_multi: bool, _saved: Dictionary = {}) -> void:
	_clear_page()
	hud.reset()
	world.remove_buddies()
	world.net = null
	world.reset()
	touch.visible = true
	touch.enabled = true
	hud.visible = true
	playing = true
	_go(world.field)

func _go(f: String) -> void:
	world.go(f)
	_set_zone(f == "bear")
	hud.reset()
	view.fade(0.0)
	cam.yaw = 0.0
	cam.pitch = 0.26
	cam.refit()
	cam.step(0.0, player, view.cam, 0.0, true)
	touch.release_all()
	touch.enabled = true
	_home = false

func _open_tab(t: String) -> void:
	if not playing:
		return
	touch.release_all()
	touch.enabled = false
	menu.open(player.profile, _fs, t)

func _open_menu() -> void:
	_open_tab(menu.tab)

func _set_buddy(_on: bool) -> void:
	pass

func _spot() -> String:
	return ""

func _on_travel(_p, _cave: bool) -> void:
	pass

func _on_finished(_win: bool) -> void:
	pass

func _process(delta: float) -> void:
	coach.reset()
	super(delta)
	bag_btn.visible = false
	quick.modulate.a = 1.0 - world.rift.bars
	quick.visible = playing and not menu.visible and not touch.editing
	swap.modulate.a = quick.modulate.a
	swap.visible = quick.visible and player.weapon_id() == "dao" and player.core_id() == "rift"
	tone.visible = swap.visible and world.neo
	tone.modulate.a = quick.modulate.a
	tone.text = "收尾聲：%d" % (_tone + 1)
	swap.text = "次元斬：%s" % ("新" if world.neo else "舊")

## 重做版次元斬的著色器也先各畫一次，第一次放才不會卡
func _warm_up() -> void:
	super()
	for s in ["tear", "pane", "shade", "scar"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.003
		mm.mesh = q
		mm.instance_count = 1
		mm.set_instance_custom_data(0, Color(0, 0.5, 0.003, 2))
		var n: GeometryInstance3D = MultiMeshInstance3D.new() if s == "tear" else MeshInstance3D.new()
		if s == "tear":
			n.multimesh = mm
		else:
			n.mesh = q
		var mt := ShaderMaterial.new()
		mt.shader = load("res://src/trial/%s.gdshader" % s)
		n.material_override = mt
		n.position = Vector3(0.1, 0.05, -1.0)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.cam.add_child(n)
		_warm.append(n)
