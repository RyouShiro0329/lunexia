extends "res://src/core/main.gd"
## 招式試玩版的進入點。地圖、戰鬥、介面都是正式版的，只換掉流程：沒有委託，武器全給，直接進試招場。
## 這一輪的主角是雙手劍・魔劍士的新技能樹，第一次開就拿好、配好。

const TrialWorld := preload("res://src/trial/world.gd")
const TrialHud := preload("res://src/trial/hud.gd")
const TrialMenu := preload("res://src/trial/menu.gd")

var quick := HBoxContainer.new()     ## 右上角：弦月特效、武器、技能、試招場
var _look: Button                    ## 換弦月的特效畫法，按一下換下一種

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
	for e in [["weapon", "武器"], ["skill", "技能"], ["field", "試招場"]]:
		quick.add_child(_btn(e[1], _open_tab.bind(e[0])))
	quick.add_child(_btn("重擺", func(): _go(world.field)))
	_look = _btn("", func(): Reap.look = (Reap.look + 1) % Reap.LOOKS.size())
	quick.add_child(_look)
	quick.move_child(_look, 0)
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
		b.custom_minimum_size = Vector2(_fs * 3.5, _fs * 2.5)
	quick.reset_size()
	quick.position = Vector2(_area.x - quick.get_combined_minimum_size().x - 10 * u, 8 * u)

func _title_lines() -> Array:
	return [["露涅希亞", _fs * 4, UiTheme.INK, 3], ["招式試玩版（試作）", _fs * 3 / 2, UiTheme.GOLD, 2], ["雙手劍的魔劍士換了新的技能樹：\n月牙打遠，月輪打近，滿級只走得完一條。\n其他武器和職業照舊，一樣可以玩。", _fs, UiTheme.BODY, 2]]

func _title_cols() -> int:
	return 2 if _area.x > _area.y else 1

func _title_buttons() -> Array:
	var l := [["試魔劍士・月牙", _moon.bind(0)], ["試魔劍士・月輪", _moon.bind(1)]]
	if not Game.first_run:
		l.append(["照上次的繼續", func(): _start(false)])
	return l + [["全螢幕", _fullscreen]]

## 熟練度 150，照一條路線配好點數就開打
func _moon(side: int) -> void:
	menu.profile = player.profile
	menu.moon(side, Arts.MAX_LV)
	_start(false)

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
	_look.text = Reap.LOOKS[Reap.look].name
	quick.modulate.a = 1.0 - world.rift.bars
	quick.visible = playing and not menu.visible and not touch.editing
