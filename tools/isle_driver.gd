extends Node
## 月霞的拍照與檢查。用法：xvfb-run godot --rendering-method gl_compatibility res://src/trial/isle.tscn -- --isle=shots --out=資料夾，前面可加 LOOK=pixel 換場景畫風、HERO=X2 換角色
var main
var arg := ""
var out := "/tmp/isle"

const VIEWS := {      # 名稱: [x, z, 鏡頭朝向（度，0 是北、90 是西）, 仰角, 距離]
	"home": [150, 270, 0, 0.18, 7.0], "south": [150, 262, 180, 0.12, 7.0], "shrine": [62, -262, 38, -0.02, 5.6], "fall": [-22, -120, 292, -0.05, 6.0],
	"v1": [150, 268, 330, 0.14, 7.0], "v2": [168, 296, 50, 0.14, 7.0], "v3": [138, 258, 330, 0.12, 7.0], "v4": [146, 300, 330, 0.12, 6.0], "t1": [-14, 58, 10, 0.12, 6.0], "f1": [-52, -140, 330, 0.02, 7.0], "c1": [95, -192, 0, 0.14, 7.0], "c2": [98, -176, 270, 0.12, 6.0], "c3": [92, -178, 90, 0.12, 6.0], "g1": [100, -170, 34, 0.02, 6.0], "s1": [60, -256, 280, 0.12, 6.0], "p1": [-5, -336, 180, 0.14, 7.0], "p2": [0, -350, 60, 0.12, 6.0], "p3": [-8, -352, 280, 0.12, 6.0], "p4": [-5, -362, 0, 0.12, 6.0],
	"pool": [-68, -140, 354, -0.12, 6.0], "port": [-5, -335, 180, 0.12, 7.0], "peak": [-150, 128, 150, 0.22, 7.0], "castle": [84, -206, 24, -0.10, 6.5], "keep": [112, -150, 40, -0.2, 7.0], "town": [108, -196, 330, 0.10, 7.0], "pier": [-6, -408, 0, 0.10, 7.0], "salt2": [340, -60, 90, 0.1, 7.0], "light": [-296, -350, 200, 0.0, 7.0], "tea": [-5, 62, 200, 0.12, 6.0], "bamboo": [322, 175, 0, 0.12, 6.0], "salt": [368, -60, 200, 0.2, 7.0], "sea": [-300, -350, 230, 0.12, 6.0]}

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	if OS.get_environment("LOOK") != "":      # 用哪一種場景畫風拍：oil 或 pixel
		Game.settings.look = OS.get_environment("LOOK")
	if OS.get_environment("HERO") != "":
		Game.settings.hero = OS.get_environment("HERO").get_slice(",", 0)
	RenderingServer.render_loop_enabled = false      # 等待時不畫，快很多；要配 --fixed-fps
	await get_tree().create_timer(0.8).timeout
	await call("_" + arg.get_slice(":", 0))
	get_tree().quit()

func _go(v: Array) -> void:
	main.player.respawn(Vector2(v[0], v[1]), deg_to_rad(v[2]))
	main.player.arm(false, true)
	main.cam.yaw = deg_to_rad(v[2])
	main.cam.pitch = v[3]
	main.cam.dist = v[4]
	main.cam.step(0.0, main.player, main.view.cam, 0.0, true)

func _save(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_jpg(out.path_join(n + ".jpg"), 0.9)

const EYES := {"map": [[0, 760, -640], [0, 0, 10]], "mapc": [[-20, 95, -330], [80, 30, -140]], "mapv": [[120, 60, 200], [150, 5, 290]], "mapf": [[-52, 30, -165], [-74, 22, -100]], "mapm": [[120, 90, -40], [-165, 70, 110]], "mapr": [[92, 32, -186], [115, 36, -150]], "mapp": [[-60, 45, -470], [0, 3, -350]]}
## 從高處看整座島
func _map(k: String) -> void:
	main.set_process(false)
	RenderingServer.global_shader_parameter_set("haze", Vector4(60.0, 0.0008 if k == "map" else 0.0025, 1.05, 0.8))
	var c: Camera3D = main.view.cam
	var e: Array = EYES[k]
	c.far = 2500.0
	c.global_position = Vector3(e[0][0], e[0][1], e[0][2])
	c.look_at(Vector3(e[1][0], e[1][1], e[1][2]))
	main.world.land.follow(c.global_position, Vector2.ZERO)
	for i in 4:
		await get_tree().process_frame
	await _save(k)
	main.set_process(true)

## 標題與選角色的畫面，HERO 可以寫好幾個（逗號分隔）
func _title() -> void:
	for id in OS.get_environment("HERO").split(","):
		Game.settings.hero = id
		main._orbit = 0.0
		main._show_title()
		await get_tree().create_timer(0.4).timeout
		await _save("title_" + id)
		main._show_heroes(main._show_title)
		await get_tree().create_timer(0.4).timeout
		await _save("pick_" + id)

func _shots() -> void:
	main._start(false)
	main.world.remove_buddies()
	main.world._clear_field()
	main.hud.visible = false
	main.touch.visible = false
	main.touch.enabled = false
	main.bag_btn.modulate.a = 0.0
	main.go_btn.modulate.a = 0.0
	var want: PackedStringArray = arg.get_slice(":", 1).split(",") if ":" in arg else PackedStringArray(VIEWS.keys())
	for k in want:
		if k.begins_with("map"):
			await _map(k)
			continue
		_go(VIEWS[k] if k in VIEWS else Array(k.split_floats("_")))      # 也可以直接寫數字：x_z_方向_仰角_距離
		for i in 8:
			await get_tree().process_frame
		await _save(k)
		var v: RID = main.view.world_vp.get_viewport_rid()
		var n := []
		for t in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
			n.append([RenderingServer.viewport_get_render_info(v, t, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(v, t, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
		print(k, " 次數與三角形（畫面、影子）", n, "　", main.world.land.place(main.player.pos, ""))

## 每個地點各拍一張，站在傳送會到的位置往中心看。--isle=spots:0/3 是分三份跑的第一份
func _spots() -> void:
	main._start(false)
	main.world.remove_buddies()
	main.world._clear_field()
	main.hud.visible = false
	main.touch.visible = false
	var part := arg.get_slice(":", 1).split("/") if ":" in arg else PackedStringArray(["0", "1"])
	var l: Land = main.world.land
	var keys: Array = l.places.keys()
	for i in range(int(part[0]), keys.size(), int(part[1])):
		var at: Vector2 = l.arrive(keys[i])
		var d: Vector2 = l.places[keys[i]][1] - at
		_go([at.x, at.y, rad_to_deg(atan2(d.x, d.y)), 0.14, 7.0])
		for k in 8:
			await get_tree().process_frame
		await _save("%02d_%s" % [i, keys[i]])

## 每個村民各拍一張：站的地方對不對、有沒有卡在東西裡。--isle=folk:0/3 是分三份跑的第一份
func _folk() -> void:
	main._start(false)
	main.world.remove_buddies()
	main.world._clear_field()
	main.hud.visible = false
	main.touch.visible = false
	var part := arg.get_slice(":", 1).split("/") if ":" in arg else PackedStringArray(["0", "1"])
	var c: Camera3D = main.view.cam
	for i in range(int(part[0]), main.world.folk.size(), int(part[1])):
		var f = main.world.folk[i]
		_go([f.me.pos.x + sin(f.me.yaw) * 5.0, f.me.pos.y + cos(f.me.yaw) * 5.0, 0, 0.1, 6.0])
		for k in 40:
			await get_tree().process_frame
		var a: Vector3 = f.me.ground()
		var o: Vector3 = Vector3(sin(f.me.yaw + 0.5), 0, cos(f.me.yaw + 0.5))
		print("%02d %s 離起點 %.1f 公尺，高 %.2f，地面 %.2f" % [i, f.name, f.me.pos.distance_to(main.world.land.folk[i][1]), f.me.y, main.world.land._terrain(f.me.pos.x, f.me.pos.y)])
		main.set_process(false)
		main.player.body.root.visible = false
		c.global_position = a + o * 4.2 + Vector3(0, 1.7, 0)
		c.look_at(a + Vector3(0, 0.8, 0))
		await _save("folk_%02d" % i)
		main.player.body.root.visible = true
		main.set_process(true)

## 從頭到尾沿著每條路走一遍，卡住就記下來。用 --headless 跑
func _walk() -> void:
	main._start(false)
	main.world.remove_buddies()
	main.world._clear_field()
	var roads: Array = main.world.land.info.roads
	var bad := 0
	var only := arg.get_slice(":", 1).split(",") if ":" in arg else PackedStringArray()      # 只走哪幾條，好幾個一起跑比較快
	for n in roads.size():
		for back in [n % 2 == 1]:
			if not only.is_empty() and not str(n) in only:
				continue
			var r: Array = roads[n].duplicate()
			if back:
				r.reverse()
			_go([r[0][0], r[0][1], 0, 0.15, 6.0])
			var t := 0.0
			for q in r.slice(1):
				var to := Vector2(q[0], q[1])
				if not main.world.enemies.is_empty():      # 出門夠久再經過聚落，野獸會補上；這裡只查路通不通
					main.world._clear_field()
				var w := 0.0
				while main.player.pos.distance_to(to) > 1.6 and w < 4.0:
					var d: Vector2 = to - main.player.pos
					main.cam.yaw = atan2(d.x, d.y)
					main.input.move = Vector2(0, 1)
					await get_tree().process_frame
					w += 1.0 / 30.0
				t += w
				if w >= 4.0:
					bad += 1
					var by := []
					for i in range(-1, 2):
						for j in range(-1, 2):
							for c in main.world.land._cols.get(main.world.land._ck(main.player.pos.x + i * 2.0, main.player.pos.y + j * 2.0), []):
								if Vector2(c.x, c.z).distance_to(main.player.pos) < c.r + 0.8 and not c in by:
									by.append(c)
					print("最近的野獸：", main.world.nearest_enemy(main.player.pos, 9.0) != null, "　姿勢：", main.player.state)
					print("旁邊：", by.map(func(c): return [c.kind, snappedf(c.x, 0.1), snappedf(c.z, 0.1), snappedf(c.r, 0.1), snappedf(c.h, 0.1)]))
					print("卡住：第 %d 條路%s，想到 %s，停在 %s，高 %.1f，地面 %.1f" % [n, "（回程）" if back else "", to, main.player.pos, main.player.y, main.world.land._terrain(main.player.pos.x, main.player.pos.y)])
					_go([to.x, to.y, 0, 0.15, 6.0])
			main.input.move = Vector2.ZERO
			print("第 %d 條路%s 走完，%.0f 秒" % [n, "（回程）" if back else "", t])
	print("走路檢查：卡住 %d 處" % bad)
