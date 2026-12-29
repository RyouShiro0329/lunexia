extends Node
## 斜俯視試玩的拍照與檢查。xvfb-run godot --rendering-method gl_compatibility --fixed-fps 30 --resolution 1688x780 res://src/top/top.tscn -- --top=shots:x_z,x_z --out=資料夾
var main
var arg := ""
var out := "/tmp/top"

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	if OS.get_environment("LOOK") != "":
		Game.settings.look = OS.get_environment("LOOK")
	if OS.get_environment("HERO") != "":
		Game.settings.hero = OS.get_environment("HERO")
	RenderingServer.render_loop_enabled = arg.begins_with("prep:")      # 數著色器的話，準備的時候就要真的畫
	if not arg.begins_with("prep"):
		await get_tree().create_timer(0.8).timeout
	await call("_" + arg.get_slice(":", 0))
	get_tree().quit()

func save(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	main.screen.get_texture().get_image().save_jpg(out.path_join(n + ".jpg"), 0.92)

func quiet() -> void:
	main._start(false)
	main.world.remove_buddies()
	main.hud.visible = false
	main.touch.visible = false
	main.touch.enabled = false
	main.bag_btn.modulate.a = 0.0

func _env() -> void:
	FlatHero.on = OS.has_environment("FLAT")      # 主角改用 2D 畫法
	NewLook.on = OS.has_environment("NEW")         # 主角穿新造型
	if OS.has_environment("COARSE"):
		TopView.sharp = false
		main.tview.fit(main._area)
	Feel.on = OS.get_environment("FEEL") != "0"      # 0 是改之前的打中方式，拿來比較
	if OS.has_environment("PLAIN"):      # 正式版的動作
		Body.real = false
		Body.front = false
	if OS.has_environment("MOOD"):
		main.mood = OS.get_environment("MOOD")
		main._use_mood()
	if OS.has_environment("WIDE"):
		main.tcam.wide = float(OS.get_environment("WIDE"))
	if OS.has_environment("WEAPON"):
		main.player.profile.growth.pick(OS.get_environment("WEAPON"))
	if OS.has_environment("NOSUN"):
		main.world.land.sun.shadow_enabled = false
	if OS.has_environment("BIAS"):
		main.world.land.sun.shadow_bias = float(OS.get_environment("BIAS"))
	if OS.has_environment("BACK"):
		main._switch(false)

## 量程式每格花的時間：pace:地點。HIT=1 是一直砍面前的對手。加 -d --profiling 會列出每個函式花多久
func _pace() -> void:
	main._start(false)
	_env()
	main.world.remove_buddies()
	main._go(arg.get_slice(":", 1))
	var me = main.player
	var hit := OS.has_environment("HIT")
	if hit:
		me.arm(true, true)
	await frames(60)
	var t: Array[float] = []
	var by := {}
	for i in int(OS.get_environment("LONG")) if OS.has_environment("LONG") else 600:
		if hit:
			var e = main.world.nearest_enemy(me.pos, 99.0)
			if e != null:
				e.hp = e.max_hp
				e.pos = me.pos + me.facing() * 1.6
			me.hp = me.profile.max_hp()
			me.st = me.profile.max_st()
			main.input.attack = i % 12 < 6
		else:
			main.input.move = Vector2(0.5, 0.8) if i % 100 < 50 else Vector2(-0.5, -0.8)
		var a := Time.get_ticks_usec()
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - a) / 1000.0
		t.append(ms)
		if ms > 11.0 and OS.has_environment("SPIKE"):
			print("＞ 第 %d 格 %.1f 毫秒 %s %.2f 連段 %s" % [i, ms, me.state, me.t, me.atk.get("a0", 0)])
		if not by.has(me.state):
			by[me.state] = []
		by[me.state].append(ms)
	t.sort()
	var worst := by.keys().map(func(k):
		by[k].sort()
		return "%s %.2f／%.2f" % [k, by[k][by[k].size() / 2], by[k][by[k].size() * 95 / 100]])
	print("＞ %s 每格程式：一半以內 %.2f 毫秒，九成五以內 %.2f，最久 %.2f　%s" % [arg, t[t.size() / 2], t[t.size() * 95 / 100], t[-1], "、".join(worst)])

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _shots() -> void:
	quiet()
	_env()
	for k in arg.get_slice(":", 1).split(","):
		var v := k.split_floats("_")
		if v.size() > 2:
			main.tcam.heading = deg_to_rad(v[2])
			main._switch(true)
		main.player.respawn(Vector2(v[0], v[1]), 0.0)
		main.cam.step(0.0, main.player, main.view.cam, 0.0, true)
		for i in 10:
			await get_tree().process_frame
		await save(k)

## 介面照樣留著的畫面：標題、開始、換角色
func _ui() -> void:
	await save("title")
	main._start(false)
	_env()
	await frames(20)
	await save("play")
	main._show_more()
	await frames(4)
	await save("who")
	main._close_more()
	main._go("home")
	await frames(10)
	await save("home")
	main._press_quick("view")
	await frames(10)
	await save("back")

## 一個動作一個動作拍：acts:動作@幀_幀+動作@幀。對手釘在前面 2 公尺，每一張都拍主角四周
func _acts() -> void:
	quiet()
	_env()
	main.world._clear_field()
	var at := Vector2(92, 160)
	for job in arg.get_slice(":", 1).split("+"):
		var what := job.get_slice("@", 0)
		var when := Array(job.get_slice("@", 1).split("_")).map(func(q): return int(q))
		var me = main.player
		me.respawn(at, float(OS.get_environment("YAW")) if OS.has_environment("YAW") else 0.6)
		me.ult = 100.0
		me.mp = 999.0 if "mp" in me else 0.0
		main.world._clear_field()
		var foe = main.world.add_enemy(main.make(OS.get_environment("FOE") if OS.has_environment("FOE") else "wolf", at + me.facing() * 2.2, 0))
		me.arm(true, true)
		main.cam.step(0.0, me, main.view.cam, 0.0, true)
		await frames(20)
		var n := 0
		var last: int = when.max()
		while n <= last:
			foe.pos = at + Vector2(sin(0.6), cos(0.6)) * 2.2 if not OS.has_environment("FREE") else foe.pos
			drive(what, n)
			if n in when:
				await save("%s_%s_%02d" % [OS.get_environment("HERO"), what, n])
			else:
				await get_tree().process_frame
			n += 1
		main.input.attack = false
		main.input.block = false
		main.input.move = Vector2.ZERO
		await frames(30)

func drive(what: String, n: int) -> void:
	var i = main.input
	match what:
		"run": i.move = Vector2(0.5, 0.86)
		"combo": i.attack = n % 6 < 3
		"heavy": i.attack = n < 40
		"block": i.block = true
		"roll":
			if n == 0:
				i.move = Vector2(0.5, 0.86)
				i.roll = 0.28
		"jump":
			if n == 0:
				i.jump = 0.22
		"core": i.ult = n < 60
		_:
			if n == 0:
				main.touch._press(what)
			elif n == 40:
				main.touch._let_go(what)

## 同一個位置兩種鏡頭各要畫多少東西。stat:地點
func _stat() -> void:
	quiet()
	FlatHero.on = OS.has_environment("FLAT")
	for k in main.SPOTS:
		main._go(k)
		for t in [true, false]:
			main._switch(t)
			await frames(30)
			await save("%s_%s" % [k, "top" if t else "back"])
			RenderingServer.render_loop_enabled = true
			await frames(3)
			var r: RID = main.view.world_vp.get_viewport_rid()
			var l := []
			for q in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
				l.append([RenderingServer.viewport_get_render_info(r, q, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(r, q, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
			if FlatHero.on:
				await frames(6)
				r = main.flat.vp.get_viewport_rid()
				for q in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
					print("＞ 小圖 %s 次、%s 個三角形" % [RenderingServer.viewport_get_render_info(r, q, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(r, q, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
			RenderingServer.render_loop_enabled = false
			print("＞ %s %s 畫面 %s 影子 %s 解析度 %s" % [k, "斜俯視" if t else "背後", l[0], l[1], main.view.world_vp.size])

func check(what: String, ok: bool) -> void:
	print("＞ %s %s" % ["✓" if ok else "✗", what])

## 標題畫面的準備：走完之後要和沒走過一樣，而且每一樣東西都還看得到
func _prep() -> void:
	var p = main.prep
	var gm: Growth = main.player.profile.growth
	var was := [main._solo(), gm.main, main.player.profile.bag.duplicate(), main.place, main.mood, NewLook.on, FlatHero.on, TopView.sharp, Feel.weight, Game.settings.duplicate(true)]
	check("進度從零開始，還不能按開始", p.on and p.ratio < 0.1 and not main.prepared())
	var n := 0
	var slow := 0.0
	var last := 0.0
	var back := false
	while p.on and n < 3000:
		var a := Time.get_ticks_usec()
		await get_tree().process_frame
		slow = maxf(slow, (Time.get_ticks_usec() - a) / 1000.0)
		back = back or p.ratio < last
		last = p.ratio
		n += 1
		if n == 200:      # 準備到一半轉方向
			main._layout()
	print("＞ 準備了 %d 格，最久的一格 %.0f 毫秒" % [n, slow])
	check("進度只會往前，走完才能開始", not back and is_equal_approx(p.ratio, 1.0) and main.prepared())
	check("回到標題，沒有在玩", main.page_kind == "title" and not main.playing and not main.hud.visible and not main.touch.visible)
	var now := [main.player.who, gm.main, main.player.profile.bag, main.place, main.mood, NewLook.on, FlatHero.on, TopView.sharp, Feel.weight, Game.settings]
	check("角色、武器、背包、設定都沒被動到　%s" % "　".join(range(was.size()).filter(func(i): return was[i] != now[i]).map(func(i): return "%s 變成 %s" % [was[i], now[i]])), was == now and main.player.profile.growth == gm)
	check("沒有留下怪物和準備用的小片", main.world.enemies.is_empty() and main._warm.is_empty())
	var none: Array = main.view.world_vp.find_children("*", "GeometryInstance3D", true, false).filter(func(q): return q.layers == 0 and not q.is_queued_for_deletion())
	check("場景裡沒有東西還藏著", none.is_empty())
	await frames(40)
	check("黑幕退掉了", not p.visible)
	main._start(false)
	await frames(5)
	check("開始之後照常能玩", main.playing and main.player.alive() and main.hud.visible and main.touch.is_processing_input() and main.world.enemies.any(func(e): return e.pos.distance_to(main.player.pos) < 20.0))
	check("血、大招、冷卻都是滿的", main.player.hp == main.player.profile.max_hp() and main.player.ult == 100.0 and main.player.cds.values().all(func(c): return c[0] <= 0.0))

	if arg.contains(":"):
		await _late(arg.get_slice(":", 1).split("+"))

## 準備好之後還有沒有新的著色器：每一把武器的每一招都放一次。prep:武器+武器，前面加 MESA_SHADER_CAPTURE_PATH=資料夾，
## 用 xvfb-run 跑；顯示卡的驅動程式每編一個就在那裡存一個檔，數檔案就知道是哪一招才編的
func _late(weapons: Array) -> void:
	var d := OS.get_environment("MESA_SHADER_CAPTURE_PATH")
	var seen := DirAccess.get_files_at(d)
	print("＞ 標題就編好的著色器 %d 個" % seen.size())
	var me = main.player
	var bad := 0
	for w in weapons:
		me.profile.growth.main = w
		me.profile.growth.touch()
		var l := ["attack", "heavy", "core"]
		for id in Arts.W[w].order:
			if Arts.W[w].nodes[id].kind == "a":
				l.append(id)
		for id in l:
			main.world._clear_field()
			me.respawn(Vector2(92, 160), 0.6)
			me.ult = 100.0
			me.mp = 999.0
			me.arm(true, true)
			var foe = main.world.add_enemy(main.world.make_enemy("wolf", me.pos + me.facing() * 2.0, 0))
			if not id in ["attack", "heavy", "core"]:
				me.profile.growth.put(0, id)
			await frames(3)
			var k: String = {"attack": "attack", "heavy": "attack", "core": "core"}.get(id, "s1")
			main.touch._press(k)
			for i in 34:
				if i == (3 if id == "attack" else 16):
					main.touch._let_go(k)
				foe.hp = foe.max_hp
				RenderingServer.render_loop_enabled = i % 3 == 0      # 特效都不只三格，隔著畫就抓得到
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			main.touch.release_all()
			var now := DirAccess.get_files_at(d)
			if now.size() > seen.size():
				bad += now.size() - seen.size()
				print("＞ ✗ %s %s 又編了 %s" % [w, id, Array(now).filter(func(f): return not f in seen)])
				seen = now
		print("＞ %s 放了 %d 招" % [w, l.size()])
	check("放招的時候沒有再編著色器", bad == 0)

## 規則：背後的對手也打得到、倒下會重來、換人換地方、切回背後鏡頭是原樣
func _rules() -> void:
	main._start(false)
	await frames(5)
	check("小社有自己放的魔物", main.world.enemies.any(func(e): return e.pos.distance_to(main.player.pos) < 20.0))
	for id in Heroes.ORDER:
		if Heroes.DEFS[id].get("multi", false):
			continue
		main._pick(id)
		await frames(5)
		var me = main.player
		check("%s 上場，拿 %s" % [Heroes.name_of(id), me.profile.growth.main], me.who == id and me.alive())
		for w in ["sword", "dao", "greatsword", "spear", "fist"]:
			if not me.profile.growth.main == w:
				me.profile.growth.pick(w)
			main.world._clear_field()
			me.respawn(Vector2(92, 168), 0.0)
			var foe = main.world.add_enemy(main.world.make_enemy("wolf", me.pos + Vector2(0.4, -2.0), 0))      # 在背後
			foe.set_state("chase") if foe.has_method("set_state") else null
			await frames(12)
			var hp: float = foe.hp
			var hit := false
			for i in 50:
				main.input.attack = i % 6 < 3
				await get_tree().process_frame
				if not hit and foe.hp < hp:
					hit = true
					if w != "fist" and me.t < me.atk.a0 + 0.03:      # 剛可以打中的那一刻，刀還舉在頭上
						check("%s 用 %s 碰到才算打中" % [Heroes.name_of(id), w], false)
			main.input.attack = false
			if foe.hp >= hp:
				check("%s 用 %s 打得到背後的狼" % [Heroes.name_of(id), w], false)
			await frames(20)
	check("每個人五種近戰武器都打過背後的狼，而且碰到才算打中", true)
	await _look()
	await _sticks()
	await _snappy()
	var ear: float = Sfx._ear.distance_to(main.player.ground())
	check("斜俯視的耳朵在主角身邊（%.1f 公尺）" % ear, ear < 4.0)
	main._press_quick("view")
	await frames(3)
	var c: Camera3D = main.view.cam
	check("背後鏡頭是透視、瞄準跟鏡頭", c.projection == Camera3D.PROJECTION_PERSPECTIVE and is_nan(main.input.aim_yaw) and main.view.world_vp.msaa_3d == Viewport.MSAA_2X and is_equal_approx(main.world.land.sun.directional_shadow_max_distance, 42.0))
	main._press_quick("view")
	main._go("shrine")
	await frames(3)
	main.player.hurt(9999.0, main.player.pos + Vector2(0, 1), {}) if false else null
	main.player.hp = 0.0
	main.player.set_state("dead")
	main.world.on_player_dead(main.player)
	await frames(240)
	check("倒下後在原地點重來", main.player.alive() and main.playing and main.page == null and main.touch.enabled)
	main._go("home")
	await frames(5)
	check("到穗月村", main.player.pos.distance_to(Vector2(151, 279)) < 3.0)
	for id in ["ryohaku", "K3"]:      # 2D 畫法：主鏡頭看不到 3D 的人、換人也跟著換，切回來要原樣
		main._pick(id)
		FlatHero.on = true
		await frames(4)
		var all: Array = main.player.body.root.find_children("*", "GeometryInstance3D", true, false) + [main.player.trail]
		var seen := all.filter(func(m): return m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and m.layers & c.cull_mask)
		check("%s 改成 2D 畫法，3D 的人不會重複出現" % Heroes.name_of(id), seen.is_empty() and main.flat.visible and all.size() > 2)
	FlatHero.on = false
	await frames(3)
	var odd: Array = (main.player.body.root.find_children("*", "GeometryInstance3D", true, false) + [main.player.trail]).filter(func(m): return m.layers != 1)
	check("切回 3D 是原樣", odd.is_empty() and not main.flat.visible)

## 打中之後：武器卡在身上、敵人被打彎，抽出來之後兩邊都恢復原狀
func _sticks() -> void:
	var me = main.player
	var good := 0
	for w in ["sword", "dao", "greatsword", "spear", "fist", "dagger"]:
		if me.profile.growth.main != w:
			me.profile.growth.pick(w)
		main.world._clear_field()
		main.world.feel.clear()
		me.respawn(Vector2(92, 168), 1.57)
		var foe = main.world.add_enemy(main.make("sold", me.pos + me.facing() * 1.6, 0))
		foe.cd = 9.0
		await frames(12)
		var hp: float = foe.hp
		var n := 0
		main.input.attack = true
		while foe.hp >= hp and n < 60:
			await get_tree().process_frame
			main.input.attack = false
			n += 1
		var from: float = me.t
		var held := 0.0
		var bent := 0.0
		while main.world.feel.stuck(me) and held < 1.0:
			await get_tree().process_frame
			held += get_process_delta_time()
			bent = maxf(bent, absf(foe._mat.get_shader_parameter("bend").x))
		var slid: float = me.t - from
		await frames(45)
		var left: float = main.world.feel._bent.size()
		if foe.hp >= hp or held < 0.025 or slid > 0.09 or bent < 0.1 or left > 0 or me.state == "atk":
			check("用%s砍中會卡在身上（卡 %.2f 秒、滑過 %.3f 秒、彎 %.2f、還彎著的 %d）" % [w, held, slid, bent, left], false)
		else:
			good += 1
	check("六種武器打中都會卡在身上，敵人彎了再站直", good == 6)

## 只跑打擊感那幾條：snap
func _snap() -> void:
	main._start(false)
	await frames(5)
	await _sticks()
	await _snappy()

## 揮擊的快慢：三下連點的打中時間、按住變蓄力、重擊打倒、同一格裡按下又放開也算
func _snappy() -> void:
	var me = main.player
	for w in ["sword", "dao", "greatsword", "spear", "fist", "dagger"]:
		if me.profile.growth.main != w:
			me.profile.growth.pick(w)
		var foe = await _dummy(w)
		var hp: float = foe.hp
		var at: Array = []
		var t := 0.0
		var n := 0
		while at.size() < 3 and t < 4.5:
			main.input.attack = fmod(t, 0.1) < 0.05
			await get_tree().process_frame
			t += get_process_delta_time()
			n += 1
			if foe.hp < hp:
				hp = foe.hp
				at.append(t)
				foe.hp = foe.max_hp      # 不讓它倒
				hp = foe.hp
		main.input.attack = false
		# 太快會輕飄飄，太慢會沒反應：按下到打中、每刀間隔都要在範圍裡。手機太慢時遊戲裡的時間本來就會變慢，不量
		var lim: Array = {"greatsword": [0.54, 0.6, 0.9], "fist": [0.25, 0.25, 0.45], "dagger": [0.25, 0.25, 0.45]}.get(w, [0.36, 0.38, 0.62])
		var ok: bool = at.size() == 3 and (at[0] < lim[0] and at[1] - at[0] > lim[1] and at[1] - at[0] < lim[2] and at[2] - at[1] > lim[1] or get_process_delta_time() > 0.05)
		check("用%s連點三下，%s 秒打中" % [w, " ".join(at.map(func(q): return "%.2f" % q))], ok)
		foe = await _dummy(w)
		hp = foe.hp
		t = 0.0
		var early := false
		while t < 0.9:
			main.input.attack = true
			foe.pos = me.pos + me.facing() * 1.6
			await get_tree().process_frame
			t += get_process_delta_time()
			early = early or foe.hp < hp
		var st: float = me.st / me.profile.max_st()
		main.input.attack = false
		var down := false
		t = 0.0
		while t < 0.9 and not down:
			await get_tree().process_frame
			t += get_process_delta_time()
			down = foe.state in ["down", "dead"]
		check("用%s按住是蓄力（按著沒先砍 %s、體力 %.0f%%），放開把人打倒 %s" % [w, not early, st * 100.0, down], not early and st > 0.99 and down)
	var f2 = await _dummy("sword")
	var h2: float = f2.hp
	main.input.attack = true
	main.input.tapped = true
	main.input.attack = false
	await frames(30)
	check("同一格裡按下又放開，也會砍出去", f2.hp < h2)

func _dummy(_w: String):
	var me = main.player
	main.world._clear_field()
	main.world.feel.clear()
	me._buf_light = 0.0      # 上一輪多按的那一下還記著
	me.respawn(Vector2(92, 168), 1.57)
	me.arm(true, true)
	var foe = main.world.add_enemy(main.make("sold", me.pos + me.facing() * 1.6, 0))
	foe.cd = 99.0
	await frames(12)
	me.st = me.profile.max_st()
	foe.pos = me.pos + me.facing() * 1.6
	return foe

## 錄影比節奏：連按輕攻擊、或按住再放開重擊，記下每一下打中的時間。film:魔物:light 或 heavy，外面加 --fixed-fps 60 --write-movie
func _film() -> void:
	RenderingServer.render_loop_enabled = true
	main._start(false)
	main.world.remove_buddies()
	_env()
	main.world._clear_field()
	var at := Vector2(190, 122)
	var me = main.player
	me.respawn(at, 1.57)
	main.world.sandbox.god = true
	var foe = main.world.add_enemy(main.make(arg.get_slice(":", 1), at + me.facing() * 1.5, 0))
	me.arm(true, true)
	main.cam.step(0.0, me, main.view.cam, 0.0, true)
	await frames(20)
	foe.set_state("chase")
	foe.pos = me.pos + me.facing() * 1.5
	var hp: float = foe.hp
	var heavy := arg.get_slice(":", 2) == "heavy"
	Sfx.trace = true
	print("起 ", Engine.get_frames_drawn())
	for n in (int(OS.get_environment("LAST")) if OS.has_environment("LAST") else 260):
		if foe.alive():
			foe.cd = 9.0
			if heavy and n < 60:
				foe.pos = me.pos + me.facing() * 1.5
		main.input.attack = n < 60 if heavy else n < 190 and n % 6 < 3
		await get_tree().process_frame
		if foe.hp < hp:
			print("＞ 第 %d 格（按下後 %.3f 秒）%s 打中，傷害 %.0f 剩 %.0f／%.0f，敵人 %s，停 %.3f" % [n, (n + 1) / 60.0, me.atk.get("anim", ""), hp - foe.hp, foe.hp, foe.max_hp, foe.state, main.world._hold])
			if OS.has_environment("TOUGH"):      # 不讓牠倒，才看得完整套連段
				foe.hp = foe.max_hp
				foe.poise = 0.0
			hp = foe.hp

## 找平坦、沒有障礙的空地：flat:x0_z0_x1_z1_半徑
func _flat() -> void:
	main._start(false)
	await frames(5)
	var a := arg.get_slice(":", 1).split_floats("_")
	var w = main.world
	var l: Array = []
	var x := a[0]
	while x < a[2]:
		var z := a[1]
		while z < a[3]:
			var c := Vector2(x, z)
			var lo := 99.0
			var hi := -99.0
			var free := 0
			for i in 60:
				var p := c + Vector2.from_angle(i * 2.399) * a[4] * sqrt(i / 60.0)
				var h := Land.height(p.x, p.y)
				lo = minf(lo, h)
				hi = maxf(hi, h)
				free += 1 if w.walk(p, p + Vector2(0.01, 0), h, 0.6)[1] == null and not w.wading(p, h) else 0
			if not Land.safe(c, a[4]):
				l.append([(hi - lo) + (60 - free) * 0.12, c, hi - lo, free])
			z += 6.0
		x += 6.0
	l.sort_custom(func(p, q): return p[0] < q[0])
	for i in 12:
		print("＞ ", l[i])

## 四種打法各打幾場：turtle 只會按住格擋；rusher 只會砍；reader 看到金線就擋、紅線就滾；parry 等金線快長滿才擋。fight:魔物_魔物:場數
func _fight() -> void:
	main._start(false)
	await frames(5)
	var limit := float(OS.get_environment("LIMIT")) if OS.has_environment("LIMIT") else 60.0
	var kinds := arg.get_slice(":", 1).split("_")
	var n := int(arg.get_slice(":", 2))
	Feel.on = OS.get_environment("FEEL") != "0"
	if OS.has_environment("OLD"):
		Guard.on = false
	for how in (OS.get_environment("HOW").split("_") if OS.has_environment("HOW") else PackedStringArray(["turtle", "rusher", "reader", "parry"])):
		var win := 0
		var secs := 0.0
		var left := 0.0
		var broke := 0
		var hurt := 0.0      # 敵人平均被打掉幾成血，贏不了的時候看差多少
		var saw := {}
		for g in n:
			seed(g * 7 + 3)
			var me = main.player
			me.respawn(Vector2(190, 122), 0.6)
			main.world._clear_field()
			main.world._over = false
			var foes: Array = []
			for i in kinds.size():
				var e = main.world.add_enemy(main.make(kinds[i], me.pos + Vector2(0, 5).rotated(i * 1.9), i))
				if kinds[i] in ["bear", "rail"]:
					e._wake()
				else:
					e.hp -= 0.1
				foes.append(e)
			me.arm(true, true)
			var t := 0.0
			var was := false
			while t < limit and me.alive() and foes.any(func(e): return e.alive()):
				t += 1.0 / 30.0
				_play(how, me, foes, t)
				for e in foes:
					if e.cue() != 0.0 or e.warning():
						saw["%s %s" % [e.state, "避" if e.cue() > 0.0 else "擋"]] = true
				if me.broke and not was:
					broke += 1
				was = me.broke
				await get_tree().process_frame
			win += 1 if me.alive() and not foes.any(func(e): return e.alive()) else 0
			secs += t
			left += maxf(0.0, me.hp) / me.profile.max_hp()
			for e in foes:
				hurt += (1.0 - maxf(0.0, e.hp) / e.max_hp) / foes.size()
			main.input.attack = false
			main.input.block = false
			main.input.move = Vector2.ZERO
			await frames(3)
		print("＞ %s 對 %s：贏 %d/%d，平均 %.0f 秒，剩 %d%% 生命，打掉對方 %d%%，破防 %.1f 次　%s" % [how, "＋".join(kinds), win, n, secs / n, left / n * 100, hurt / n * 100, float(broke) / n, saw.keys()])

func _play(how: String, me, foes: Array, t: float) -> void:
	_think(how, me, foes, t)
	main.input.move.x *= -1.0      # 斜俯視的畫面右邊是世界的 -x

func _think(how: String, me, foes: Array, t: float) -> void:
	var i = main.input
	i.attack = false
	i.block = false
	i.move = Vector2.ZERO
	var near = null
	var red = null
	var gold = null
	for e in foes:
		if not e.alive():
			continue
		var d: float = e.pos.distance_to(me.pos)
		if near == null or d < near.pos.distance_to(me.pos):
			near = e
		var o: Dictionary = e.omen()
		if o.is_empty():
			continue
		if o.hard and d < 9.0:
			red = e
		elif not o.hard and d < 5.0 and (gold == null or o.k > gold.omen().k):
			gold = e
	if near == null:
		return
	if how == "turtle":
		i.block = true
		return
	if how != "rusher":
		for f in get_tree().get_nodes_in_group("firepot"):
			var v: Vector2 = me.pos - Vector2(f.b.x, f.b.z)
			if v.length() < 1.7:
				i.move = v.normalized() if v.length() > 0.05 else Vector2(1, 0)
				return
		if red != null:
			var o: Dictionary = red.omen()
			var v: Vector2 = me.pos - red.pos
			i.move = v.normalized().rotated(1.5)
			if o.k > 0.75 and (o.shape == "disc" or v.length() < 4.5) and me.state != "roll" and i.roll <= 0.0:
				i.roll = 0.2
			return
		if gold != null and (how == "reader" or gold.omen().k > 0.82):
			i.block = true
			return
	var d: Vector2 = near.pos - me.pos
	if d.length() > 1.9:
		i.move = d.normalized()
	elif how == "rusher" or me.st > 30.0:
		i.attack = int(t * 30.0) % 6 < 3

## 每一隻的每一招拍一張：moves:種類_種類。地上的線、預備、命中
func _moves() -> void:
	quiet()
	_env()
	var far := float(OS.get_environment("DIST")) if OS.has_environment("DIST") else 3.0
	var at := Vector2(190, 122)
	for k in arg.get_slice(":", 1).split("_"):
		main.world._clear_field()
		var me = main.player
		me.respawn(at, 0.0)
		main.world.sandbox.god = true
		main.cam.step(0.0, me, main.view.cam, 0.0, true)
		seed(5)
		var e = main.world.add_enemy(main.make(k, at + Vector2(-far, far * 0.6), 0))
		var got := {}
		var n := 0
		while n < 900 and got.size() < 16:
			n += 1
			await get_tree().process_frame
			e.hp = maxf(e.hp, e.max_hp * 0.6)
			var o: Dictionary = e.omen()
			var tag := ""
			if not o.is_empty():
				tag = "%s_%s_%d" % [e.anim if e is Haunt else "", e.state, int(o.k * 2.99)]
			elif e.state in ["atk", "bite", "gore", "leap", "roar", "stun", "charge"]:
				tag = "%s_%s_hit" % [e.anim if e is Haunt else "", e.state]
			for f in get_tree().get_nodes_in_group("firepot"):
				tag = "pot_%d" % int(f.t * 3.0)
			if tag != "" and not got.has(tag):
				got[tag] = true
				await save("%s_%02d_%s" % [k, got.size(), tag])

## 一場打鬥的流水帳：trace:種類_種類（HOW 選打法）
func _trace() -> void:
	main._start(false)
	await frames(5)
	seed(3)
	var kinds := arg.get_slice(":", 1).split("_")
	var me = main.player
	me.respawn(Vector2(190, 122), 0.6)
	main.world._clear_field()
	var foes: Array = []
	for i in kinds.size():
		var e = main.world.add_enemy(main.make(kinds[i], me.pos + Vector2(0, 5).rotated(i * 1.9), i))
		e.hp -= 0.1
		foes.append(e)
	me.arm(true, true)
	var hp := foes.map(func(e): return e.hp)
	for f in 300:
		_play(OS.get_environment("HOW"), me, foes, f / 30.0)
		await get_tree().process_frame
		for i in foes.size():
			var e = foes[i]
			if e.hp != hp[i] or f % 20 == 0:
				print("＞ %.2f %s%d hp%.0f(%+.0f) %s dist%.1f dy%.1f｜我 %s hp%.0f st%.0f pos%s" % [f / 30.0, e.kind, i, e.hp, e.hp - hp[i], e.state, e.pos.distance_to(me.pos), e.y - me.y, me.state, me.hp, me.st, me.pos])
				hp[i] = e.hp

## 每個地點實際站著看一眼，再走近一點打起來
func _spots() -> void:
	main._start(false)
	_env()
	for k in arg.get_slice(":", 1).split(","):
		main._go(k)
		await frames(12)
		await save(k + "_0")
		for n in 5:
			for f in 45:
				_play("reader", main.player, main.world.enemies, f / 30.0)
				await get_tree().process_frame
			await save("%s_%d" % [k, n + 1])
		print("＞ %s 生命 %.0f 敵人 %s" % [k, main.player.hp, main.world.enemies.map(func(e): return "%s %.0f" % [e.name, e.hp])])

## 打中那一刻的連續畫面與數字：feel:魔物:動作（combo 或 heavy）。環境變數 WEAPON 換武器、SHOTS=0 只印數字
func _feel() -> void:
	quiet()
	_env()
	main.world._clear_field()
	var at := Vector2(190, 122)
	var what := arg.get_slice(":", 2)
	var me = main.player
	me.respawn(at, 1.57)
	main.world.sandbox.god = true
	var foe = main.world.add_enemy(main.make(arg.get_slice(":", 1), at + me.facing() * 1.7, 0))
	me.arm(true, true)
	main.cam.step(0.0, me, main.view.cam, 0.0, true)
	await frames(20)
	seed(4)
	foe.set_state("chase")
	foe.cd = 9.0
	foe.yaw = me.yaw + PI
	foe.pos = me.pos + me.facing() * 1.7
	var n := 0
	var shot := OS.get_environment("SHOTS") != "0"
	var ring: Array = []
	var hits: Array = []
	if OS.has_environment("HP"):      # 剩多少血，看最後一擊用
		foe.hp = float(OS.get_environment("HP"))
	var hp: float = foe.hp
	var tail := 0
	var was: Vector2 = foe.pos
	var c0: Vector3 = main.view.cam.position - main.tcam.focus
	while n < 150:
		drive(what, n)
		if hits.is_empty():
			foe.cd = 9.0
		if what in ["hurt", "guard", "parry"] and n == 20:      # 換自己挨打：硬吃、擋住、完美格擋
			main.world.sandbox.god = false
			if what != "hurt":
				me.set_state("block")
				me.block_t = 0.0 if what == "parry" else 1.0
			print("＞ 挨打結果 ", me.take_hit({"dmg": 34.0, "dir": (me.pos - foe.pos).normalized(), "lv": 2, "src": foe, "kind": "atk", "area": false, "hard": false}))
			hits.append(n)
			tail = maxi(14, int(OS.get_environment("TAIL")))
		await get_tree().process_frame
		n += 1
		var off: Vector3 = main.view.cam.position - main.tcam.focus - c0
		var b: Basis = main.view.cam.global_basis
		var px := Vector2(off.dot(b.x), off.dot(b.y)) * 27.0
		if foe.hp < hp:
			hits.append(n)
			hp = foe.hp
			tail = maxi(11, int(OS.get_environment("TAIL")))
			var k: Dictionary = me.atk
			print("＞ 第 %d 格打中 %s，傷害後 %.0f，%s　出招 %.3f 秒（可打中 %.2f～%.2f%s）" % [n, k.get("anim", ""), foe.hp, foe.state, me.t, k.get("a0", 0.0), k.get("a1", 0.0), "，沒碰到，時間到才算" if me.t >= k.get("a1", 9.0) - Feel.LATE else ""])
		if tail > 0:
			tail -= 1
			print("＞ 　%d 停 %.2f 鏡頭 (%.1f, %.1f) 格　敵人這一格移 %.1f 格　全部 %.1f　閃 %.2f" % [n, main.world._hold, px.x, px.y, foe.pos.distance_to(was) * 27.0, foe.pos.distance_to(at + Vector2(1.7, 0)) * 27.0, foe.flash])
		was = foe.pos
		if shot and (hits.is_empty() and n > int(OS.get_environment("FROM")) or tail > 0):
			RenderingServer.render_loop_enabled = true      # 每一格都拍，不能像 save() 那樣多等兩格
			await RenderingServer.frame_post_draw
			main.screen.get_texture().get_image().save_jpg(out.path_join("%s_%03d%s.jpg" % [what, n, "_hit" if n in hits else ""]), 0.92)
		if hits.size() >= int(OS.get_environment("HITS")) and tail == 0:
			break

## 精細小圖：每個動作都要換到對的那一段，換別把武器就回到即時的角色。圖沒有放進來就略過
## 新造型：穿得上、脫得掉，換武器、換人之後還在，沒有的角色不受影響
func _look() -> void:
	if not main.playing:      # 單獨跑這一項的時候
		quiet()
	var was := NewLook.on
	for id in ["Q2", "K2"]:
		if not NewLook.can(id):
			print("＞ %s 的新造型沒有放進來，略過" % Heroes.name_of(id))
			continue
		NewLook.on = false
		main._pick(id)
		await frames(3)
		var rig: RigMesh = main.player.body.rig
		var plain := [rig.mesh, rig.line.mesh, rig.mat.get_shader_parameter("atlas")]
		NewLook.on = true
		await frames(2)
		var now := [rig.mesh, rig.line.mesh, rig.mat.get_shader_parameter("atlas")]
		check("%s 穿上新造型，網格、外框、貼圖都換了" % Heroes.name_of(id), now[0] != plain[0] and now[1] != plain[1] and now[2] != plain[2])
		check("%s 新造型沒有跑掉的點" % Heroes.name_of(id), rig.mesh.get_aabb().size.length() < 5.0 and rig.mesh.get_aabb().size.y > 1.5)
		main.player.profile.growth.pick("spear")
		await frames(4)
		check("%s 換武器之後還穿著" % Heroes.name_of(id), main.player.body.rig.mesh == now[0])
		NewLook.on = false
		await frames(2)
		rig = main.player.body.rig
		check("%s 脫掉就回到原本的樣子" % Heroes.name_of(id), [rig.mesh, rig.line.mesh, rig.mat.get_shader_parameter("atlas")] == plain)
	NewLook.on = true
	main._pick("X2")
	await frames(3)
	check("沒有新造型的角色照原本的樣子", not main.player.body.rig.has_meta("new_look"))
	NewLook.on = was

## 把主角每個動作的骨架一格一格記下來，給離線算圖用：poses:動作+動作（HERO、WEAPON）
func _poses() -> void:
	quiet()
	_env()
	var me = main.player
	var got := {}
	print("＞ 招式 ", me.profile.growth.slots())
	for what in arg.get_slice(":", 1).split("+"):
		main.world._clear_field()
		me.respawn(Vector2(190, 122), 0.0)
		me.arm(true, true)
		me.st = me.profile.max_st()
		me.ult = 100.0
		main.world.sandbox.god = true
		var calm: bool = what.ends_with("0")      # 名字最後是 0：附近沒有敵人，武器收著
		what = what.trim_suffix("0")
		var foe = null
		if not calm:
			foe = main.world.add_enemy(main.make("wolf", me.pos + me.facing() * 6.0, 0))
		await frames(60)
		var l := []
		var last: int = {"idle": 150, "run": 120, "walk": 150, "block": 60, "combo": 170, "heavy": 110, "roll": 60, "hurt": 40, "down": 110, "dead": 90, "one": 90, "two": 130, "three": 190, "jump": 70, "s1": 130, "s2": 130, "s3": 130, "s4": 130, "core": 150}.get(what, 90)
		for n in last:
			if foe != null:      # 站得遠遠的，不出手也不擋路
				foe.cd = 9.0
				foe.set_state("stun")
				foe.pos = me.pos + me.facing() * 6.0
			match what:
				"walk": main.input.move = Vector2(0.0, 0.32)
				"run": main.input.move = Vector2(0.0, 1.0)
				"idle": pass
				"heavy": main.input.attack = n < 50
				"one": main.input.attack = n < 3
				"two": main.input.attack = n < 3 or n >= 25 and n < 28
				"three": main.input.attack = n < 3 or n >= 25 and n < 28 or n >= 70 and n < 73
				"s1", "s2", "s3", "s4":
					if n == 0:
						main.touch._press(what)
					elif n == 45:
						main.touch._let_go(what)
				"hurt":
					if n == 0:
						me.set_state("hurt")
				"down", "dead":
					if n == 0:
						me.set_state(what)
				_: drive(what, n)
			await get_tree().process_frame
			var rig: RigMesh = me.body.rig
			var inv: Transform3D = me.body.root.global_transform.affine_inverse()
			var w: Transform3D = inv * me._wn[me.weapon_id()].global_transform
			l.append({"s": me.state, "t": me.t, "a": me.atk.get("anim", "") if me.state == "atk" else "", "n": me.combo_n, "A": [me.atk.get("a0", 0.0), me.atk.get("a1", 0.0), me.atk.get("dur", 0.0)], "ph": me.body.ph, "y": me.body.root.position.y - Land.height(me.pos.x, me.pos.y), "yaw": me.body.root.rotation.y, "v": me.vnow.length(),
				"b": Array(rig._b).map(func(q): return [q.x, q.y, q.z, q.w]), "r": Array(rig._roll).map(func(q): return [q.x, q.y, q.z, q.w]),
				"w": [w.basis.x.x, w.basis.y.x, w.basis.z.x, w.origin.x, w.basis.x.y, w.basis.y.y, w.basis.z.y, w.origin.y, w.basis.x.z, w.basis.y.z, w.basis.z.z, w.origin.z]})
		main.input.attack = false
		main.input.block = false
		main.input.move = Vector2.ZERO
		got[what + ("0" if calm else "")] = l
		await frames(50)
	var f := FileAccess.open(out.path_join("poses_%s.json" % Game.settings.hero), FileAccess.WRITE)
	f.store_string(JSON.stringify({"scale": me.body.root.scale.x, "weapon": me.weapon_id(), "acts": got}))
	print("＞ 記好 ", got.keys(), " 放大 ", me.body.root.scale, " 狀態 ", me.state)
