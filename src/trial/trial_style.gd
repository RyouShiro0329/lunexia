extends "res://src/trial/trial_main.gd"
## 畫風試玩版的進入點：同一個試招場，上方按鈕即時切換現在的畫風與新畫風，也能直接走進村莊看，用來在手機上比較畫面和影格率。
## 換畫風要重做整個場景，所以重新載入這個場景，站的位置和鏡頭留著。

const LOOKS := ["現在", "新畫風"]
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
	bar.add_child(_btn("看村莊", _village))
	bar.add_child(_btn("上限 %d" % Game.settings.cap, _cap))
	_layout()
	if Look.keep.is_empty():      # 換畫風之後沿用手上那把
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
	player.profile.changed.disconnect(player.refresh_equipment)      # 角色資料會留著，舊的主角不用再跟著換武器
	Look.keep = {"field": world.field, "pos": player.pos, "yaw": player.yaw, "cam": cam.yaw}
	touch.release_all()
	view.fade(1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().reload_current_scene()

## 影格率上限在 60 與 30 之間切換，用來比較手機的溫度
func _cap() -> void:
	Game.set_setting("cap", 30 if Game.settings.cap != 30 else 60)
	bar.get_child(-1).text = "上限 %d" % Game.settings.cap

## 站到村莊入口。敵人換成不會動的稻草野豬，才不會被追著打
func _village() -> void:
	_go("dummy")
	player.respawn(world.forest.start, 0.0)
	player.arm(false, true)
	cam.step(0.0, player, view.cam, 0.0, true)

func _layout() -> void:
	super()
	for b in bar.get_children():
		b.custom_minimum_size = Vector2(_fs * 5.0, _fs * 2.5)
	bar.reset_size()
	bar.position = Vector2(_area.x / 2 - bar.get_combined_minimum_size().x / 2, _fs * 2.1)      # 放在試招場說明的下面；最下面會跳出村民說的話
