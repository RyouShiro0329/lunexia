extends RefCounted
## 兩張戶外地圖之間的規則：從月霞開始、搭船來回、存檔接續、迷霧、驛站、採集、紮營、換場景畫風、送信、同行的人、地圖頁。
## 由 dev_driver.gd 的 --dev=maps 呼叫，d 是那支驅動程式。

static func run(d) -> void:
	var n := [0, 0]
	var ck := func(name: String, ok: bool, extra = "") -> void:
		n[0 if ok else 1] += 1
		print("  %s %s　%s" % ["通過" if ok else "失敗", name, extra if not ok else ""])
	await _start(d, ck)
	await _letter(d, ck)
	await _posts(d, ck)
	await _camp(d, ck)
	await _restyle(d, ck)
	await _page(d, ck)
	await _boat(d, ck)
	await _old(d, ck)
	print("RESULT 通過 %d 失敗 %d" % n)

static func _rest(d, n: int = 3) -> void:
	for i in n:
		await d.get_tree().process_frame

## 等畫面淡出、換好地方、再淡入
static func _moved(d) -> void:
	for i in 400:
		await d.get_tree().process_frame
		if d.main._travel == null and not d.main._relook and SceneLook.id == Game.settings.look and not d.main.view.is_dark():
			return

static func _go(d, at: Vector2) -> void:
	d.main.world.put(d.main.player, at, 0.0)
	d._run(12)

static func _start(d, ck: Callable) -> void:
	var main = d.main
	main.first_map = "tsukika"
	Game.reset_progress()
	main._start(false)
	await _rest(d)
	var w: GameWorld = main.world
	var land: Land = w.land
	ck.call("新的旅程從月霞的穗月村開始", land.id == "tsukika" and land.place(main.player.pos, "") == "穗月村", main.player.pos)
	ck.call("同行的是阿楓，村裡就看不到阿楓", w.buddies.size() == 1 and w.buddies[0].me.tag == "阿楓" and w.with_us("y_"))
	ck.call("月霞有 7 處驛站，每一處都叫得出名字、旁邊有火堆", land.posts().size() == 7 and land.posts().all(func(q): return land.places.has(q[0]) and land.fires().any(func(f): return f[0] == q[0])))
	ck.call("野外沒有現成的火堆", not land.fires().any(func(f): return f[0] in ["peak", "dojo", "bear", "cove"]), land.fires())
	ck.call("剛出門只知道穗月村的驛站", not main.player.profile.atlas.has("tsukika", "post", "port") and not main.player.profile.atlas.has("tsukika", "post", "tea"))
	for e in ["board", "pack", "boat"]:
		var at: Vector2 = land.spot(e, land.start)
		ck.call("%s 站得到人" % e, at != Vector2.INF and w.land.collide(at, 0.3, Land.height(at.x, at.y))[0].distance_to(at) < 1.6 and not land.deep(at.x, at.y), at)
	var bad := []
	for q in land.posts():      # 每處驛站都站得下人，到站不會掉進水裡或卡在東西裡
		var h := Land.height(q[1].x, q[1].y)
		if land.deep(q[1].x, q[1].y) or land.collide(q[1], 0.35, h)[1] != null:
			bad.append(q)
	ck.call("每處驛站都站得下人", bad.is_empty(), bad)
	var seen := 0
	for id in Contracts.DEFS:
		if Contracts.map_of(id) != "tsukika":
			continue
		seen += 1
		var c: Dictionary = Contracts.DEFS[id]
		if c.has("to"):
			ck.call("%s：收件的人在島上" % c.name, land.who_at(c.to) != Vector2.INF)
		else:
			var k: String = c.parts.keys()[0]
			ck.call("%s：島上的野獸夠交差" % c.name, land.foes().filter(func(q): return q[0] == c.kind).size() >= c.parts[k] + 2)
	ck.call("月霞有三件委託", seen == 3, seen)

static func _letter(d, ck: Callable) -> void:
	var main = d.main
	var w: GameWorld = main.world
	var q: Quest = w.quest
	var p: PlayerActor = main.player
	_go(d, w.land.spot("board", p.pos))
	ck.call("站在公告欄前面可以接委託", main._spot() == "board")
	main._open_board()
	await _rest(d)
	var txt := ""
	for l in main.board_page.find_children("*", "Label", true, false):
		txt += l.text
	ck.call("公告欄只列出月霞的委託", "送信到漁港" in txt and "清剿狼嶺" in txt and not "廢礦坑調查" in txt, txt)
	main.board_page._close()
	q.accept("letter")
	ck.call("接了送信先去補給處", q.title() == "到補給處整理行囊" and q.goal() != null and Vector2(q.goal().x, q.goal().z).distance_to(w.land.spot("pack", p.pos)) < 0.1, q.title())
	q.on_packed(p)
	var to: Vector2 = w.land.who_at("船主")
	var m = q.marker()
	ck.call("目標是漁港的船主，指引沿著路走", q.title() == "把信交給漁港的船主" and Vector2(q.goal().x, q.goal().z).distance_to(to) < 0.1 and Vector2(m.x, m.z).distance_to(p.pos) < 120.0 and q.away > 500.0, [q.title(), m, q.away])
	var from: Vector2 = p.pos      # 照著指引一路走，走得到船主那裡，而且不會繞太遠
	var walked := 0.0
	for i in 400:
		var g: Vector2 = w.land.guide(from, to)
		var s := from.move_toward(g, 6.0)
		walked += from.distance_to(s)
		from = s
		if from.distance_to(to) < 1.0:
			break
	ck.call("照指引走得到船主那裡", from.distance_to(to) < 1.0 and walked < 1300.0, [from, walked])
	var coin: int = p.profile.coin
	_go(d, w.land.spot("board", to))
	ck.call("只走到公告欄不算交付", q.contract == "letter")
	_go(d, to + Vector2(0.5, 0.8))
	ck.call("走到船主面前就交付，拿到報酬", q.contract == "" and p.profile.coin == coin + Contracts.DEFS.letter.pay, [q.contract, p.profile.coin - coin])
	for i in 200:      # 結算畫面晚一點才會跳出來，等到了再關掉
		await d.get_tree().process_frame
		if main.page != null:
			break
	ck.call("交付之後有結算畫面，可以繼續", main.page != null and main.page_kind == "over")
	main._resume_play()
	q.accept("letter")
	main._open_board()
	await _rest(d)
	ck.call("同一封信不能再送一次：接不到，公告欄也不列", q.contract == "" and not main.board_page.find_children("*", "Label", true, false).any(func(l): return "送信到漁港" in l.text), q.contract)
	main.board_page._close()

static func _posts(d, ck: Callable) -> void:
	var main = d.main
	var w: GameWorld = main.world
	var q: Quest = w.quest
	var p: PlayerActor = main.player
	var a: Atlas = p.profile.atlas
	var post := {}
	for e in w.land.posts():
		post[e[0]] = e[1]
	a.of("tsukika").post.clear()
	_go(d, post.port + Vector2(3.0, -2.0))
	ck.call("走近驛站就發現並記住", a.has("tsukika", "post", "port") and not a.has("tsukika", "post", "salt"), a.of("tsukika").post)
	_go(d, post.port)
	ck.call("站在驛站旁有「驛站」可以按", main._spot() == "post" and q.no_ride() == "", [main._spot(), q.no_ride()])
	p.profile.coin = 50
	ck.call("沒發現過的驛站去不了", not q.ride("home") and p.pos.distance_to(post.port) < 1.0 and p.profile.coin == 50)
	_go(d, post.home)
	ck.call("穗月村的驛站也發現了", a.has("tsukika", "post", "home"))
	var cost := q.fare("home", "port")
	ck.call("越遠越貴，最少一個銅錢", cost > q.fare("home", "tea") and q.fare("home", "tea") >= 1 and cost <= 8, [cost, q.fare("home", "tea")])
	p.profile.coin = cost - 1
	ck.call("錢不夠就不能搭", not q.ride("port") and p.profile.coin == cost - 1)
	p.profile.coin = 50
	main.menu.request_ride.emit("port")
	await _moved(d)
	ck.call("搭到漁港，付了車資，同伴也到了", p.pos.distance_to(post.port) < 1.0 and p.profile.coin == 50 - cost and w.buddies[0].me.pos.distance_to(p.pos) < 6.0, [p.pos, p.profile.coin])
	_go(d, post.port + Vector2(12.0, 0.0))
	ck.call("離開驛站就不能搭", q.no_ride() != "" and not q.ride("home"))
	_go(d, post.port)
	var e = w.enemies[0]
	var was: Vector2 = e.pos
	e.pos = p.pos + Vector2(6, 0)
	ck.call("附近有敵人就不能搭", q.no_ride() != "" and not q.ride("home"))
	e.pos = was
	# 迷霧
	var peak: Vector2 = w.land.places.peak[1]
	ck.call("走過的地方看得到，沒去過的還蓋著", a.seen("tsukika", _cell(p.pos.x), _cell(p.pos.y)) and not a.seen("tsukika", _cell(peak.x), _cell(peak.y)))
	var b := Atlas.new()
	ck.call("新地方只算一次新的", b.look("tsukika", peak) and not b.look("tsukika", peak))
	b.maps.clear()
	b.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	ck.call("迷霧、地點、驛站存得回來", b.to_dict() == a.to_dict() and b.has("tsukika", "found", "port") and b.has("tsukika", "post", "port"))
	b.from_dict({"tsukika": {"fog": "@@", "found": 3}, "nowhere": {}, "hunt": 5})
	ck.call("壞掉的地圖紀錄當成沒走過", b.maps.keys() == ["tsukika"] and not b.seen("tsukika", 5, 5) and b.of("tsukika").found == [])

## 離 p 最近、撿得到 kind 的地方
static func _find(w: GameWorld, kind: String, p: Vector2) -> Array:
	return w.land.forage_near(p, 400.0, func(q): return q[1] == kind and not Land.safe(q[0], 20.0) and w.nearest_enemy(q[0], 30.0) == null)

## 走到旁邊，按著動手，直到撿到一份
static func _pick(d, at: Vector2) -> void:
	var p: PlayerActor = d.main.player
	for r: float in [1.2, 1.5, 1.75]:
		for i in 8:
			var q := at + Vector2.from_angle(i * TAU / 8.0) * r
			if d.main.world.land.collide(q, 0.4, Land.height(q.x, q.y))[1] == null:
				_go(d, q)
				if d.main.world.hand_near(p) != null:
					p.input.use = 0.3
					d._run(75)
					return

static func _camp(d, ck: Callable) -> void:
	var main = d.main
	var w: GameWorld = main.world
	var q: Quest = w.quest
	var p: PlayerActor = main.player
	var pf := p.profile
	for i in range(-576, 576, 60):      # 把整座島的草木都問過一次，才找得到最近的
		for j in range(-576, 576, 60):
			w.land._ready_cols(Vector2(i, j))
	var log_at := _find(w, "log", p.pos)
	var stump := _find(w, "stump", p.pos)
	var n := pf.count("twig")
	_pick(d, log_at[0])
	ck.call("倒木撿得到樹枝", pf.count("twig") == n + 1, [log_at, p.pos, p.state])
	_pick(d, log_at[0])
	ck.call("一根倒木撿兩次就沒了", pf.count("twig") == n + 2 and (w.hand_near(p) == null or w.hand_near(p).pos != log_at[0]), pf.count("twig"))
	_pick(d, stump[0])
	ck.call("樹樁的木心取得到樹脂", pf.count("resin") >= 1, stump)
	w.renew()
	ck.call("休養過之後又長回來", w.picked.is_empty())
	pf.bag.hide = 0
	pf.bag.pelt = 1
	ck.call("樹枝、樹脂加一張獸皮，合成紮營組", pf.craft(["twig", "resin", "pelt"]) == "kit" and pf.count("kit") == 1 and pf.count("pelt") == 0)
	_go(d, w.land.start)
	ck.call("聚落裡不能紮營", q.no_camp() != "" and not q.pitch() and pf.count("kit") == 1)
	var den: Array = w.land.foes()[0]
	_go(d, Vector2(den[1], den[2]))
	ck.call("野獸就在旁邊，不能紮營", q.no_camp() != "" and not q.pitch())
	var was := {}
	for e in w.enemies:      # 野獸走開了，窩還是牠們的
		was[e] = e.pos
		e.pos += Vector2(900, 0)
	ck.call("野獸的地盤不能紮營", q.no_camp() != "" and not q.pitch())
	for e in was:
		e.pos = was[e]
	bad_camps(w, ck)
	var at := _field(d)
	_go(d, at)
	ck.call("野外的平地可以紮營", q.no_camp() == "", [at, q.no_camp()])
	main._open_menu("bag")
	main.menu.picked = "kit"
	main.menu._refresh()
	await _rest(d)
	var b: Array = main.menu.find_children("*", "Button", true, false).filter(func(x): return x.text == "在這裡紮營" and x.is_visible_in_tree())
	ck.call("背包裡點紮營組，有「在這裡紮營」", b.size() == 1 and not b[0].disabled)
	b[0].pressed.emit()
	await _moved(d)
	ck.call("用掉一份，營地搭在面前", pf.count("kit") == 0 and is_instance_valid(q._tent) and q._tent.at.distance_to(p.pos) < 2.6 and not main.menu.visible, q.camp)
	var fire: Vector2 = q._tent.at
	ck.call("火堆會擋人", w.land.collide(fire + Vector2(0.1, 0), 0.35, Land.height(fire.x, fire.y))[1] != null)
	p.wounds.put("bleed", 1)
	p.wounds.put("bone", 2)
	d._run(130)
	ck.call("在火旁坐一會兒，I、II 級的傷就好了", p.wounds.all().is_empty(), p.wounds.all())
	pf.bag.kit = 1
	_go(d, _field(d, fire))
	ck.call("換地方再搭，舊的就收掉，也不擋路了", q.pitch() and q._tent.at.distance_to(fire) > 20.0 and w.land.collide(fire + Vector2(0.1, 0), 0.35, Land.height(fire.x, fire.y))[1] == null and w.land.get_children().filter(func(c): return c is Camp and not c.is_queued_for_deletion()).size() == 1)
	fire = q._tent.at
	# 倒下：送回最近的聚落，不是營地
	var haven: Vector2 = w.land.haven(p.pos)
	q.on_wiped()
	ck.call("倒下的時候關掉遊戲，下次在最近的聚落", Vector2(Game.quest_save.x, Game.quest_save.z).distance_to(haven) < 0.1, [Game.quest_save.x, Game.quest_save.z, haven])
	p.hp = 0.0
	p.set_state("dead")
	w.retry(true)
	ck.call("倒下送回最近的聚落，營地還在", p.pos.distance_to(haven) < 2.5 and Land.safe(p.pos) and p.alive() and q._tent.at == fire, [p.pos, haven])
	ck.call("營地寫進存檔", Game.quest_save.camp.map == "tsukika" and absf(Game.quest_save.camp.x - fire.x) < 0.01)

## 在設定頁換場景的畫風：地圖原地重蓋一次，人、野獸、村民、營地、撿過的東西都不能動到
static func _restyle(d, ck: Callable) -> void:
	var main = d.main
	var w: GameWorld = main.world
	var p: PlayerActor = main.player
	var hit := func(text: String) -> bool:
		var b: Array = main.menu.find_children("*", "Button", true, false).filter(func(x): return x.text == text and x.is_visible_in_tree() and not x.is_queued_for_deletion())
		if b.size() == 1:
			b[0].pressed.emit()
		return b.size() == 1
	# 地圖、礦坑裡每一種著色器與貼圖，都要是同一種畫風的
	var mixed := func(oil: bool) -> Array:
		var bad := {}
		for n in w.land.find_children("*", "GeometryInstance3D", true, false) + w.cave.find_children("*", "GeometryInstance3D", true, false):
			var ms: Array = [n.material_override]
			var mesh: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh != null else null)
			for i in (mesh.get_surface_count() if mesh != null else 0):
				ms.append(mesh.surface_get_material(i))
			for m in ms:
				if not m is ShaderMaterial:
					continue
				var f: String = m.shader.resource_path
				if f.ends_with("_o.gdshader") != oil and ResourceLoader.exists(f.replace("_o.gdshader", ".gdshader") if not oil else f.replace(".gdshader", "_o.gdshader")):
					bad[f.get_file()] = true
				for k in ["tex", "tex2", "grass_tex", "dirt_tex", "rock_tex"]:
					var t = m.get_shader_parameter(k)
					if t is Texture2D and (t.resource_path.get_base_dir().ends_with("_o") if not oil else ResourceLoader.exists(t.resource_path.replace("assets/tex/", "assets/tex_o/")) and not t.resource_path.contains("tex_o")):
						bad[t.resource_path] = true
		return bad.keys()
	ck.call("沒有改過設定時是厚塗寫實", Game.DEFAULTS.look == "oil")
	if OS.get_environment("LOOK") != "":      # 指定了畫風來跑，先換回厚塗再測
		Game.set_setting("look", "oil")
		await _moved(d)
	ck.call("一開始是厚塗寫實", SceneLook.oil() and mixed.call(true).is_empty(), mixed.call(true))
	w.enemies[0].hp *= 0.5
	w.enemies[0].pos += Vector2(1.5, 0)
	w.picked[Vector2(1, 2)] = 1
	var shot := func() -> Array:
		return [p.pos, p.y, p.hp, w.enemies.map(func(e): return [e, e.hp, e.pos]), w.buddies.map(func(b): return [b.me, b.me.pos]), w.folk.map(func(f): return [f, f.me.pos]), w.picked.duplicate(), w.quest._tent.at, w.quest.camp.duplicate(), w.land.id, w.land.haven(p.pos), w.land.posts()]
	for name in ["原本的像素", "厚塗寫實"]:
		var was: Array = shot.call()
		var land: Land = w.land
		main._open_menu("set")
		await _rest(d)
		var ok: bool = hit.call(name)
		await _moved(d)
		var now: Array = shot.call()
		ck.call("設定頁換成「%s」，地圖重蓋了，選單還開著" % name, ok and w.land != land and not is_instance_valid(land) and SceneLook.id == Game.settings.look and SceneLook.NAMES.any(func(e): return e[1] == name and e[0] == SceneLook.id) and main.menu.visible, [ok, SceneLook.id])
		ck.call("　場景的著色器與貼圖全部是「%s」" % name, mixed.call(SceneLook.oil()).is_empty(), mixed.call(SceneLook.oil()))
		var diff := []
		for i in now.size():
			if now[i] != was[i]:
				diff.append([i, was[i], now[i]])
		ck.call("　人、野獸、同伴、村民、營地、撿過的東西都沒有動到", diff.is_empty(), diff)
		ck.call("　村民與營地掛在新的地圖上，火堆照樣擋人", w.folk.all(func(f): return f.me.body.root.get_parent() == w.land) and w.quest._tent.get_parent() == w.land and w.land.collide(w.quest._tent.at + Vector2(0.1, 0), 0.35, Land.height(w.quest._tent.at.x, w.quest._tent.at.y))[1] != null)
		ck.call("　畫面沒有卡在全黑，人在外面就看得到外面", not main.view.is_dark() and w.land.visible and not w.cave.visible)
		main.menu.close()
	w.picked.erase(Vector2(1, 2))
	main._set_zone(true)
	Game.set_setting("look", "pixel")
	await _moved(d)
	ck.call("人在礦坑裡換，換完還是看得到礦坑、看不到外面", SceneLook.id == "pixel" and w.cave.visible and not w.land.visible)
	var kept: Array = (main.loader._keep + main.loader._look).map(func(r): return r.resource_path)
	var half := Preloader.new()      # 還沒讀完就換成像素的
	half._files = ["res://assets/tex/grass.res"] + Preloader.LOOK.map(func(q): return q + "/x.res")
	half.relook()
	ck.call("換成像素之後，厚塗的檔案都放掉、也不再讀", not kept.any(func(f): return f.get_base_dir() in Preloader.LOOK) and half._files.size() == 1, [kept.size(), half._files])
	half.free()
	main._set_zone(false)
	Game.settings.look = "不認得的畫風"
	Game.save_all()
	Game.load_all()
	await _moved(d)
	ck.call("存檔裡是不認得的畫風，就用厚塗寫實", SceneLook.id == "oil" and Game.settings.look == "oil", Game.settings.look)
	Game.set_setting("look", "pixel")
	await _moved(d)
	Game.load_all()
	ck.call("選的畫風存得起來", Game.settings.look == "pixel" and SceneLook.id == "pixel", Game.settings.look)
	Game.reset_settings()
	await _moved(d)
	ck.call("設定改回預設，畫風也回到厚塗寫實", SceneLook.id == "oil")

## 整座島撒點試著紮營：搭得下的地方，火堆和斜棚底下都要是平的、乾的；也要真的有搭不下的地方
static func bad_camps(w: GameWorld, ck: Callable) -> void:
	var bad := []
	var no := 0
	var yes := 0
	for i in range(-560, 560, 23):
		for j in range(-560, 560, 23):
			var p := Vector2(i, j)
			if w.land.deep(p.x, p.y):
				continue
			var c := Camp.find(w.land, p, 0.0)
			if c.is_empty():
				no += 1
				continue
			yes += 1
			var h := Land.height(c[0].x, c[0].y)
			for k in 12:
				var q: Vector2 = c[0] + Vector2(sin(c[1]), cos(c[1])) * 1.2 + Vector2.from_angle(k * TAU / 12.0) * 2.2
				var y := Land.height(q.x, q.y)
				if absf(y - h) > 0.8 or w.land._water(q.x, q.y) > y:
					bad.append([c[0], y - h])
					break
	ck.call("搭得下的地方都是平的、乾的", bad.is_empty() and yes > 200 and no > 200, [yes, no, bad.slice(0, 3)])

## 找一塊能紮營的野外平地，離 off 至少 60 公尺
static func _field(d, off: Vector2 = Vector2.INF) -> Vector2:
	var w: GameWorld = d.main.world
	for r: int in range(70, 200, 12):
		for i in 16:
			var q: Vector2 = w.land.places.home[1] + Vector2.from_angle(i * TAU / 16.0) * r
			if q.distance_to(off) > 60.0 and w.land.shore(q) > 8.0 and w.land.collide(q, 0.5, Land.height(q.x, q.y))[1] == null and not Camp.find(w.land, q, 0.0).is_empty() and w.nearest_enemy(q, 30.0) == null:
				return q
	return Vector2.ZERO

static func _cell(v: float) -> int:
	return floori(v / Atlas.CELL + Atlas.SIDE / 2.0)

static func _page(d, ck: Callable) -> void:
	var main = d.main
	main._open_menu("map")
	await _rest(d, 4)
	var pg = main.menu._body.get_child(main.menu._body.get_child_count() - 1)
	ck.call("打開地圖頁", pg is MapPage and main.menu.visible)
	if pg is MapPage:
		var v: MapView = pg.view
		var a := v.to_px(Vector2(-100, 0))
		var b := v.to_px(Vector2(100, 200))
		ck.call("上北下南、左西右東", a.x > b.x and a.y > b.y, [a, b])
		v.home()
		var mid := v.to_px(main.player.pos)
		ck.call("回到自己：自己在圖裡面", Rect2(Vector2.ZERO, v.size).has_point(mid), mid)
		v.zoom_by(8.0)
		v.center = Vector2(9999, -9999)
		v._clamp()
		ck.call("拖到邊邊就停住", v.to_px(v._land.chart_at.end).x <= 1.0 and v.to_px(v._land.chart_at.position).y >= v.size.y - 1.0, [v.to_px(v._land.chart_at.end), v.to_px(v._land.chart_at.position), v.size])
		var btns: Array = pg.find_children("*", "Button", true, false).filter(func(x): return x.text.begins_with("前往") or x.text == "在這裡")
		ck.call("清單只有發現過的驛站", btns.size() == main.player.profile.atlas.of("tsukika").post.size(), btns.size())
	main.menu.close()

static func _boat(d, ck: Callable) -> void:
	var main = d.main
	var w: GameWorld = main.world
	var q: Quest = w.quest
	var p: PlayerActor = main.player
	q.accept("bamboo")
	q.on_packed(p)
	var before := []
	for i in 2:
		_go(d, w.land.dock)
		ck.call("碼頭可以搭船" if w.land.id == "tsukika" else "驛車站可以回去", main._spot() == "boat")
		main._open_boat()
		await _rest(d)
		var t: float = w.time
		main._process(0.1)
		main._open_menu("bag")
		ck.call("選目的地的時候世界停著，選單也打不開", w.time == t and not main.menu.visible, [w.time - t, main.menu.visible])
		var here: String = w.land.id
		var b: Array = main.page.find_children("*", "Button", true, false).filter(func(x): return x.text.begins_with("前往"))
		b[0].pressed.emit()
		await _moved(d)
		await _rest(d)
		ck.call("到了%s，站在村裡，敵人與村民都換了" % w.land.id, w.land.id != here and Land.cur == w.land and Land.safe(p.pos) and w.folk.size() == w.land.folk.size() and w.enemies.size() >= w.land.foes().size() and w.get_children().filter(func(c): return c is Land).size() == 1, [w.land.id, w.folk.size(), w.enemies.size()])
		ck.call("同行的換成當地的人", w.buddies.size() == 1 and w.buddies[0].me.cid == w.partner(), w.buddies.size())
		ck.call("霧與看得多遠也換了", RenderingServer.global_shader_parameter_get("haze") == SceneLook.light("haze")[w.land.id] or DisplayServer.get_name() == "headless")
		ck.call("存檔記著在%s" % w.land.id, Game.quest_save.get("map", "") == w.land.id)
		if w.land.id == "hunt":
			ck.call("別張圖的委託留著，指引去搭車", q.contract == "bamboo" and q.elsewhere() and "月霞" in q.title() and Vector2(q.goal().x, q.goal().z).distance_to(w.land.dock) < 0.1, q.title())
			d._run(30)
			await _rest(d)
			before = _count()
	ck.call("回到月霞，委託接著做", q.contract == "bamboo" and not q.elsewhere() and "剝取" in q.title(), q.title())
	for i in 3:
		main._leave(main._sail.bind("hunt" if w.land.id == "tsukika" else "tsukika"))
		await _moved(d)
		d._run(30)
		await _rest(d)
	var now := _count()
	ck.call("來回搭船不會越積越多", range(3).all(func(i): return now[i] <= before[i] + 12), [before, now])
	q.abandon()
	# 主線在獵場村：人在月霞的時候，打到的、跟著的都不算
	if w.land.id == "tsukika":
		w.sail("hunt")
	q.accept("source")
	q.on_packed(p)
	ck.call("接主線，老獵人一起去", w.buddy_of("hunter") != null)
	w.sail("tsukika")
	w.add_buddy()
	ck.call("搭船去月霞，老獵人留在獵場村", w.buddy_of("hunter") == null)
	for e in w.enemies.filter(func(x): return x.kind == "boar").slice(0, 4):
		q.on_kill(e)
	ck.call("在月霞打野豬，不會推進獵場村的主線", q.stage == 0 and q.count == 0, [q.stage, q.count])
	q.abandon()
	q.accept("bamboo")
	q.contract = "boar"      # 獵場村的野豬委託，在月霞剝滿獠牙
	p.profile.bag.tusk = 3

	var said := []
	var hear := func(text, _t): said.append(text)
	w.message.connect(hear)
	q.on_carved("tusk")
	w.message.disconnect(hear)
	ck.call("東西夠了，提示要回獵場村交", said.size() == 1 and "獵場村" in said[0], said)
	p.profile.bag.tusk = 0
	q.abandon()

## 現在有幾個物件、幾個節點、幾個沒掛上的節點
static func _count() -> Array:
	return [Performance.OBJECT_COUNT, Performance.OBJECT_NODE_COUNT, Performance.OBJECT_ORPHAN_NODE_COUNT].map(func(k): return int(Performance.get_monitor(k)))

static func _old(d, ck: Callable) -> void:
	var main = d.main
	var w: GameWorld = main.world
	main._leave(main._sail.bind("tsukika"))
	await _moved(d)
	var post: Array = w.land.posts().filter(func(q): return q[0] == "salt")[0]
	_go(d, post[1] + Vector2(6.0, 4.0))
	d._run(30)
	var log_at := _find(w, "log", main.player.pos)
	_pick(d, log_at[0])
	_go(d, post[1] + Vector2(6.0, 4.0))
	main.player.hp = 7.0
	main.player.ult = 12.0
	d._run(30)
	var at: Vector2 = main.player.pos
	var fire: Vector2 = w.quest._tent.at
	var hp: float = main.player.hp
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Game.quest_save))
	main._start(true)      # 換到別張圖再接回來，才知道是存檔帶回去的
	await _rest(d)
	ck.call("多人連線在獵場村", w.land.id == "hunt")
	main._show_title()
	main._start(false, kept)
	await _rest(d)
	ck.call("接續冒險：回到離開時站的地方", w.land.id == "tsukika" and main.player.pos.distance_to(at) < 1.0 and w.buddies[0].me.pos.distance_to(at) < 8.0, [w.land.id, main.player.pos, at])
	ck.call("接續冒險：生命和大招照離開的時候，不會補滿", absf(main.player.hp - hp) < 3.0 and main.player.ult < 40.0, [hp, main.player.hp, main.player.ult])
	ck.call("接續冒險：撿過的倒木還是撿過", w.picked.get(log_at[0], 0) == 1, w.picked)
	ck.call("接續冒險：營地還在原地", is_instance_valid(w.quest._tent) and w.quest._tent.at.distance_to(fire) < 0.01)
	var old := {"contract": "boar", "stage": 0, "count": 1, "x": 2.0, "z": -30.0, "yaw": 0.0, "ready": true}
	main._start(false, old)
	await _rest(d)
	ck.call("0.23 的存檔沒寫地圖：在獵場村接著做", w.land.id == "hunt" and w.quest.contract == "boar" and main.player.pos.distance_to(Vector2(2, -30)) < 1.0 and not w.quest.elsewhere(), w.land.id)
	main._start(false, {"contract": "source", "stage": 2, "x": 174.0, "z": -19.0})      # 0.23 以前礦坑擺在 x=140
	await _rest(d)
	ck.call("0.23 的存檔停在礦坑裡：還在礦坑的同一個地方", w.land.id == "hunt" and main.player.pos.distance_to(Vector2(174.0 + Cave.DX, -19.0)) < 1.0 and Cave.X0 < main.player.pos.x and Game.in_cave, main.player.pos)
	main._start(false, {"map": "nowhere", "contract": "", "x": 3034.0, "z": -19.0})
	await _rest(d)
	ck.call("看不懂的地圖代號：從頭的那張圖的村裡開始", w.land.id == main.first_map and Land.safe(main.player.pos), [w.land.id, main.player.pos])
	main._start(false)
	await _rest(d)
	ck.call("新的旅程還沒出村，沒有東西好接續", Game.quest_save.is_empty(), Game.quest_save)
	var far := _field(d)
	_go(d, far)
	d._run(30)
	ck.call("還沒接委託就出門，也記得走到哪", Vector2(Game.quest_save.get("x", 0.0), Game.quest_save.get("z", 0.0)).distance_to(far) < 3.0, [far, Game.quest_save])

## 月霞的畫面：地圖頁、公告欄、搭船、碼頭、驛車站。用法：--dev=mapshots
## 站到 at、鏡頭朝 yaw，畫面馬上跟過去
static func _look(d, at: Vector2, yaw: float) -> void:
	var main = d.main
	_go(d, at)
	main.player.yaw = yaw
	main.cam.yaw = yaw
	main.cam.step(0.0, main.player, main.view.cam, 0.0, true)

static func shots(d) -> void:
	var main = d.main
	main.first_map = "tsukika"
	Game.reset_progress()
	main._start(false)
	var w: GameWorld = main.world
	var p: PlayerActor = main.player
	await d._wait(0.8)
	await d._save("m_start")
	w.quest.accept("letter")
	w.quest.on_packed(p)
	for f in w.land.posts().slice(0, 4):      # 走過幾個地方，地圖才看得到東西
		_go(d, f[1])
	var at: Vector2 = w.land.places.home[1]
	for i in 60:
		at = w.land.guide(at, w.land.who_at("船主")).move_toward(at, 30.0)
		p.profile.atlas.look("tsukika", at)
	for f in w.land.posts():
		_look(d, f[1], f[2] + PI)      # 站在站前回頭看，才看得到整座驛站
		await d._wait(0.4)
		await d._save("m_post_" + f[0])
	_go(d, w.land.posts()[1][1])
	main._open_menu("map")
	await d._wait(0.3)
	await d._save("m_map")
	main.menu._body.get_child(-1).view.home()
	await d._wait(0.2)
	await d._save("m_map2")
	main.menu.close()
	var q := _find(w, "log", w.land.start)
	_look(d, q[0] + Vector2(1.6, 0.0), -PI / 2.0)
	await d._wait(0.5)
	await d._save("m_wood")
	p.profile.bag.kit = 1
	_go(d, _field(d))
	main._open_menu("bag")
	main.menu.picked = "kit"
	main.menu._refresh()
	await d._wait(0.3)
	await d._save("m_kit")
	main.menu.close()
	w.quest.pitch()
	var face: float = w.quest.camp.yaw
	_look(d, w.quest._tent.at - Vector2(sin(face), cos(face)) * 0.4 + Vector2(cos(face), -sin(face)) * 2.7, face + 0.1)      # 站在火的旁邊，看得到斜棚
	await d._wait(0.8)
	await d._save("m_camp")
	_go(d, w.land.spot("board", w.land.start))
	main._open_board()
	await d._wait(0.3)
	await d._save("m_board")
	main.board_page._close()
	_go(d, w.land.dock)
	await d._wait(0.6)
	await d._save("m_dock")
	main._open_boat()
	await d._wait(0.3)
	await d._save("m_boat")
	main._clear_page()
	main._leave(main._sail.bind("hunt"))
	await _moved(d)
	await d._wait(1.0)
	await d._save("m_hunt")
	_look(d, w.land.dock + Vector2(0.4, 1.6), PI - 0.0)
	await d._wait(0.4)
	await d._save("m_wagon")
	main._open_menu("map")
	await d._wait(0.3)
	await d._save("m_hmap")
