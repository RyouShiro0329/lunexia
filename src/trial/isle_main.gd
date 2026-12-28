extends "res://src/core/main.gd"
## 走路檢查與拍月霞風景用的場景（tools/isle_driver.gd），不匯出。沒有委託、不會存檔，右上角可以直接傳送到每個地點。
## 給主人的月霞試玩版是正式版本身：tools/build_web.sh isle。

class IsleQuest extends Quest:
	func reset() -> void:
		contract = ""
		checkpoint = world.land.start
	func title() -> String:
		return "月霞"
	func marker() -> Variant:
		return null

const MAP := "tsukika"
## 傳送到這幾個地方時站在最好看的位置：[x, z, 面向（度，0 是北、90 是西）, 仰角]
const VIEW := {"castle": [84, -206, 24, 0.02], "fall": [-68, -140, 354, 0.02], "shrine": [62, -262, 38, 0.04], "port": [-6, -404, 0, 0.12]}
var go_btn: Button

func _ready() -> void:
	Game.settings.buddy = false
	var p := Game.local_profile()
	for k in Items.GEAR:
		p.bag[k] = 1
	super()
	touch.skip = ["order"]
	go_btn = _btn("地點", _show_places)
	ui.add_child(go_btn)
	ui.move_child(go_btn, menu.get_index())
	touch.taps.append(go_btn)
	_layout()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--isle="):
			var d: Node = load("res://tools/isle_driver.gd").new()
			d.main = self
			d.arg = a.get_slice("=", 1)
			add_child(d)

func _make_world() -> GameWorld:
	var w := GameWorld.new(MAP)
	w.quest = IsleQuest.new(w)
	return w

func _layout() -> void:
	super()
	if go_btn == null:
		return
	var u := _fs / 12.0
	go_btn.custom_minimum_size = Vector2(_fs * 4.4, _fs * 2.5)
	go_btn.reset_size()
	go_btn.position = Vector2(bag_btn.position.x - _fs * 4.4 - 8 * u, bag_btn.position.y)

func _title_lines() -> Array:
	return [["露涅希亞", _fs * 4, UiTheme.INK, 3], ["月霞風景與走路檢查", _fs * 3 / 2, UiTheme.GOLD, 2]]

func _title_buttons() -> Array:
	return [["從村莊出發", func(): _start(false)], ["挑地點開始", func(): _start(false); _show_places()], ["全螢幕", _fullscreen]]

## 月霞沒有同伴，標題畫面也只站主角一個人
func _title_scene(who: String = _solo(), look: bool = false) -> void:
	super(who, look)
	world.remove_buddies()

func _start(multi: bool, saved: Dictionary = {}) -> void:
	super(multi, saved)
	_warp("home", false)

func _show_places() -> void:
	if not playing:
		return
	touch.release_all()
	touch.enabled = false
	var v := _overlay("places", "要去哪裡", "", [], [["關閉", _close_places]], 0.45)
	var g := GridContainer.new()
	g.columns = 5 if _area.x > _area.y else 3
	for k in world.land.places:
		var b := _btn(world.land.places[k][0], _warp.bind(k))
		b.custom_minimum_size = Vector2(minf(_fs * 8.6, _area.x * 0.86 / g.columns), _fs * 2.7)
		g.add_child(b)
	v.add_child(g)
	v.move_child(g, 2)

func _close_places() -> void:
	_clear_page()
	touch.enabled = true

func _warp(k: String, say := true) -> void:
	_close_places()
	var at: Vector2 = world.land.start if k == "home" else world.land.arrive(k)
	var c: Vector2 = world.land.places[k][1]
	var yaw := atan2(c.x - at.x, c.y - at.y) if at.distance_to(c) > 1.0 else 0.0
	var tilt := 0.16
	if VIEW.has(k):
		at = Vector2(VIEW[k][0], VIEW[k][1])
		yaw = deg_to_rad(VIEW[k][2])
		tilt = VIEW[k][3]
	player.respawn(at, yaw)
	player.arm(false, true)
	for b in world.buddies:
		b.follow_warp(player.pos, yaw)
	cam.yaw = yaw
	cam.pitch = tilt
	cam.refit()
	cam.step(0.0, player, view.cam, 0.0, true)
	_here = "" if say else world.land.place(player.pos, "")

func _spot() -> String:
	return ""

func _process(delta: float) -> void:
	super(delta)
	go_btn.visible = playing and page == null and not menu.visible and not touch.editing
