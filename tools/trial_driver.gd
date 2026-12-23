extends Node
## 試作（可丟棄）：招式試玩版的自動測試與截圖。用法：godot res://src/trial/trial.tscn -- --trial=moves|rules|shots=<招式,招式>|ui
const Arts := preload("res://src/trial/arts.gd")
var main
var arg := ""
var bad := 0
var out := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"

func _ready() -> void:
	await get_tree().create_timer(0.2).timeout
	main._start(false)
	await get_tree().process_frame
	main.set_process(false)
	match arg.get_slice(":", 0):
		"moves": _moves()
		"rules": _rules()
		"bear": _bear(arg.get_slice(":", 1) if ":" in arg else "")
		"shots": await _shots(arg.get_slice(":", 1).split(","), int(arg.get_slice(":", 2)) if arg.get_slice_count(":") > 2 else 3)
		"ui": await _ui()
		"scan": _scan()
	print("［試玩版］問題 %d 件" % bad)
	get_tree().quit(1 if bad > 0 else 0)

func ok(c: bool, s: String) -> void:
	if not c:
		bad += 1
		print("✗ ", s)

func tick(n: int = 1) -> void:
	for i in n:
		main.world._hold = 0.0
		main.world._slow = 0.0
		main.world.step(1.0 / 30.0)

func weapon_of(id: String) -> String:
	for w in Arts.WEAPONS:
		for t in Arts.WEAPONS[w].trees:
			if Arts.TREES[t].nodes.any(func(n): return n[0] == id):
				return w
	return ""

func use(w: String, id: String, lv: int) -> void:
	var b = main.book
	b.free = true
	b.pick(w)
	if Arts.ARTS[id].get("need", "") == "shield":
		b.set_off("shield")
	b.stage[id] = lv
	if Arts.ARTS[id].get("core", false):
		b.set_core(id)
	else:
		b.put(0, id)

## 每一招放在三隻靶子前面，看有沒有打到、多久回到可以動
func _moves() -> void:
	main.world.sandbox.god = true
	var only: String = arg.get_slice(":", 1) if ":" in arg else ""
	for w in Arts.WEAPONS:
		if only != "" and not w in only.split(","):
			continue
		for t in Arts.WEAPONS[w].trees:
			for id in Arts.moves(t):
				var line := "%-10s %-9s %s" % [w, id, Arts.name_of(id)]
				for lv in ([3] if id == "rift" else [1, 3]):
					use(w, id, lv)
					main.world.go("dummy")
					var p = main.player
					tick(6)
					if p.weapon_id() in ["bow", "crossbow", "musket"]:
						p.loaded[p.weapon_id()] = true
					var hp := 0.0
					var hits := 0
					var last := {}
					for e in main.world.enemies:
						e.pos.y -= 1.7
						e.home = e.pos
					for e in main.world.enemies:
						last[e] = e.hp
					if id == "rift":
						main.input.ult = true
						tick(40)
						main.input.ult = false
					else:
						p.press(id)
					var secs := -1.0
					var began := false
					for i in 420:
						tick()
						if id in ["after", "s-wall", "g-guard", "p-brace"] and i == 12:      # 架式要有人來打
							var src = main.world.enemies[0]
							p.take_hit({"dmg": 20.0, "dir": (p.pos - src.pos).normalized(), "src": src, "heavy": false})
						for e in main.world.enemies:
							if e.hp < last[e]:
								hp += last[e] - e.hp
								hits += 1
							last[e] = e.hp
						var busy: bool = p.art != "" or p.state in ["iai", "atk", "art"]
						began = began or busy
						if began and not busy and secs < 0.0:
							secs = i / 30.0
							ok((p.armed or id in ["noto", "flash", "rift"]) and p._tmp == "" and not p._half, "%s 第%d段：武器沒有復原" % [id, lv])
						if secs >= 0.0 and i / 30.0 > secs + (4.0 if id in ["x-trap", "x-chain", "m-gale"] else 1.6):
							break
					var kind: String = "無傷害類" if id in ["hard", "step", "breath", "x-load", "r-quick", "m-edge", "k-smoke", "s-wall"] else ""
					ok(began, "%s 第%d段：放不出來（%s）" % [id, lv, p.state])
					ok(secs >= 0.0, "%s 第%d段：14 秒內沒有結束（%s）" % [id, lv, p.state])
					ok(hp > 0.0 or kind != "", "%s 第%d段：沒有打到" % [id, lv])
					line += "　%d段 %4d 傷害 %2d 下 %.1f 秒" % [lv, hp, hits, secs]
				print(line)
	for w in Arts.WEAPONS:      # 副手鍵
		if only != "" and not w in only.split(","):
			continue
		for o in Arts.WEAPONS[w].offs:
			main.book.pick(w)
			main.book.set_off(o)
			main.world.go("dummy")
			for e in main.world.enemies:
				e.pos.y -= 1.7
				e.home = e.pos
			tick(6)
			var hp0 := 0.0
			for e in main.world.enemies:
				hp0 += e.hp
			main.player.press_off()
			tick(45)
			var hp1 := 0.0
			for e in main.world.enemies:
				hp1 += e.hp
			ok(hp1 < hp0, "副手 %s＋%s 沒有打到" % [w, o])
			ok(main.player.weapon_id() == w and main.player.state in ["idle", "run"], "副手 %s＋%s 沒有回到主武器（%s）" % [w, o, main.player.state])
			print("副手 %s＋%s　%d" % [w, o, hp0 - hp1])
		main.book.set_off(Arts.WEAPONS[w].off)

func foe(kind: String, d: float) -> Variant:
	main.world.sandbox.auto = false
	for e in main.world.enemies:
		e.root().queue_free()
	main.world.enemies.clear()
	main.world.status.clear()
	var p = main.player
	return main.world.add_enemy(main.world.make_enemy(kind, p.pos + p.facing() * d, 0))

func _rules() -> void:
	var b = main.book
	var p = main.player
	var w = main.world
	# 22 點規則：照順序點得下去、二選一、點數會用完
	for m in Arts.WEAPONS:
		b.pick(m)
		b.set_free(false)
		b.wipe()
		ok(b.slots().all(func(s): return s == "") and b.core == "", "%s 歸零後格子沒清空" % m)
		var moved := true
		while moved and b.left() > 0:
			moved = false
			for t in b.trees():
				for n in Arts.TREES[t].nodes:
					if b.level(n[0]) == 0 and b.why(n[0]) == "":
						b.learn(n[0])
						moved = true
		ok(b.spent() <= b.POINTS, "%s 花了 %d 點" % [m, b.spent()])
		for t in b.trees():
			var got: Array = Arts.TREES[t].nodes.filter(func(n): return n[8] != "" and b.level(n[0]) > 0).map(func(n): return n[8])
			ok(not (got.has("L") and got.has("R")), "%s 兩個方向都學到了" % m)
		var cores: Array = b.trees().map(func(t): return Arts.TREES[t].nodes.filter(func(n): return n[5] == "c" and b.level(n[0]) > 0).size())
		print("22 點照順序點 %s：花 %d、核心 %s、格子 %s＋%s" % [m, b.spent(), cores, b.slots(), b.core])
		# 每一顆核心都要能在 22 點內學到
		for t in b.trees():
			for n in Arts.TREES[t].nodes:
				if n[5] != "c":
					continue
				b.wipe()
				var cost := _reach(t, n[0])
				ok(cost > 0 and cost <= b.POINTS, "%s 的核心 %s 用 22 點學不到（%d）" % [m, n[1], cost])
				print("　最少 %d 點學到核心「%s」" % [cost, n[1]])
		b.wipe()
		b.set_free(true)
		ok(b.slots().all(func(s): return s != "") and b.core != "", "%s 切回全部學會後格子有空的" % m)
	# 狀態效果
	b.pick("dao")
	w.sandbox.god = false
	w.go("dummy")
	var e = foe("boar", 2.0)
	tick(2)
	use("dao", "lift", 1)
	p.press("lift")
	var top := 0.0
	for i in 40:
		tick()
		top = maxf(top, e.hover)
	ok(top > 0.8, "挑斬沒有把野豬打上半空（%.2f）" % top)
	tick(60)
	ok(e.hover == 0.0, "野豬沒有落地")
	e = foe("boar", 8.0)
	var from: Vector2 = e.pos
	w.afflict(e, {"root": 3.0}, Vector2.ZERO)
	tick(60)
	ok(e.pos.distance_to(from) < 0.05, "定身的敵人還在動 %.2f" % e.pos.distance_to(from))
	for q in [["boar", 3.0], ["wolf", 1.0]]:
		e = foe(q[0], 6.0)
		e.take_hit({"dmg": 5.0, "dir": Vector2.DOWN, "heavy": true, "src": p, "skull": 1.0, "back": 1.0, "stun": q[1], "blunt": true, "counter": false, "rift": false, "ranged": false})
		w.afflict(e, {"stun": q[1]}, Vector2.DOWN)
		var n := 0
		while e.state == "stun" and n < 300:
			tick()
			n += 1
		ok(absf(n / 30.0 - q[1]) < 0.15, "%s 該暈 %.1f 秒，實際 %.2f" % [q[0], q[1], n / 30.0])
	# 強體：挨打不中斷、傷害減半
	w.go("dummy")
	tick(3)
	e = foe("boar", 5.0)
	use("dao", "hard", 1)
	p.press("hard")
	tick(8)
	var hp: float = p.hp
	ok(p.take_hit({"dmg": 20.0, "dir": Vector2.UP, "src": e, "heavy": false}) == "hit" and p.state != "hurt" and absf(hp - p.hp - 10.0) < 0.1, "強體沒作用（%s，少 %.1f）" % [p.state, hp - p.hp])
	# 冷卻中不能再放
	w.go("dummy")
	tick(3)
	use("dao", "lift", 1)
	p.press("lift")
	tick(60)
	ok(p.blocked("lift") == "冷卻中", "挑斬放完沒有冷卻")
	# 每招放到一半被打、被中斷，都要能復原
	for id in Arts.ARTS:
		if id == "rift":
			continue
		var wp := weapon_of(id)
		for cut in [3, 9, 18]:
			w.sandbox.god = true
			w.go("dummy")
			use(wp, id, 3)
			tick(4)
			p.press(id)
			tick(cut)
			p.inv = 0.0
			p.take_hit({"dmg": 5.0, "dir": Vector2.DOWN, "src": w.enemies[0], "heavy": true})
			var n := 0
			while (p.art != "" or not p.state in ["idle", "run"]) and n < 400:
				tick()
				n += 1
			ok(n < 400 and p._tmp == "" and not p._half and not p._flip, "%s 第 %d 格被打之後卡住（%s、%s）" % [id, cut, p.state, p.art])
	# 倒下會重來
	w.sandbox.god = false
	w.go("boar")
	p.inv = 0.0
	p.hp = 1.0
	p.take_hit({"dmg": 50.0, "dir": Vector2.DOWN, "src": w.enemies[0], "heavy": true})
	ok(p.state == "dead", "沒有倒下")
	tick(80)
	ok(p.alive() and p.hp > 50.0, "倒下後沒有重來")
	# 每個場地都跑 20 秒，照按四招
	for f in w.FIELDS:
		for m in Arts.WEAPONS:
			w.sandbox.god = true
			w.sandbox.auto = true
			b.pick(m)
			w.go(f)
			for i in 300:
				if i % 25 == 5:
					p.press(b.slots()[i / 25 % 4])
				elif i % 90 == 60:
					p.press_off()
				elif i % 100 == 80:
					p.press(b.core)
				tick()
			ok(p.alive(), "%s 在 %s 倒下" % [m, f])
			ok(is_finite(p.pos.x) and p.y > -20.0, "%s 在 %s 掉出地圖" % [m, f])
		print("場地 %s：討伐累計 %d" % [f, w.kills])

## 巨熊打不打得死、會不會打人。每把武器照順序出招，最多打 90 秒
func _bear(only: String) -> void:
	var b = main.book
	var p = main.player
	var w = main.world
	for m in (only.split(",") if only != "" else PackedStringArray(Arts.WEAPONS.keys())):
		w.sandbox.god = false
		b.pick(m)
		main._go("bear")
		var e = null
		for x in w.enemies:
			if x.kind == "bear":
				e = x
		ok(e != null, "%s 找不到巨熊" % m)
		if e == null:
			continue
		var low: float = p.hp
		var n := 0
		while n < 2700 and e.alive():
			var to: Vector2 = e.pos - p.pos
			var far: bool = p.wdef().type in ["gun", "crossbow", "bow"]
			var mv := Vector2.ZERO
			if to.length() > (8.0 if far else 2.6):
				mv = to.normalized()
			p.input.cam_yaw = atan2(to.x, to.y)      # 面向巨熊往前走
			p.input.move = Vector2(0, 1) if mv != Vector2.ZERO else Vector2.ZERO
			if n % 24 == 5:
				p.press(b.slots()[n / 24 % 4])
			elif n % 200 == 100:
				p.press(b.core)
			elif n % 24 == 17:
				p.press_off()
			tick()
			low = minf(low, p.hp)
			n += 1
		print("巨熊 %s：%s，用了 %.0f 秒，剩 %.0f 血；玩家最低 %.0f 血" % [m, "打倒" if not e.alive() else "沒打倒", n / 30.0, e.hp, low])
		ok(e.hp < e.max_hp * 0.9, "%s 打不到巨熊" % m)

## 用最少點數學到某個核心：反覆找出擋住的原因，隨便補一個能點的
func _reach(t: String, id: String) -> int:
	var b = main.book
	var side := ""
	for guard in 40:
		if b.why(id) == "":
			b.learn(id)
			return b.spent()
		var best := ""
		for n in Arts.TREES[t].nodes:
			if n[5] != "c" and b.level(n[0]) == 0 and b.why(n[0]) == "" and (n[8] == "" or n[8] == Arts.node(id)[8] or Arts.node(id)[8] == ""):
				var need: String = b.why(id)
				var tier := 0 if "初學" in need else (1 if "熟練" in need else (2 if "精通" in need else 9))
				if n[2] == tier or Arts.node(id)[6].has(n[0]):
					best = n[0]
					break
		if best == "":
			for n in Arts.TREES[t].nodes:
				if n[5] != "c" and b.level(n[0]) == 0 and b.why(n[0]) == "":
					best = n[0]
					break
		if best == "":
			return -1
		b.learn(best)
	return -1

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")

## 招式連拍：每招從側面拍 8 格，拼成一張
func _shots(ids: PackedStringArray, lv: int) -> void:
	main.ui.visible = true
	main.touch.visible = false
	main.hud.visible = false
	main.quick.visible = false
	for id in ids:
		var w := weapon_of(id)
		use(w, id, lv)
		main.world.go("dummy")
		tick(6)
		var p = main.player
		p.press(id)
		var total := 0.0
		for s in Arts.ARTS[id].seq:
			total += s.dur
		var n := 10
		var sheet: Image
		var gap := maxi(1, roundi(minf(total, 4.5) * 30.0 / n))
		for i in n:
			tick(gap)
			if id in ["after", "s-wall", "g-guard", "p-brace"] and i == 2:
				p.take_hit({"dmg": 20.0, "dir": -p.dir, "src": main.world.enemies[0], "heavy": false})
			var f: Vector2 = p.facing()
			var c: Vector3 = p.ground() + Vector3(f.x, 0, f.y) * 1.5 + Vector3(0, 1.1, 0)
			main.view.cam.position = c + Vector3(f.x, 0, f.y).rotated(Vector3.UP, 1.75) * 6.0 + Vector3(0, 0.9, 0)
			main.view.cam.look_at(c)
			if OS.get_environment("CAM") == "1":      # 玩家實際看到的角度
				main.cam.yaw = 0.0
				main.cam.step(1.0 / 30.0, p, main.view.cam, 0.0, true)
			main.world.fx.cam_basis = main.view.cam.global_basis
			RenderingServer.global_shader_parameter_set("player_pos", p.ground())
			main.world.fxs.step(0.0)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			if OS.get_environment("CAM") == "1":
				im = im.get_region(Rect2i(im.get_width() / 2 - 266, 0, 532, 420))
				im.resize(380, 300)
			else:
				im = im.get_region(Rect2i(im.get_width() / 2 - 190, im.get_height() / 2 - 150, 380, 300))
			if sheet == null:
				sheet = Image.create(380 * 5, 300 * 2, false, im.get_format())
			sheet.blit_rect(im, Rect2i(0, 0, 380, 300), Vector2i(i % 5 * 380, i / 5 * 300))
		sheet.save_png(out + "/m_" + id + ".png")
		print("拍好 ", id)

func _ui() -> void:
	main.set_process(true)
	await get_tree().create_timer(1.2).timeout
	await _shot("ui_play")
	for t in ["weapon", "skill", "field", "set"]:
		main._open_tab(t)
		await get_tree().create_timer(0.3).timeout
		await _shot("ui_" + t)
	main.book.pick("sword")
	main.menu.tab = "skill"
	main.menu._refresh()
	await get_tree().create_timer(0.3).timeout
	main.menu._sc.scroll_vertical = 900
	await get_tree().create_timer(0.2).timeout
	await _shot("ui_skill2")
	main.menu.close()
	main.book.pick("dao")
	main.world.sandbox.nocd = false
	main._go("dummy")
	await get_tree().create_timer(0.5).timeout
	main.touch._fire_key("s1")
	await get_tree().create_timer(0.7).timeout
	main.touch._fire_key("s2")
	await get_tree().create_timer(0.6).timeout
	await _shot("ui_fight")
	main._show_title()
	await get_tree().create_timer(0.5).timeout
	await _shot("ui_title")

## 找一塊夠大又平坦的空地：離最近的樹、石頭、村牆越遠越好
func _scan() -> void:
	var w = main.world
	var cols := {}
	for k in w.forest._cols:
		for c in w.forest._cols[k]:
			cols[Vector2(c.x, c.z)] = c
	print("空地：", w.forest.clearings)
	var l: Array = []
	for xi in range(-50, 51):
		for zi in range(-30, 51):
			var c := Vector2(xi, zi)
			if Village.inside(c, 5.0) or c.length() > 48.0:
				continue
			var d := 99.0
			for p in cols:
				d = minf(d, p.distance_to(c) - cols[p].r)
			var dh := 0.0
			for i in 24:
				var q := c + Vector2.from_angle(i * 0.7854) * (3.0 + 3.0 * (i / 8))
				dh = maxf(dh, absf(Forest.height(q.x, q.y) - Forest.height(c.x, c.y)))
			if dh < 1.2 and Forest.height(c.x, c.y) > Forest.WATER + 0.2:
				l.append([d, c, dh])
	l.sort_custom(func(a, b): return a[0] > b[0])
	for i in 14:
		print(l[i])
