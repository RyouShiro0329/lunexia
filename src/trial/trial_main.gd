extends "res://src/core/main.gd"
## 招式試玩版的進入點。地圖、戰鬥、介面都是正式版的，只換掉流程：沒有委託，武器全給，直接進試招場。
## 十種武器都換成新技能樹了：標題選「全部學會」直接試，或照正式規則自己配點。

const TrialWorld := preload("res://src/trial/world.gd")
const TrialHud := preload("res://src/trial/hud.gd")
const TrialMenu := preload("res://src/trial/menu.gd")

var _taught := {}
var quick := HBoxContainer.new()     ## 右上角：武器、技能、試招場

func _ready() -> void:
	var p := Game.local_profile()
	for w in Arts.CAST:
		p.growth.teach(w)
	for k in Items.GEAR.keys() + Wear.DEFS.keys():
		if k != "":
			p.bag[k] = 1
	if Game.first_run or p.old:
		for w in Arts.ORDER + Arts.CAST:
			p.growth.data[w] = Growth.fresh(w).merged({"lv": Arts.MAX_LV}, true)
	p.growth.touch()
	quick.alignment = BoxContainer.ALIGNMENT_END
	super()
	touch.skip = ["eye", "order", "use"]
	p.stash = true
	ui.add_child(quick)
	ui.move_child(quick, menu.get_index())
	for e in [["bag", "背包"], ["weapon", "裝備"], ["skill", "技能"], ["field", "試招場"]]:
		quick.add_child(_btn(e[1], _open_tab.bind(e[0])))
	quick.add_child(_btn("重擺", func(): _go(world.field)))
	touch.taps.append_array(quick.get_children())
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
		b.custom_minimum_size = Vector2(_fs * 3.6, _fs * 2.5)
	quick.reset_size()
	quick.position = Vector2(_area.x - quick.get_combined_minimum_size().x - 10 * u, 8 * u)

func _title_lines() -> Array:
	return [["露涅希亞", _fs * 4, UiTheme.INK, 3], ["招式試玩版（試作）", _fs * 3 / 2, UiTheme.GOLD, 2], ["新規則：打對身體，傷害多五成。\n毛皮怕砍、厚皮怕刺、頭骨和結晶怕砸。\n你穿的護具也一樣：皮甲和鎖子甲怕刺，鐵甲怕砸。", _fs, UiTheme.BODY, 2]]

func _title_cols() -> int:
	if _area.x < _area.y:
		return 1
	return 3 if _area.y < _fs * 30 and _area.x > _fs * 48 else 2      # 又寬又扁的手機，三排會超出畫面

func _title_buttons() -> Array:
	var l := [["試護具與負重", _begin_wear], ["試戰錘，打對身體", _begin_hammer], ["全部學會，直接試", _begin.bind(0)], ["試受傷、醫療與合成", _begin_hurt], ["熟練度 150，自己配點", _begin.bind(Arts.MAX_LV)]]
	if not Game.first_run:
		l.append(["照上次的繼續", func(): _start(false)])
	return l + [["全螢幕", _fullscreen]]

## n 是 0 就全部學會；不然每把武器都是這個熟練度，從選職業開始自己配，所以直接打開技能頁
func _begin(n: int) -> void:
	menu.profile = player.profile
	menu._rule(n)
	_start(false)
	if n > 0:
		_open_tab("skill")

## 換上戰錘、照「碎甲」路線把招式配好，直接打三種靶子
func _begin_hammer() -> void:
	menu.profile = player.profile
	menu._rule(0)
	player.profile.equip("hammer")
	player.profile.growth.choose(0)
	player.profile.growth.plan(0)
	world.field = "flesh"
	_start(false)

## 試護具：三個靶子分別用砍、刺、砸打你，先打開裝備頁挑一件穿
func _begin_wear() -> void:
	menu.profile = player.profile
	menu._rule(0)
	world.field = "wear"
	_start(false)
	_open_tab("weapon")

## 會受傷的試法：給一套補給和材料，直接進狼群
func _begin_hurt() -> void:
	menu.profile = player.profile
	menu._rule(0)
	world.sandbox.god = false
	world.stock(true)
	world.field = "wolf"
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
	_brief()
	menu.calm = true      # 試招場的稻草野豬、還沒殺過來的敵人都不算
	menu.open(player.profile, _fs, t)

func _open_menu(t: String = "") -> void:
	_open_tab(t if t != "" else menu.tab)

func _set_buddy(_on: bool) -> void:
	pass

func _spot() -> String:
	return ""

func _on_travel(_p, _cave: bool) -> void:
	pass

func _on_finished(_win: bool) -> void:
	pass

func _process(delta: float) -> void:
	super(delta)
	bag_btn.visible = false
	quick.modulate.a = 1.0 - world.rift.bars
	quick.visible = playing and not menu.visible and not touch.editing

func _hints(_dt: float) -> void:
	hud.hint = _teach()
	touch.marks = ["item"] if hud.hint != "" else []

## 第一次受傷、第一次快沒命的時候教一次藥品鍵
func _teach() -> String:
	if not playing or world.sandbox.god or not player.alive():
		return ""
	var todo: Array = player.wounds.plan(true)
	if player.state == "tend":
		_taught.tend = true
	if player.hot > 0.0:
		_taught.sip = true
	if not _taught.has("tend") and not todo.is_empty() and todo[1] != "":
		return "%s：按住藥品鍵，用%s%s" % [player.wounds.title(todo[0]), Items.name_of(todo[1]), Wounds.DEFS[todo[0]].act]
	if not _taught.has("sip") and player.hp < player.top() * 0.6 and player.profile.count("tonic") > 0:
		return "點一下藥品鍵，喝蜜鹽角補生命"
	return ""
