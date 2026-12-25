extends "res://src/trial/trial_main.gd"
## 畫風試玩版的進入點：同一個試招場，上方四顆按鈕即時切換寫實程度，用來在手機上比較畫面和影格率。
## 換畫風要重做整個場景，所以重新載入這個場景，站的位置和鏡頭留著。

const LOOKS := ["現在", "只換場景", "五頭身", "七頭身"]
var bar := HBoxContainer.new()

func _ready() -> void:
	Look.apply(Look.pick)
	ModelLib.forget()
	Game.settings.fps = true
	super()
	bar.add_theme_constant_override("separation", 4)
	ui.add_child(bar)
	ui.move_child(bar, menu.get_index())
	for i in LOOKS.size():
		var b := _btn(LOOKS[i], _swap.bind(i))
		b.modulate = Color(1.0, 0.86, 0.55) if i == Look.pick else Color(1, 1, 1, 0.72)
		bar.add_child(b)
	_layout()
	player.profile.equip("dao")
	world.field = Look.keep.get("field", "wolf")
	_begin(0)
	if Look.keep.has("pos"):
		player.respawn(Look.keep.pos, Look.keep.yaw)
		player.arm(true, true)
		cam.yaw = Look.keep.cam
		cam.step(0.0, player, view.cam, 0.0, true)
	hud.banner("畫風：" + LOOKS[Look.pick], 1.6)

func _swap(k: int) -> void:
	if k == Look.pick:
		return
	Look.pick = k
	Look.keep = {"field": world.field, "pos": player.pos, "yaw": player.yaw, "cam": cam.yaw}
	touch.release_all()
	view.fade(1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().reload_current_scene()

func _layout() -> void:
	super()
	var u := _fs / 12.0
	for b in bar.get_children():
		b.custom_minimum_size = Vector2(_fs * 5.0, _fs * 2.5)
	bar.reset_size()
	bar.position = Vector2(_area.x / 2 - bar.get_combined_minimum_size().x / 2, _area.y - _fs * 2.5 - 8 * u)      # 上面中間是試招場的說明
