extends Node
## 開發用：自動操作並截圖。用法：godot -- --dev=<劇本>
## shot 開場、tour 森林巡禮、cave 礦坑巡禮、anim 主角連拍、foes 敵人連拍、fight=<武器> 自動對戰、play 自動跑完整個委託、
## menu 選單、heavy、charge、layout

var main
var arg := ""
var out := "user://"
var events := {}
var side := false       ## 姿勢檢查用：把鏡頭擺到角色側前方
var sheet: Image
var cells := 0
var cols := 6

func _process(_dt: float) -> void:
	if side:
		var p: PlayerActor = main.player
		var f := p.facing()
		var c := p.ground() + Vector3(0, 0.85, 0)
		main.view.cam.position = c + Vector3(f.x, 0, f.y).rotated(Vector3.UP, 1.0) * 3.3 + Vector3(0, 0.35, 0)
		main.view.cam.look_at(c)

func _ready() -> void:
	var name := arg.get_slice("=", 1)
	out = OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	await get_tree().create_timer(0.3).timeout
	Game.reset_progress()
	if name == "title":
		await _wait(1.0)
		await _save("title")
		get_tree().quit()
		return
	main._start(false)
	await get_tree().process_frame
	match name:
		"shot": await _shot_script()
		"fight": await _fight()
		"poses": await _poses()
		"menu": await _menu()
		"heavy": await _heavy()
		"charge": await _charge()
		"layout": await _layout_edit()
		"tour": await _tour()
		"cave": await _cave()
		"anim": await _anim()
		"foes": await _foes()
		"play": await _play()
		"hud": await _hud()
		"iairules": await _iai_rules()
		"shots": _shots()
		"rift": await _rift()
		"pack": await _pack()
		"resume": await _resume()
		"trap": await _trap()
		"perf": await _perf()
		"film": await _film()
		"spam": await _spam()
	get_tree().quit()

# ---------- 逐格推進的連拍 ----------
func _run(n: int, dt: float = 1.0 / 30.0) -> void:
	for i in n:
		main.world._hold = 0.0
		main.world.step(dt)

func _look_from(from: Vector3, to: Vector3) -> void:
	main.view.cam.position = from
	main.view.cam.look_at(to)
	main.world.fx.cam_basis = main.view.cam.global_basis
	RenderingServer.global_shader_parameter_set("player_pos", main.player.ground())
	RenderingServer.global_shader_parameter_set("lamp", Vector4(0.42, 0.34, 0.24, 8.0) if main.player.pos.x > Cave.X0 else Vector4(0, 0, 0, 1))

func _frame() -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return main.view.world_vp.get_texture().get_image()

func _cell(crop: Rect2 = Rect2(0.2, 0.0, 0.6, 1.0)) -> void:
	var im: Image = await _frame()
	var s := Vector2(im.get_size())
	var r := Rect2i(s * crop.position, s * crop.size)
	im = im.get_region(r)
	im.convert(Image.FORMAT_RGB8)
	if sheet == null or cells == 0:
		sheet = Image.create(r.size.x * cols, r.size.y * 8, false, Image.FORMAT_RGB8)
	if r.size.y * (cells / cols + 1) <= sheet.get_height():
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, r.size), Vector2i((cells % cols) * r.size.x, cells / cols * r.size.y))
	cells += 1

func _sheet_done(n: String) -> void:
	if sheet == null:
		return
	var rows := ceili(float(cells) / cols)
	var h := sheet.get_height() / 8
	sheet.get_region(Rect2i(0, 0, sheet.get_width(), mini(8, rows) * h)).save_png(out.path_join(n + ".png"))
	cells = 0
	sheet = null

func _solo(keep: int = -1) -> void:
	for i in range(main.world.enemies.size() - 1, -1, -1):
		if i != keep:
			main.world.enemies[i].root().queue_free()
			main.world.enemies.remove_at(i)

func _tour() -> void:
	main.set_process(false)
	main.world.remove_buddies()
	var F: Forest = main.world.forest
	_run(10)
	var spots := [
		["t_start", Forest.ground(F.start.x, F.start.y - 5.5) + Vector3(0.6, 2.0, 0), Forest.ground(F.start.x, F.start.y + 4.0) + Vector3(0, 1.2, 0)],
		["t_square", Forest.ground(5.5, -40.0) + Vector3(0, 3.4, 0), Forest.ground(-4.0, -29.0) + Vector3(0, 1.2, 0)],
		["t_stall", Forest.ground(-0.4, -30.4) + Vector3(0, 1.8, 0), Forest.ground(-6.0, -31.8) + Vector3(0, 1.3, 0)],
		["t_gatein", Forest.ground(-1.6, -28.0) + Vector3(0, 2.2, 0), Forest.ground(-3.0, -17.0) + Vector3(0, 2.0, 0)],
		["t_gateout", Forest.ground(-2.0, -8.5) + Vector3(0, 2.2, 0), Forest.ground(-3.0, -18.0) + Vector3(0, 2.0, 0)],
		["t_top", Vector3(-1.0, 34.0, -12.0), Vector3(-1.0, 0, -31.0)],
		["t_house", Forest.ground(-1.5, -33.5) + Vector3(0, 1.9, 0), Forest.ground(5.0, -26.0) + Vector3(0, 2.6, 0)],
		["t_river", Vector3(0.5, 3.4, -4.0), Vector3(9.0, 0.0, 8.0)],
		["t_bridge", Vector3(BRX(-6.0), 2.4, BRZ(-8.5)), Vector3(Forest.BR.x, 0.8, Forest.BR.y)],
		["t_fall", Vector3(-31.0, 2.2, Forest.river_z(-31.0) + 0.5), Vector3(-45.0, 4.5, Forest.river_z(-45.0))],
		["t_wall", Forest.ground(2.0, 32.0) + Vector3(0, 1.8, 0), Vector3(Forest.PX, 5.0, 44.0)],
		["t_portal", Vector3(1.0, Forest.TOP + 2.2, 43.2), Vector3(Forest.PX - 0.6, Forest.TOP + 1.8, 52.0)],
		["t_back", Vector3(Forest.PX, Forest.TOP + 2.4, 46.0), Vector3(2.0, 2.0, 10.0)],
		["t_wide", Vector3(20, 30, -60), Vector3(0, 0, 10)],
	]
	for s in spots:
		var a = s[1]
		main.player.pos = Vector2(s[2].x, s[2].z)
		main.player.warp()
		main.player.body.root.visible = false
		_run(3)
		_look_from(a, s[2])
		main.world.forest.sun.reset_physics_interpolation()
		await _save(s[0])

func BRX(s: float) -> float:
	return Forest.BR.x + Forest.BR_D.x * s + 1.2

func BRZ(s: float) -> float:
	return Forest.BR.y + Forest.BR_D.y * s

func _cave() -> void:
	main.set_process(false)
	main.world.remove_buddies()
	main._set_zone(true)
	var spots := [
		["c_in", Vector2(166.2, -46.5), Vector2(170.5, -32.0), 1.9, 1.4],
		["c_hall", Vector2(172.5, -26.0), Vector2(178.0, -14.0), 2.2, 1.0],
		["c_hall2", Vector2(182.0, -14.0), Vector2(171.0, -22.0), 2.4, 1.4],
		["c_chest", Vector2(167.0, -15.0), Vector2(161.0, -12.6), 1.8, 0.8],
		["c_crys", Vector2(205.0, -7.0), Vector2(219.0, -10.0), 2.4, 1.6],
		["c_pool", Vector2(214.5, -6.5), Vector2(226.0, -14.0), 2.0, 2.4],
		["c_wall", Vector2(212.5, -5.0), Vector2(213.5, 4.0), 2.0, 3.2],
		["c_ledge", Vector2(210.0, 10.5), Vector2(204.0, 17.0), 2.0, 1.4],
		["c_boss", Vector2(192.0, 27.5), Vector2(184.0, 38.0), 2.6, 1.6],
		["c_boss2", Vector2(177.0, 47.0), Vector2(188.0, 33.0), 2.6, 2.2],
		["c_short", Vector2(171.5, 4.5), Vector2(171.2, 12.0), 1.8, 1.4],
	]
	for s in spots:
		main.player.pos = s[1] * 0.45 + s[2] * 0.55
		main.player.warp()
		_run(4)
		var a := Vector3(s[1].x, Cave.height(s[1].x, s[1].y) + s[3], s[1].y)
		_look_from(a, Vector3(s[2].x, Cave.height(s[2].x, s[2].y) + s[4], s[2].y))
		await _save(s[0])

func _anim() -> void:
	main.set_process(false)
	main.world.remove_buddies()
	_solo()
	var only := arg.get_slice("=", 2) if arg.count("=") > 1 else ""
	var p: PlayerActor = main.player
	p.pos = Vector2(Forest.path_x(-14.0), -14.0)
	p.warp()
	var inp: PlayerInput = main.input
	inp.cam_yaw = 0.0
	var L := [
		["run", 12, 1, func(i): inp.move = Vector2(0, 1), 24],
		["l1", 12, 1, func(i): inp.attack = i == 0, 4],
		["l2", 12, 1, func(i): inp.attack = i == 0 or i == 6, 4],
		["l3", 18, 1, func(i): p.combo_i = 2 if i == 0 else p.combo_i; p.combo_t = 1.0; inp.attack = i == 0, 4],
		["sweep", 24, 2, func(i): inp.attack = i < 6, 4],
		["dash", 24, 2, func(i): inp.attack = i < 16, 4],
		["roll", 12, 2, func(i): inp.roll = 0.2 if i == 0 else 0.0, 4],
		["jump", 12, 2, func(i): inp.jump = 0.2 if i == 0 else 0.0; inp.move = Vector2(0, 1), 10],
		["plunge", 18, 1, func(i): inp.jump = 0.2 if i == 0 else 0.0; inp.attack = i == 9, 4],
		["block", 6, 3, func(i): inp.block = true, 4],
		["heal", 6, 5, func(i): p.hp = 40.0; inp.item = 0.2 if i == 0 else 0.0, 4],
		["down", 12, 3, func(i): if i == 0: p.take_hit({"dmg": 5, "dir": Vector2(0, -1), "down": true, "src": p}), 4],
	]
	for e in L:
		if only != "" and only != e[0]:
			continue
		inp.move = Vector2.ZERO
		inp.attack = false
		inp.block = false
		p.inv = 0.0
		p.set_state("idle")
		p.combo_i = 0
		p.st = 100.0
		p.pos = Vector2(Forest.path_x(-14.0), -14.0)
		p.dir = Vector2(0, 1)
		p.yaw = 0.0
		p.warp()
		p.arm(true, true) if e[0] != "run" else p.arm(false, true)
		if e[0] == "run":
			inp.move = Vector2(0, 1)
		_run(e[4])
		for i in e[1]:
			e[3].call(i)
			_run(e[2])
			var c := p.ground() + Vector3(0, 0.80, 0)
			var o := Vector3(3.1, 0.7, 1.5) if e[0] in ["run", "roll", "jump", "down"] else Vector3(1.9, 0.8, 2.8)
			_look_from(c + o * 1.05, c)
			await _cell()
		_sheet_done("a_" + e[0])

func _foes() -> void:
	main.set_process(false)
	main.world.remove_buddies()
	_solo()
	var only := arg.get_slice("=", 2) if arg.count("=") > 1 else ""
	var w: GameWorld = main.world
	var p: PlayerActor = main.player
	p.pos = Vector2(Forest.path_x(-12.0) + 5.0, -8.0)
	p.warp()
	p.body.root.visible = false
	var L := [["boar", "roam", 6, 3], ["boar", "tele", 6, 4], ["boar", "charge", 6, 2], ["boar", "gore", 12, 2], ["boar", "stun", 6, 5], ["boar", "dead", 6, 3],
		["wolf", "circle", 12, 1], ["wolf", "crouch", 6, 3], ["wolf", "leap", 12, 1], ["wolf", "bite", 6, 3], ["wolf", "howl", 6, 5],
		["bat", "stalk", 6, 1], ["bat", "screech", 6, 2], ["bat", "dive", 6, 3],
		["bear", "walk", 6, 5], ["bear", "swipe", 12, 2], ["bear", "slam", 12, 4], ["bear", "charge", 6, 2], ["bear", "roar", 6, 8], ["bear", "spikes", 6, 6], ["bear", "sleep", 6, 3], ["bear", "dead", 12, 4]]
	for q in L:
		if only != "" and only != q[0] and only != q[0] + "_" + q[1]:
			continue
		var e := w.make_enemy(q[0], p.pos + Vector2(-5.5, 0.5), 0)
		w.add_enemy(e)
		e.yaw = PI / 2
		e.target = p
		if e.boss:
			e.woke = true
			w.cave.set_seal(false)
		_run(6)
		e.pos = p.pos + Vector2(-5.5, 0.5)
		if q[1] == "charge" and e.kind == "boar":
			e.charge_dist = 20.0
		if q[1] == "leap":
			e.from = e.pos
			e.to = e.pos + e.facing() * 4.0
		if q[1] == "dive":
			e.from = e.pos
			e.to = e.pos + e.facing() * 5.0
		if q[1] == "dead":
			e.die({"dir": Vector2(-1, 0)})
		else:
			e.set_state(q[1])
			_run(4 if q[1] in ["circle", "stalk", "walk", "roam"] else 1)
		for i in q[2]:
			if e.state != q[1] and not q[1] in ["leap", "charge"]:
				e.set_state(q[1])
			p.inv = 1.0
			_run(q[3])
			var c: Vector3 = e.at() + Vector3(0, 0.55 if not e.boss else 1.3, 0)
			var k := 1.0 if not e.boss else 2.1
			_look_from(c + Vector3(1.3, 0.7, 3.0) * k, c)
			await _cell(Rect2(0.08, 0.05, 0.84, 0.9))
		_sheet_done("f_%s_%s" % [q[0], q[1]])
		_solo()

## 各地點的繪製量：物件數、三角形數、繪製呼叫
func _perf() -> void:
	main.set_process(false)
	main.world.remove_buddies()
	for s in [["起點", Vector2(Forest.path_x(-36.0), -36.0), 0.0], ["河邊", Vector2(0, -3), 0.4], ["林間", Vector2(5, 20), 2.6], ["崖下", Vector2(-1.2, 34), 0.0], ["高台", Vector2(-1.2, 46), PI], ["礦坑入口", Vector2(166, -44), 0.2], ["坑木場", Vector2(172, -26), 0.4], ["晶洞", Vector2(205, -7), 1.6], ["頭目", Vector2(192, 28), -0.8]]:
		var p: PlayerActor = main.player
		p.pos = s[1]
		p.warp()
		main._set_zone(s[1].x > Cave.X0)
		main.cam.yaw = s[2]
		main.cam.pitch = 0.2
		main.cam.step(0.0, p, main.view.cam, 0.0, true)
		_run(2)
		await _frame()
		var v: RID = main.view.world_vp.get_viewport_rid()
		var o := []
		for t in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
			for i in [RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME]:
				o.append(RenderingServer.viewport_get_render_info(v, t, i))
		if s[0] in ["起點", "坑木場"]:
			var h := {}
			var st: Array = [main.world]
			var fr: Array = main.view.cam.get_frustum()
			while not st.is_empty():
				var n: Node = st.pop_back()
				st.append_array(n.get_children())
				if not (n is GeometryInstance3D) or not n.is_visible_in_tree():
					continue
				var bb: AABB = n.global_transform * n.get_aabb()
				var ok := true
				for pl in fr:
					var inside := false
					for c in 8:
						if not pl.is_point_over(bb.get_endpoint(c)):
							inside = true
							break
					if not inside:
						ok = false
						break
				var far: float = n.visibility_range_end
				if not ok or (far > 0.0 and bb.get_center().distance_to(main.view.cam.position) > far):
					continue
				var mt = n.material_override
				var key := "?"
				if n is MultiMeshInstance3D:
					key = "mm:" + n.multimesh.mesh.resource_path.get_file()
				elif n is MeshInstance3D and n.mesh != null:
					key = ("%s %s" % [n.mesh.resource_path.get_file(), (mt.shader.resource_path.get_file() if mt is ShaderMaterial else "-")])
				h[key] = h.get(key, 0) + 1
			var l: Array = []
			for k in h:
				l.append([h[k], k])
			l.sort_custom(func(a, b): return a[0] > b[0])
			print("  ", l.slice(0, 34))
		var t0 := Time.get_ticks_usec()
		_run(60)
		var cv: RID = main.screen.get_viewport_rid()
		print("  介面繪製呼叫 %d、圖元 %d" % [RenderingServer.viewport_get_render_info(cv, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(cv, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
		print("PERF %s 可見：物件 %d 三角形 %d 呼叫 %d｜陰影：%d / %d / %d｜邏輯 %.2f ms" % [s[0], o[0], o[1], o[2], o[3], o[4], o[5], (Time.get_ticks_usec() - t0) / 60000.0])

func _hud() -> void:
	main.touch.visible = true
	await _wait(0.4)
	main.player.st = 40.0
	main.player.hp = 61.0
	main.player.mp = 55.0
	main.world.talk("麥琪", "味道不對。這裡的野豬，牙上都結了晶。")
	await _wait(0.4)
	await _save("hud_a")
	var w: GameWorld = main.world
	main.player.pos = Cave.ARENA + Vector2(1.0, -4.5)
	main.player.warp()
	main._set_zone(true)
	for b in w.buddies:
		b.follow_warp(main.player.pos, 0.0)
	await _wait(1.6)
	main.player.eye_on = true
	await _wait(1.2)
	await _save("hud_b")
	await _wait(1.0)
	await _save("hud_c")

func _save(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(n + ".png"))

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _shot_script() -> void:
	await _wait(0.5)
	await _save("start")

## 每種武器：待機、跑步、格擋或拉弓、輕擊、重擊、收在身上
func _poses() -> void:
	main.set_process(false)
	main.world.remove_buddies()
	_solo()
	cols = 7
	var p: PlayerActor = main.player
	var inp: PlayerInput = main.input
	inp.cam_yaw = 0.0
	for id in ["sword", "dao", "greatsword", "dagger", "bow", "crossbow", "musket"]:
		p.profile.slots = [id, "bow" if id != "bow" else "dao"]
		p.profile.active = 0
		p.profile.shield_on = id == "sword"
		p.profile.changed.emit()
		var melee := Weapons.is_melee(id)
		for k in 7:
			inp.move = Vector2.ZERO
			inp.attack = false
			inp.block = false
			p.loaded[id] = true
			p.st = 100.0
			p.pos = Vector2(Forest.path_x(-14.0), -14.0)
			p.dir = Vector2(0, 1)
			p.yaw = 0.0
			p.warp()
			p.arm(k != 6, true)
			_run(6)
			match k:
				1, 6:
					inp.move = Vector2(0, 1)
					p.arm(k != 6, true)
					_run(17)
				2:
					if melee:
						inp.block = true
					else:
						inp.attack = true
					_run(10 if melee else (26 if id == "bow" else 3))
				3:
					if melee:
						inp.attack = true
						_run(2)
						inp.attack = false
						_run(int(p.wdef().light[0].a1 * 30.0) - 2)
					else:
						p.loaded[id] = false
						inp.attack = true
						_run(14)
				4:
					if melee:
						inp.attack = true
						_run(38)
				5:
					if melee:
						inp.attack = true
						_run(38)
						inp.attack = false
						_run(5)
			var c := p.ground() + Vector3(0, 0.80, 0)
			_look_from(c + Vector3(1.9, 0.7, 2.7), c)
			await _cell(Rect2(0.18, 0.0, 0.64, 1.0))
	_sheet_done("poses")

func _menu() -> void:
	main.player.profile.gain_xp(200)
	main._open_menu()
	for t in ["bag", "attr", "skill", "set"]:
		main.menu.tab = t
		main.menu._refresh()
		await _wait(0.3)
		await _save("menu_" + t)

## 模擬在補給處整理行囊
func _kit(mode: String) -> void:
	var d := {"bandage": 4}
	d[{"bow": "arrow", "crossbow": "bolt", "musket": "bullet"}.get(mode, "arrow")] = 30 if mode == "bow" else (16 if mode in ["musket", "crossbow"] else 20)
	main.player.profile.set_supplies(d)
	main.world.quest.on_packed(main.player)

## 自動操作：有敵人就打，沒有就往 goal 走。回傳目前的對手
func _brain(mode: String, goal: Vector2) -> Variant:
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	var inp: PlayerInput = main.input
	inp.move = Vector2.ZERO
	inp.block = false
	main.cam.drag_t = 0.0
	if not p.alive():
		return null
	if p.state == "climb":
		inp.attack = false
		inp.move = Vector2(0, 1)
		return null
	var e = null
	var bd := 13.0
	for x in w.enemies:
		if x.alive() and absf(x.y - p.y) < 3.0 and (not x.state in ["roam", "sleep"] or goal == Vector2.INF):
			var dd: float = x.pos.distance_to(p.pos)
			if dd < bd or goal == Vector2.INF and dd < 200.0 and bd == 13.0:
				bd = dd
				e = x
	if e == null:
		inp.attack = false
		if goal == Vector2.INF:
			return null
		var v := goal - p.pos
		main.cam.yaw = atan2(v.x, v.y)
		inp.cam_yaw = main.cam.yaw
		if p.hp < p.profile.max_hp() * 0.6 and p.profile.count("bandage") > 0 and p.state in ["idle", "run"]:
			inp.item = 0.2
			return null
		if p.state != "heal":
			inp.move = Vector2(0, 1)
		return null
	var dv: Vector2 = e.pos - p.pos
	var d := dv.length()
	main.cam.yaw = atan2(dv.x, dv.y)
	inp.cam_yaw = main.cam.yaw
	var reach: float = e.radius + 1.25
	# 像一般玩家那樣看地面預警：震波用跳的，紅圈往外閃
	for h in w.hazards._l:
		var hv := p.pos - Vector2(h.c.x, h.c.z)
		var hd := hv.length()
		if h.k == "wave":
			var gap: float = hd - h.r * h.t / 0.85
			if gap > 0.0 and gap < 1.9 and p.on_ground and p.state in ["idle", "run", "atk", "block"]:
				inp.block = false
				inp.jump = 0.12
				inp.attack = false
				return e
		elif h.t < h.d and hd < h.r + 0.45 and p.state in ["idle", "run"]:
			var o := hv.normalized() if hd > 0.05 else Vector2(1, 0)
			main.cam.yaw = atan2(o.x, o.y)
			inp.cam_yaw = main.cam.yaw
			inp.move = Vector2(0, 1)
			inp.attack = false
			return e
	if Weapons.is_melee(mode):
		if e.warning() and d < 4.5 and not e.state in ["screech"]:
			if e.state in ["charge", "leap", "dive"] or (e.boss and e.state in ["slam", "tele"]):
				inp.attack = false
				if d < 3.6 and p.state in ["idle", "run", "block"]:
					inp.move = Vector2(1, 0.1)
					inp.roll = 0.15
			else:
				inp.block = true
				inp.attack = false
		elif d > reach:
			inp.move = Vector2(0, 1)
			inp.attack = false
		elif p.st > 28.0 and p.state in ["idle", "run", "atk"]:
			inp.attack = not inp.attack
		if p.hp < 45.0 and p.profile.count("bandage") > 0 and d > 6.0:
			inp.item = 0.2
	else:
		if e.warning() and d < 5.0:
			inp.move = Vector2(1, 0)
			inp.roll = 0.2
			inp.attack = false
		elif d > 20.0:
			inp.move = Vector2(0, 1)
			inp.attack = false
		elif mode == "bow":
			inp.attack = p.state != "draw" or p.draw_t < 0.95
		else:
			inp.attack = not inp.attack if p.state in ["idle", "run"] else false
	return e

func _listen() -> void:
	var w: GameWorld = main.world
	w.player_event.connect(func(p, what): var k: String = ("" if p == main.player else "bot:") + what; events[k] = events.get(k, 0) + 1)
	w.float_text.connect(func(_pos, text, _k): var key: String = text.rstrip("0123456789 +"); events[key] = events.get(key, 0) + 1)
	w.message.connect(func(text, _s): print("  [%.0f] %s" % [w.time, text]))

## 森林裡的自動對戰，用來驗證規則與平衡
func _fight() -> void:
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	_listen()
	var mode := arg.get_slice("=", 2) if arg.count("=") > 1 else "dao"
	p.profile.slots[0] = mode
	p.profile.shield_on = mode == "sword"
	p.profile.active = 0
	p.profile.changed.emit()
	_kit(mode)
	p.pos = Vector2(Forest.path_x(-15.0), -15.0)
	p.warp()
	var last := ""
	while w.time < 200.0 and p.alive() and w.kills < 7:
		await get_tree().process_frame
		var foe = _brain(mode, Vector2.INF)
		if arg.count("=") > 2 and foe != null:
			var s := "%s | %s %s hp%d d%.1f y%.1f" % [p.state, foe.kind, foe.state, foe.hp, foe.pos.distance_to(p.pos), foe.y - p.y]
			if s.left(24) != last:
				last = s.left(24)
				print("%.1f %s st%d hp%d arr%d" % [w.time, s, p.st, p.hp, p.ammo()])
	print("EVENTS ", events)
	print("RESULT mode=%s t=%.0f alive=%s hp=%d kills=%d level=%d" % [mode, w.time, p.alive(), p.hp, w.kills, p.profile.level])

## 從指定地點自動玩幾秒，配合 --write-movie 錄影。film=地點=秒數[=武器]
func _film() -> void:
	Sfx.trace = true
	var p: PlayerActor = main.player
	var spot := arg.get_slice("=", 2)
	var secs := float(arg.get_slice("=", 3))
	Game.settings.px = 444
	main.view.short_px = 444
	main.view._resize()
	var arms := arg.get_slice("=", 4) if arg.count("=") > 3 else "dao"
	var S := {"hunt": [Vector2(Forest.path_x(-9.0) + 3.0, -11.0), 0.0, [Vector2(Forest.path_x(16.0), 16.0)]], "heavy": [Vector2(Forest.path_x(-9.0) + 3.0, -11.0), 0.0, [Vector2(Forest.path_x(16.0), 16.0)]],
		"wolf": [Vector2(Forest.path_x(-9.0) + 3.0, -11.0), 0.0, [Vector2(Forest.path_x(16.0), 16.0)]],
		"cave": [Vector2(168.0, -36.0), 0.4, [Vector2(171.5, -27), Vector2(174.5, -19), Vector2(181, -15.8), Vector2(187, -14.4), Vector2(195, -9), Vector2(203, -7.4)]],
		"crystal": [Vector2(203.0, -7.4), 1.6, [Vector2(210.5, -4.0), Vector2(213.5, 2.2), Vector2(213.3, 7.0), Vector2(209, 13), Vector2(199, 22.5)]],
		"boss": [Vector2(192.0, 29.0), -0.8, [Vector2(184, 37)]],
		"climb": [Vector2(Forest.PX, 36.0), 0.0, [Vector2(Forest.PX, 39.8), Vector2(Forest.PX, 44.5), Forest.PORTAL]],
		"river": [Vector2(Forest.path_x(-6.0), -8.0), 0.3, [Forest.BR - Forest.BR_D * 5.6, Forest.BR + Forest.BR_D * 5.6, Vector2(Forest.path_x(16.0), 16.0)]]}
	var s: Array = S[spot]
	if spot in ["climb", "heavy"]:
		_solo()
	p.pos = s[0]
	p.yaw = s[1]
	p.warp()
	p.profile.gain_xp(500)
	if arms != "dao":
		p.profile.slots[0] = arms
		p.profile.active = 0
		p.profile.changed.emit()
		_kit(arms)
	if spot in ["hunt", "wolf"]:
		var n := 0
		for e in main.world.enemies:
			if e.pos.x < Cave.X0 and e.kind == {"hunt": "boar", "wolf": "wolf"}[spot]:
				e.pos = p.pos + ([Vector2(-1.5, 15.0), Vector2(2.0, 24.0), Vector2(-2.0, 36.0)][n] if n < 3 else Vector2(0, 90.0 + n * 4.0))
				e.home = e.pos
				n += 1
	main._set_zone(p.pos.x > Cave.X0)
	for b in main.world.buddies:
		b.follow_warp(p.pos, p.yaw)
	main.cam.yaw = s[1]
	main.cam.step(0.0, p, main.view.cam, 0.0, true)
	var i := 0
	var t := 0.0
	while t < secs and p.alive():
		await get_tree().process_frame
		t += 1.0 / 30.0
		var goal: Vector2 = s[2][i]
		if p.pos.distance_to(goal) < 1.5 and i < s[2].size() - 1:
			i += 1
		var y0: float = main.cam.yaw
		if spot == "heavy":      # 按住攻擊蓄到底再放開
			main.input.attack = t > 1.0 and t < 3.4
			main.cam.yaw = lerpf(0.9, 2.2, smoothstep(0.8, 3.2, t))
			main.cam.drag_t = 1.0
			continue
		_brain(arms, goal)
		main.cam.yaw = lerp_angle(y0, main.cam.yaw, 0.08)      # 鏡頭不要瞬間轉向
		p.input.cam_yaw = p.input.cam_yaw

## 自動跑完整個委託：打三頭野豬 → 過橋 → 爬牆 → 礦坑 → 晶洞 → 頭目 → 捷徑 → 回報
func _play() -> void:
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	_listen()
	var mode := arg.get_slice("=", 2) if arg.count("=") > 1 else "dao"
	p.profile.slots[0] = mode
	p.profile.active = 0
	p.profile.shield_on = false
	p.profile.changed.emit()
	_kit(mode)
	var win := [false]
	var deaths := [0]
	w.finished.connect(func(k): win[0] = k; deaths[0] += 0 if k else 1)
	var road: Array = []
	var B := Forest.BR
	for z in [-30.0, -22.0, -14.0, -6.0]:
		road.append(Vector2(Forest.path_x(z), z))
	road.append_array([B - Forest.BR_D * 5.6, B + Forest.BR_D * 5.6])
	for z in [16.0, 24.0, 31.0]:
		road.append(Vector2(Forest.path_x(z), z))
	road.append_array([Vector2(Forest.PX, 39.6), Vector2(Forest.PX, 44.5), Forest.PORTAL,
		Vector2(166.5, -40), Vector2(171.5, -27), Vector2(174.5, -19), Vector2(181, -15.8), Vector2(187, -14.4), Vector2(195, -9), Vector2(203, -7.4), Vector2(210.5, -4.0), Vector2(213.5, 2.2), Vector2(213.3, 7.0),
		Vector2(209, 13), Vector2(199, 22.5), Vector2(191.5, 29.5), Vector2(184, 37)])
	var back := [Vector2(177, 27), Vector2(174, 21.5), Vector2(171.2, 10), Vector2(173.6, -6.5), Vector2(174.5, -19), Vector2(171.5, -27), Vector2(166.5, -40), Cave.EXIT, Vector2(Forest.PX, 46), Vector2(Forest.PX, 40.2), Vector2(Forest.PX, 38.0)]
	for z in [31.0, 24.0, 16.0]:
		back.append(Vector2(Forest.path_x(z), z))
	back.append_array([B + Forest.BR_D * 5.6, B - Forest.BR_D * 5.6, Vector2(Forest.path_x(-14.0), -14.0), Vector2(Forest.path_x(-22.0), -22.0), Vector2(Forest.HOUSE.x - 3.4, Forest.HOUSE.y - 0.7)])
	var i := 0
	var stuck := 0.0
	var last := p.pos
	var best := 1e9          # 離目前路點最近曾經多近；太久沒有更近就退回前一個路點
	var idle := 0.0
	var was := -1
	var limit := 900.0
	var tele := 0
	var t := 0.0
	while t < limit and not win[0]:
		await get_tree().process_frame
		var dt: float = 1.0 / 30.0
		t += dt
		if not p.alive():
			if main.page_kind == "over":
				print("  -- 倒下 t=%.0f 位置 %s 階段 %d" % [t, p.pos, w.quest.stage])
				main._retry()
				await _wait(1.0)
				i = 0
				if p.pos.x > Cave.X0:
					i = 12
				if p.pos.x > 190.0:
					i = road.size() - 2
			continue
		var goal := Vector2.INF
		if w.quest.stage == 0:
			var bb = null
			for e in w.enemies:
				if e.alive() and e.kind == "boar" and e.pos.x < Cave.X0 and (bb == null or e.pos.distance_to(p.pos) < bb.pos.distance_to(p.pos)):
					bb = e
			goal = bb.pos if bb != null else p.pos
			if bb != null and p.pos.y < 0.0 and bb.pos.y > 4.0:
				goal = B - Forest.BR_D * 5.6 if p.pos.distance_to(B) > 6.5 else B + Forest.BR_D * 5.6
		elif w.quest.stage < 4:
			if i == 0:      # 從最近的路點開始
				var bd := 1e9
				for k in road.size():
					if (road[k].x > Cave.X0) == (p.pos.x > Cave.X0) and road[k].distance_to(p.pos) < bd:
						bd = road[k].distance_to(p.pos)
						i = k
			goal = road[mini(i, road.size() - 1)]
			if p.pos.distance_to(goal) < 1.5 and i < road.size() - 1:
				i += 1
			if (road[i].x > Cave.X0) != (p.pos.x > Cave.X0) and p.pos.x > Cave.X0:
				i += 1
		else:
			if i < 1000:
				i = 1000
			goal = back[mini(i - 1000, back.size() - 1)]
			if p.pos.distance_to(goal) < 1.5 and i - 1000 < back.size() - 1:
				i += 1
			if i - 1000 == 8 and p.pos.x > Cave.X0:
				i -= 1
			elif i - 1000 == 7 and p.pos.x < Cave.X0:
				i += 1
		var gate := Vector2(Village.gate_x(), Village.GATE_Z)
		if Village.inside(p.pos, 1.5) and not Village.inside(goal):      # 出村先對準大門再直走
			goal = gate + Vector2(0, 4.0 if absf(p.pos.x - gate.x) < 1.2 and p.pos.y > gate.y - 7.0 else -4.5)
		elif not Village.inside(p.pos, 0.5) and Village.inside(goal) and absf(p.pos.x - gate.x) > 1.2:
			goal = gate + Vector2(0, 4.0)
		var foe = _brain(mode, goal)
		if arg.count("=") > 2 and fmod(t, 15.0) < dt:      # play=dao=log：每 15 秒報告一次
			print("  %.0f 位置 %s y%.1f %s hp%d st%d 路點 %d %s 對手 %s" % [t, p.pos, p.y, p.state, p.hp, p.st, i, goal, "%s %s %s y%.1f hp%d" % [foe.kind, foe.state, foe.pos, foe.y, foe.hp] if foe != null else "無"])
		if i != was or foe != null:
			was = i
			best = 1e9
			idle = 0.0
		elif p.pos.distance_to(goal) < best - 0.3:
			best = p.pos.distance_to(goal)
			idle = 0.0
		else:
			idle += dt
			if idle > 6.0 and (i > 0 and i < 1000 or i > 1000):
				print("  .. 沒有進展，退回前一個路點 %s i=%d" % [p.pos, i])
				i -= 1
		if foe == null and p.state in ["idle", "run"]:
			stuck = stuck + dt if p.pos.distance_to(last) < 0.05 else maxf(0.0, stuck - dt)
			if stuck > 0.6 and fmod(stuck, 0.8) < dt:
				main.input.jump = 0.15
			if stuck > 5.0:
				tele += 1
				print("  !! 卡住 %s → %s (i=%d)" % [p.pos, goal, i])
				p.pos = goal
				p.warp()
				stuck = 0.0
		last = p.pos
	print("EVENTS ", events)
	print("RESULT mode=%s win=%s t=%.0f deaths=%d kills=%d level=%d stage=%d teleports=%d chest=%s" % [mode, win[0], w.time, deaths[0], w.kills, p.profile.level, w.quest.stage, tele, w.quest.chest_open])

## 長按放開才出重擊：檢查蓄力中與放開後的狀態
func _heavy() -> void:
	var p: PlayerActor = main.player
	for e in main.world.enemies:
		e.pos = Vector2(60, 60)
	side = true
	main.input.attack = true
	await _wait(0.2)
	var s1 := p.state
	await _wait(0.8)
	var s2 := p.state
	await _save("heavy_ready")
	main.input.attack = false
	await _wait(0.12)
	var s3 := p.state
	var a3: String = p.atk.get("anim", "")
	await _save("heavy_strike")
	await _wait(1.0)
	main.input.attack = true
	await _wait(0.1)
	main.input.attack = false
	await _wait(0.1)
	print("HEAVY 0.2s=%s 1.0s=%s released=%s/%s tap=%s/%s" % [s1, s2, s3, a3, p.state, p.atk.get("anim", "")])

func _layout_edit() -> void:
	main._open_menu()
	main.menu.request_layout_edit.emit()
	await _wait(0.3)
	var t: TouchControls = main.touch
	t._sel = "block"
	t._store("block", Vector2(t._area.x * 0.6, t._area.y * 0.7), 1.3)
	await _wait(0.3)
	await _save("layout_edit")
	t._finish_edit()
	await _wait(0.3)
	print("LAYOUT ", Game.settings.layout, " editing=", t.editing)
	await _save("layout_done")
	Game.set_setting("layout", {})

## 各武器的蓄力段數：按住不同秒數後放開，回報出了哪一招
func _charge() -> void:
	var p: PlayerActor = main.player
	for e in main.world.enemies:
		e.pos = Vector2(60, 60)
	side = true
	for id in ["sword", "dagger", "dao", "greatsword"]:
		p.profile.slots[0] = id
		p.profile.active = 0
		p.profile.changed.emit()
		var out_s := []
		for hold in [0.1, 0.5, 1.3, 2.2]:
			p.st = p.profile.max_st()
			await _wait(1.4)
			main.input.attack = true
			await _wait(hold)
			var st: int = p.charge_stage
			if id == "greatsword" and hold > 2.0:
				await _save("charge_greatsword_ready")
			main.input.attack = false
			await _wait(0.1)
			out_s.append("%.1fs:段%d→%s(%d)" % [hold, st, p.atk.get("name", "輕擊"), p.atk.get("dmg", 0)])
			if id == "greatsword" and hold > 2.0:
				await _wait(0.12)
				await _save("charge_greatsword_hit")
		print("CHARGE %s max=%d  %s" % [id, p.charge_max, "  ".join(out_s)])



## 檢查會不會被困住：trap=x=z=y，從那一點往八個方向各走兩秒，看走得了多遠
func _trap() -> void:
	main.set_process(false)
	main.world.remove_buddies()
	_solo()
	var p: PlayerActor = main.player
	for k in 8:
		p.pos = Vector2(float(arg.get_slice("=", 2)), float(arg.get_slice("=", 3)))
		p.warp()
		p.y = float(arg.get_slice("=", 4))
		var a := k * TAU / 8.0
		main.input.cam_yaw = a
		main.input.move = Vector2(0, 1)
		var from := p.pos
		var far := 0.0
		for i in 60:
			main.world.step(1.0 / 30.0)
			main.input.cam_yaw = a
			main.input.move = Vector2(0, 1)
			far = maxf(far, p.pos.distance_to(from))
		print("  方向 %3d°：最遠 %.1f 公尺，停在 %s y%.1f %s" % [k * 45, far, p.pos, p.y, p.state])


## 存檔接續：在幾個階段存檔、重新讀檔、接續，確認位置、頭目、閘門都對
func _resume() -> void:
	var w: GameWorld = main.world
	var bad := 0
	for c in [["打完一頭豬", 0, 1, w.forest.start], ["準備爬牆", 1, 3, Forest.CAMP2], ["礦坑入口", 2, 3, Vector2(174.0, -19.0)], ["頭目戰前", 3, 3, Vector2(199.0, 23.0)], ["頭目已倒", 4, 3, Vector2(199.0, 23.0)]]:
		w.quest.stage = c[1]
		w.quest.count = c[2]
		w.quest.checkpoint = c[3]
		w.quest.chest_open = c[1] == 4
		w.quest.done = false
		w.kills = 5
		w.quest.save()
		Game.quest_save = {}
		Game.load_all()
		main._start(false, Game.quest_save)
		for i in 60:
			await get_tree().process_frame
		var q: Quest = w.quest
		var p: PlayerActor = main.player
		var has_boss := w.enemies.any(func(e): return e.boss)
		var ok: bool = q.stage == mini(c[1], 2) if c[1] < 4 else q.stage == 4
		ok = ok and q.count == c[2] and p.pos.distance_to(c[3]) < 1.5 and has_boss == (c[1] < 4) and w.kills >= 5 and main.world.cave.visible == (c[3].x > Cave.X0) and w.cave._gate.visible == (c[1] < 4) and w.buddies[0].me.pos.distance_to(p.pos) < 14.0
		bad += 0 if ok else 1
		print("  %s %s：階段 %d 位置 %s 頭目 %s 閘門 %s 目標 %s 計數 %d 討伐 %d 礦坑 %s 麥琪距離 %.1f" % ["通過" if ok else "失敗", c[0], q.stage, p.pos, has_boss, w.cave._gate.visible, q.marker(), q.count, w.kills, w.cave.visible, w.buddies[0].me.pos.distance_to(p.pos)])
	main._start(false)
	print("RESULT 失敗 %d，重新開始後存檔 %s" % [bad, Game.quest_save])


## 補給處：走到櫃台前、打開介面、調整、確認
func _pack() -> void:
	var p: PlayerActor = main.player
	p.pos = Village.COUNTER
	p.yaw = -PI / 2.0
	p.dir = p.facing()
	p.warp()
	main.cam.yaw = p.yaw
	main.cam.step(0.0, p, main.view.cam, 0.0, true)
	for b in main.world.buddies:
		b.follow_warp(p.pos, p.yaw)
	await _wait(2.5)
	await _save("pack_a")
	print("  按鈕出現：", main.act_btn.visible, "　標題：", main.world.quest.title())
	main._open_pack()
	var g: PackPage = main.pack_page
	for i in 5:
		g._step("bandage", 1)
	for i in 9:
		g._step("arrow", 1)
	await _wait(0.5)
	await _save("pack_b")
	var over := Items.weight(g._d)
	g._close(true)
	print("  負重 %d 帶著 %s　標題：%s" % [over, p.profile.supplies(), main.world.quest.title()])
	p.profile.add("bandage", -3)
	main.world.quest.checkpoint = Vector2(0, -34)
	main.world.retry()
	print("  用掉三個再倒下重來：繃帶 ", p.profile.count("bandage"))


## 次元斬演出：rift=forest 或 rift=boss，配合 --write-movie 錄影
func _rift() -> void:
	Sfx.trace = true
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	var boss: bool = arg.ends_with("boss")
	_listen()
	Game.settings.px = 444
	main.view.short_px = 444
	main.view._resize()
	w.quest.ready = true
	p.pos = Cave.ARENA + Vector2(0.5, -5.0) if boss else Vector2(Forest.path_x(-9.0) + 3.0, -9.5)
	p.yaw = 0.0
	p.dir = Vector2(0, 1)
	p.warp()
	main._home = false
	main._set_zone(boss)
	for b in w.buddies:
		b.follow_warp(p.pos, p.yaw)
	main.cam.yaw = 0.35
	main.cam.step(0.0, p, main.view.cam, 0.0, true)
	main.coach.reset()
	Game.settings.hints = ["move", "attack", "guard", "ult", "eye", "jump"]
	if not boss:
		var i := 0
		for e in w.enemies:
			if e.pos.x < Cave.X0 and e.kind in ["boar", "wolf"]:
				e.pos = p.pos + Vector2([-3.0, 2.5, 0.0, 5.0, -5.5, 1.0, -1.5][i % 7], [5.0, 6.5, 8.0, 4.0, 7.0, 10.0, 3.5][i % 7])
				e.home = e.pos
				i += 1
	var heard: Dictionary = Sfx.log.duplicate()
	for i in 235:
		if i == 40:
			main.input.ult = true
		elif i == 85:
			main.input.ult = false
		await get_tree().process_frame
		for k in Sfx.log:
			if Sfx.log[k] != heard.get(k, 0) and not k.begins_with("mood"):
				print("音效 %d %s" % [Engine.get_frames_drawn(), k])
		heard = Sfx.log.duplicate()
	print("EVENTS ", events, "  劍勢 %d　階段 %s　討伐 %d　頭目血 %s" % [p.ult, p.state, w.kills, w.boss.hp if w.boss != null else -1])


## 次元斬規則：取消、中斷、劍勢不足、換刀、累積、頭目傷害
func _iai_rules() -> void:
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	w.remove_buddies()
	var ok := func(name: String, v: bool) -> void: print("  %s %s" % ["通過" if v else "失敗", name])
	var go := func(n: int) -> void:
		for i in n:
			w.step(1.0 / 30.0)
	main.set_process(false)
	p.pos = Vector2(Forest.path_x(-9.0), -9.0)
	p.warp()
	var boar = null
	for e in w.enemies:
		if e.kind == "boar" and boar == null and e.pos.x < Cave.X0:
			boar = e
	boar.pos = p.pos + Vector2(0, 6)
	p.profile.slots = ["bow", "dao"]
	p.profile.active = 0
	p.profile.changed.emit()
	main.input.ult = true
	go.call(12)
	ok.call("拿弓時自動換成打刀並進入蓄力", p.state == "iai" and p.weapon_id() == "dao")
	main.input.roll = 0.2
	go.call(2)
	ok.call("翻滾取消，劍勢不扣", p.state != "iai" and p.ult >= 100.0)
	main.input.ult = false
	go.call(40)
	main.input.ult = true
	go.call(10)
	p.take_hit({"dmg": 10.0, "dir": Vector2(0, -1), "src": boar})
	go.call(1)
	ok.call("蓄力中被打會中斷，劍勢不扣（%s %.0f）" % [p.state, p.ult], p.state == "hurt" and p.ult >= 100.0 and p.body.root.visible)
	boar.pos = p.pos + Vector2(0, 60)
	go.call(20)
	ok.call("被打斷後一直按著不會自己重來", p.state != "iai")
	main.input.ult = false
	go.call(30)
	p.take_hit({"dmg": 10.0, "dir": Vector2(0, -1), "src": boar})
	go.call(1)
	var st0: String = p.state
	main.input.ult = true
	go.call(20)
	ok.call("受擊硬直中按住大招，恢復後就會蓄力（%s → %s）" % [st0, p.state], st0 == "hurt" and p.state == "iai")
	main.input.roll = 0.2
	go.call(2)
	main.input.ult = false
	go.call(40)
	p.profile.slots = ["musket", "dao"]
	p.profile.active = 0
	p.profile.changed.emit()
	p.set_state("reload")
	p.reload_t = 0.0
	go.call(3)
	st0 = p.state
	main.input.ult = true
	go.call(3)
	ok.call("裝填中按大招會立刻放下裝填開始蓄力（%s → %s）" % [st0, p.state], st0 == "reload" and p.state == "iai")
	main.input.roll = 0.2
	go.call(2)
	main.input.ult = false
	go.call(50)
	p.inv = 0.0
	boar.hp = boar.max_hp
	boar.pos = p.pos + Vector2(0, 8)
	boar.set_state("stun")
	for e in w.enemies:      # 其他敵人先支開，免得干擾
		if e != boar and e.pos.x < Cave.X0:
			e.pos = Vector2(-30, 10)
			e.home = e.pos
			e.set_state("roam")
	p.hp = 100.0
	p.set_state("idle")
	main.input.ult = true
	go.call(3)
	main.input.ult = false
	var hp0: float = p.hp
	go.call(20)
	ok.call("只點一下也會蓄到最短時間再出手", p.iai_p >= 1 or p.state == "iai")
	var bp: Vector2 = boar.pos
	go.call(20)
	var res: String = p.take_hit({"dmg": 50.0, "dir": Vector2(0, -1), "src": boar})
	ok.call("斬擊時敵人完全停住、主角無敵（位移 %.3f、%s、%.0f → %.0f）" % [boar.pos.distance_to(bp), res, hp0, p.hp], boar.pos.distance_to(bp) < 0.001 and res == "miss" and p.hp == hp0)
	go.call(150)
	ok.call("收刀後結算，野豬倒下，主角恢復控制", not boar.alive() and p.state in ["idle", "run"] and p.ult < 20.0 and p._wn["dao"].position == Vector3.ZERO)
	main.input.ult = true
	go.call(3)
	ok.call("劍勢不足不能用", p.state != "iai")
	main.input.ult = false
	var bear = null
	for e in w.enemies:
		if e.boss:
			bear = e
	p.pos = bear.pos + Vector2(0, -6)
	p.warp()
	main._set_zone(true)
	p.ult = 100.0
	go.call(60)
	main.input.ult = true
	go.call(40)
	main.input.ult = false
	var b0: float = bear.hp
	var was := b0
	var hits := 0
	for i in 130:      # 數頭目被扣了幾次血
		go.call(1)
		if bear.hp < was:
			hits += 1
			was = bear.hp
	go.call(20)
	ok.call("一次次元斬砍 12 下（扣血 %d 次、連斬數 %d），特效收乾淨" % [hits, w.combo.count], hits >= 11 and w.combo.count == IaiCombo.HITS and bear.rig_mesh().position == Vector3.ZERO)
	ok.call("對頭目有效但不會秒殺（%d → %d）" % [b0, bear.hp], bear.hp < b0 - 80.0 and bear.hp > bear.max_hp * 0.6)
	print("RESULT 劍勢 %.0f 生命 %.0f" % [p.ult, p.hp])

## 弓弩命中率：野豬站在森林各處不動，主角從不同方向與距離瞄準射擊，數射中幾發、幾發被地面擋下
func _shots() -> void:
	var p: PlayerActor = main.player
	var w: GameWorld = main.world
	main.set_process(false)
	w.remove_buddies()
	var boar = null
	for e in w.enemies:
		if e.kind == "boar" and boar == null and e.pos.x < Cave.X0:
			boar = e
	for e in w.enemies.duplicate():
		if e != boar:
			e.pos += Vector2(0, 400)
	seed(7)
	for id in ["bow", "crossbow"]:
		p.profile.slots = [id, "dao"]
		p.profile.active = 0
		p.profile.changed.emit()
		var n := 0
		var hit := 0
		var ground := 0
		var other := 0
		while n < 300:
			var z := randf_range(-10.0, 36.0)
			var a := Vector2(Forest.path_x(z) + randf_range(-6, 6), z)
			var b := a + Vector2.from_angle(randf() * TAU) * randf_range(6.0, 24.0)
			if b.y < -12.0 or b.y > 38.0 or absf(b.x - Forest.path_x(b.y)) > 12.0 or w.forest.blocked(a, Forest.height(a.x, a.y) + 1.0) or w.forest.blocked(b, Forest.height(b.x, b.y) + 0.5):
				continue
			n += 1
			p.pos = a
			p.warp()
			p.set_state("idle")
			boar.pos = b
			boar.y = Forest.height(b.x, b.y)
			boar.hp = 1e6
			main.input.cam_yaw = atan2(b.x - a.x, b.y - a.y)
			p.profile.set_supplies({"arrow": 30, "bolt": 30})
			w.projectiles.clear()
			p._fire(p.wdef(), 1.0)
			for i in 60:
				w.projectiles.step(1.0 / 60.0)
				if boar.hp < 1e6 or w.projectiles._l.is_empty() or w.projectiles._l[0].stuck > 0.0:
					break
			if boar.hp < 1e6:
				hit += 1
			elif not w.projectiles._l.is_empty() and w.projectiles._l[0].p.y < Forest.height(w.projectiles._l[0].p.x, w.projectiles._l[0].p.z) + 0.2:
				ground += 1
			else:
				other += 1
		print("RESULT %s 射中 %d／%d　射進地面 %d　被樹或岩石擋住 %d" % [id, hit, n, ground, other])

## 掉幀測試：狂按換武器、狂按裝填、放次元斬。每段開始時印 MARK，外部量每格時間
func _spam() -> void:
	var p: PlayerActor = main.player
	main._home = false
	p.pos = Vector2(Forest.path_x(-9.0) + 3.0, -9.5)
	p.warp()
	main.world.quest.ready = true
	for e in main.world.enemies:      # 先請敵人走遠，最後放大招時再叫回來
		if e.pos.x < Cave.X0:
			e.pos += Vector2(0, 120)
			e.home = e.pos
	p.profile.slots[1] = "musket"
	p.profile.changed.emit()
	await _wait(1.5)
	print("MARK 站著不動")
	await _wait(3.0)
	print("MARK 狂按換武器")
	for i in 24:
		main.input.swap = 0.2
		await _wait(0.12)
	print("MARK 沒子彈狂按開槍")
	while p.weapon_id() != "musket":
		main.input.swap = 0.2
		await _wait(0.2)
	p.profile.set_supplies({"bullet": 0})
	for i in 24:
		main.input.attack = i % 2 == 0
		await _wait(0.1)
	print("MARK 狂按裝填")
	p.profile.set_supplies({"bullet": 12})
	for i in 24:
		main.input.attack = i % 2 == 0
		main.input.swap = 0.2 if i % 4 == 3 else 0.0
		await _wait(0.1)
	main.input.attack = false
	while p.weapon_id() != "dao":
		main.input.swap = 0.2
		await _wait(0.3)
	var i := 0
	for e in main.world.enemies:
		if e.pos.x < Cave.X0 and e.kind in ["boar", "wolf"]:
			e.pos = p.pos + Vector2([-3.0, 2.5, 0.0, 5.0, -5.5, 1.0, -1.5][i % 7], [5.0, 6.5, 8.0, 4.0, 7.0, 10.0, 3.5][i % 7])
			e.home = e.pos
			i += 1
	p.ult = 100.0
	await _wait(0.3)
	print("MARK 蓄力")
	main.input.ult = true
	for j in 14:      # 測試時不讓敵人打斷
		p.inv = 1.0
		await _wait(0.1)
	main.input.ult = false
	while p.iai_p == 0:
		await get_tree().process_frame
	print("MARK 斬擊與靜止")
	while not p._clicked:
		await get_tree().process_frame
	print("MARK 收刀爆開後一秒")
	await _wait(1.0)
	print("MARK 結束")
	await _wait(0.5)
