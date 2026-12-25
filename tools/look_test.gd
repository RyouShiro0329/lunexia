extends Node
## 畫風試玩版的檢查：兩種畫風來回切兩輪，換完要能動、武器與腳底位置正常，並各存一張圖。
## 用法：SHOT_DIR=資料夾 tools/run_local.sh 120 res://tools/look_test.tscn

func _ready() -> void:
	reparent.call_deferred(get_tree().root)
	_go.call_deferred()

func _go() -> void:
	get_tree().current_scene = null      # 不然換場景時會連這個檢查一起刪掉
	get_tree().change_scene_to_file("res://src/trial/look.tscn")
	var bad := 0
	var r := 0
	for k in [1, 0, 1]:
		r += 1
		await _wait(8)
		var m = get_tree().current_scene
		if Look.pick != k:
			m.player.profile.equip("sword")
			m._swap(k)
			await _wait(16)
			m = get_tree().current_scene
		if r > 1 and m.player.weapon_id() != "sword":
			bad += 1
			print("✗ 換畫風後武器變成 ", m.player.weapon_id())
		if Look.level != k or not m.playing or m.world.enemies.is_empty() or m.player.pos.distance_to(m.world.center()) > 12.0:
			bad += 1
			print("✗ 切到 %d 失敗：level %d playing %s 敵人 %d" % [k, Look.level, m.playing, m.world.enemies.size()])
		print("畫風 %d：節點 %d、貼圖 %.1f MB、網格與緩衝 %.1f MB" % [k, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1e6])
		var d := OS.get_environment("SHOT_DIR")
		if d != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/look_%d_%d.png" % [d, r, k])
	var v = get_tree().current_scene      # 「看村莊」要真的站到村莊入口，而且沒有會追人的敵人
	v._village()
	await _wait(12)
	if v.player.pos.distance_to(v.world.forest.start) > 3.0 or v.world.field != "dummy":
		bad += 1
		print("✗ 看村莊：人在 %s、敵人 %d" % [v.player.pos, v.world.enemies.size()])
	if OS.get_environment("SHOT_DIR") != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_DIR") + "/look_village.png")
	print("畫風切換通過" if bad == 0 else "畫風切換有 %d 個錯" % bad)
	get_tree().quit(1 if bad else 0)

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame
