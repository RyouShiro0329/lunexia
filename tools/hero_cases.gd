extends RefCounted
## 選角色與各種族的規則：畫面挑得到、存得住、單人與多人各用誰、拿不了的武器、米諾陶斯的鐵山靠、每個角色拿每把武器都動得起來。
## 由 dev_driver.gd 的 --dev=heroes 呼叫，d 是那支驅動程式。有畫面時改成拍選角色的畫面與在場上的樣子（HERO=代號,代號 只拍幾個）。

const DT := 1.0 / 60.0

static func run(d) -> void:
	if DisplayServer.get_name() != "headless":
		await _pics(d)
		return
	var n := [0, 0]
	var ck := func(name: String, ok: bool, extra = "") -> void:
		n[0 if ok else 1] += 1
		print("  %s %s　%s" % ["通過" if ok else "失敗", name, extra])
	for k in Items.GEAR:
		Game.local_profile().bag[k] = 1
	var only := OS.get_environment("PART")      # 只跑其中一段：choose、arms、ram、moves、plain
	if only in ["", "choose"]:
		await _choose(d, ck)
	if only in ["", "arms"]:
		await _arms(d, ck)
	if only in ["", "ram"]:
		_ram(d, ck)
	if only in ["", "moves"]:
		_moves(d, ck)
	if only in ["", "plain"]:
		_plain(d, ck)
	print("RESULT 通過 %d 失敗 %d" % n)

static func _press(main, text: String) -> bool:
	var l: Array = main.page.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with(text) and not b.disabled and not b.is_queued_for_deletion())
	if l.is_empty():
		return false
	l[0].pressed.emit()
	return true

static func _choose(d, ck: Callable) -> void:
	var main = d.main
	var s: Dictionary = Game.settings
	s.hero = Heroes.FIRST
	s.picked = false
	Game.quest_save = {}
	main._show_title()
	while not main.prepared():      # 標題還在準備的時候沒有「開始冒險」，和玩家一樣等它出現
		await d.get_tree().process_frame
	ck.call("沒選過角色：按開始冒險先去選", _press(main, "開始冒險") and main.page_kind == "hero" and not main.playing)
	ck.call("單人不能選麥琪", not _press(main, Heroes.name_of("maggie")))
	var no: Array = []
	for id in Heroes.ORDER:
		if id != "maggie" and not (_press(main, Heroes.name_of(id)) and main.player.who == id and main.page_kind == "hero"):
			no.append(id)
	ck.call("每一位都按得到，營火旁馬上換人", no.is_empty(), no)
	_press(main, Heroes.name_of("K2"))
	ck.call("選好就用他開始", _press(main, "開始冒險") and main.playing and main.player.who == "K2" and main.touch.player == main.player and main.hud.player == main.player, main.player.who)
	ck.call("場上只有一個自己，同伴照樣跟著", main.world.players.filter(func(p): return p is Hero).size() == 1 and main.world.buddy_of("maggie") != null, main.world.players.map(func(p): return p.who))
	s.hero = Heroes.FIRST
	s.picked = false
	Game.load_all()
	ck.call("關掉再開還記得選了誰", s.hero == "K2" and s.picked, "%s %s" % [s.hero, s.picked])
	main._show_title()
	ck.call("回標題還是他", main.player.who == "K2" and main.page.find_children("*", "Button", true, false).any(func(b): return b.text == "角色：米諾陶斯男生"))
	ck.call("選過之後直接開始", _press(main, "開始冒險") and main.playing)
	# 委託進行到一半回標題換人，接著玩的是新的那一位，進度不變
	main.world.quest.accept("boar")
	main.world.quest.count = 2
	main.world.quest.save()
	main._show_title()
	var there: bool = _press(main, "角色：") and _press(main, Heroes.name_of("X3")) and _press(main, "選好了") and main.page_kind == "title"
	ck.call("委託途中換角色，接著玩進度還在", there and _press(main, "繼續冒險") and main.player.who == "X3" and main.world.quest.contract == "boar" and main.world.quest.count == 2, "%s %s %d" % [main.player.who, main.world.quest.contract, main.world.quest.count])
	Game.quest_save = {}
	main._show_title()
	_press(main, "角色：")
	main.go_back()
	ck.call("手機的返回鍵退回標題", main.page_kind == "title")
	# 只是點看看：拿著法杖去點獸人，按返回之後角色、武器、背包都跟原本一樣
	var pf: PlayerProfile = Game.local_profile()
	for way: String in ["返回", "手機的返回鍵"]:
		s.hero = Heroes.FIRST
		main._show_title()
		pf.equip("staff")
		pf.bag.erase("dao")
		var was := JSON.stringify(pf.to_dict())
		_press(main, "角色：")
		var seen: bool = _press(main, Heroes.name_of("Q2")) and main.player.who == "Q2" and main.player.weapon_id() != "staff"
		seen = _press(main, Heroes.name_of("K3")) and seen and main.player.who == "K3" and s.hero == Heroes.FIRST
		if way == "返回":
			_press(main, way)
		else:
			main.go_back()
		ck.call("點看看再按%s，角色、武器、背包都不變" % way, seen and s.hero == Heroes.FIRST and main.player.who == Heroes.FIRST and main.player.profile == pf and pf.weapon() == "staff" and JSON.stringify(pf.to_dict()) == was, "%s %s %s" % [s.hero, main.player.who, pf.weapon()])
		pf.bag.dao = 1
	# 多人：連線頁進去選，能選麥琪，選完回連線頁；單人就換回了白
	main._show_net()
	var net: bool = _press(main, "角色：") and _press(main, Heroes.name_of("maggie")) and main.player.who == "maggie" and _press(main, "選好了") and main.page_kind == "net"
	main._show_title()
	ck.call("多人能選麥琪，單人換回了白", net and s.hero == "maggie" and main.player.who == Heroes.FIRST, "%s %s" % [s.hero, main.player.who])
	s.hero = "沒有這個人"
	main._show_title()
	main._start(false)
	ck.call("存檔裡是不認得的角色就用了白", main.player.who == Heroes.FIRST)
	var way: Array = Heroes.ORDER.filter(func(id): return Heroes.at(Heroes.index(id)) != id or not Heroes.DEFS.has(id))
	ck.call("連線的編號換得回來，不認得的當了白", way.is_empty() and Heroes.DEFS.size() == Heroes.ORDER.size() and Heroes.at(99) == Heroes.FIRST and Heroes.at(-1) == Heroes.FIRST and Heroes.index("maggie") == 1, way)

static func _arms(d, ck: Callable) -> void:
	var main = d.main
	var pf: PlayerProfile = Game.local_profile()
	for k in Items.GEAR:
		pf.bag[k] = 1
	var no: Array = []
	for id in Heroes.ORDER:
		Game.settings.hero = Heroes.FIRST
		main._show_title()
		pf.equip("staff")
		var had := pf.weapon() == "staff"
		Game.settings.hero = id
		main._show_title()
		main._start(false)
		var ban: bool = Heroes.race(id).has("name")
		if not had or (pf.weapon() == "staff") == ban or pf.can_equip("staff") == ban or main.player.weapon_id() != pf.weapon():
			no.append([id, pf.weapon()])
		pf.equip("staff")
		if (pf.weapon() == "staff") == ban or pf.count("staff") != 1:
			no.append([id, "還是換得上去"])
		pf.equip("relic")
		if pf.weapon() != "relic":
			no.append([id, "拿不了魔導具"])
	ck.call("獸人拿不了法杖，自動換成別把，法杖還在；魔導具可以用", no.is_empty(), no)
	Game.settings.hero = "Q2"
	main._show_title()
	main._start(false)
	main._open_menu()
	main.menu._open_tab("weapon")
	await d.get_tree().process_frame
	var b: Array = main.menu.find_children("*", "Button", true, false).filter(func(x): return x.text.begins_with("法杖"))
	ck.call("武器頁寫明拿不了，按不下去", b.size() == 1 and b[0].disabled and b[0].text.contains("狼人拿不了"), b.map(func(x): return x.text))
	main.menu.close()
	# 操作說明照角色寫：米諾陶斯不會翻滾，也躲不掉攻擊
	var bad: Array = []
	for id in ["K2", "K3", "X2", Heroes.FIRST]:
		_stand(d, id, "dao")
		main._open_menu()
		main.menu._open_tab("set")
		var read := ""
		for on: bool in [false, true]:
			main.menu._show_keys(on)
			await d.get_tree().process_frame
			for x in main.menu.find_children("*", "Label", true, false) + main.menu.find_children("*", "Button", true, false):
				read += x.text
		main.menu._show_keys(false)
		main.menu.close()
		read += Heroes.teach(main.player.who, Coach.TIPS.guard[0])
		if read.contains("翻滾") == (id in ["K2", "K3"]) or read.contains("鐵山靠") != (id in ["K2", "K3"]) or not read.contains("橘色"):
			bad.append(id)
	ck.call("操作說明照角色寫，米諾陶斯看到的是鐵山靠", bad.is_empty(), bad)
	pf.bag.clear()
	pf.bag.staff = 1
	pf.play_as("Q2")
	ck.call("身上只有法杖的人換成獸人，會補一把打刀", pf.weapon() == "dao" and pf.owns("dao") and pf.owns("staff"), pf.bag)
	for k in Items.GEAR:
		pf.bag[k] = 1

## 換成這個人、拿這把武器，站在村外，附近沒有敵人
static func _stand(d, id: String, w: String) -> Hero:
	var main = d.main
	Game.settings.hero = id
	main._start(false)
	main.world.remove_buddies()
	main.world._clear_field()
	var p: Hero = main.player
	p.profile.equip(w)
	p.profile.attrs.vit = 0
	_rest(p)
	return p

static func _rest(p: Hero) -> void:
	p.input.move = Vector2.ZERO
	p.input.cam_yaw = PI
	p.inv = 0.0
	p.vel = Vector2.ZERO
	p.wounds.cure()
	p.hp = p.profile.max_hp()
	p.st = p.profile.max_st()
	p.pos = Vector2(Forest.path_x(-9.0), -9.0)      # 村外的路上，前面沒有東西擋著
	p.yaw = 0.0
	p.dir = Vector2(0, 1)
	p.warp()

static func _go(d, n: int) -> void:
	d._run(n, DT)

## 鐵山靠：沒有無敵、打不斷、受傷剩七成、把敵人撞開。別的種族照樣翻滾躲得掉
static func _ram(d, ck: Callable) -> void:
	var main = d.main
	for id in ["K2", "K3", "X2", Heroes.FIRST]:
		var ram: bool = id in ["K2", "K3"]
		var p := _stand(d, id, "dao")
		var foe = main.world.add_enemy(main.world.make_enemy("boar", p.pos + Vector2(40, 0), 0))
		var no: Array = []
		for lv in [1, 2, 3]:
			for when in [0.02, 0.1, 0.25, 0.4]:
				foe.pos = p.pos + Vector2(40, 0)
				var hit := {"dmg": 30.0, "dir": Vector2(1, 0), "src": foe, "lv": lv}
				_rest(p)
				p.take_hit(hit)
				var full: float = p.profile.max_hp() - p.hp
				_rest(p)
				p.input.move = Vector2(0, 1)
				p._roll(p.dir)
				while p.state == "roll" and p.t < when:
					_go(d, 1)
				var was: String = p.state
				var had: float = p.hp
				var r: String = p.take_hit(hit)
				var ok: bool
				if ram:
					ok = was == "roll" and r == "hit" and p.state == "roll" and absf((had - p.hp) - full * 0.7) < 0.02
				else:
					ok = was == "roll" and (r == "miss" and had == p.hp if when < 0.3 else r == "hit" and absf(had - p.hp - full) < 0.02)
				if not ok:
					no.append("%d 級 %.2f 秒 %s %s 扣 %.1f／%.1f" % [lv, when, was, r, had - p.hp, full])
				_rest(p)
		ck.call("%s 的%s" % [Heroes.name_of(id), "鐵山靠：躲不掉、打不斷、受傷剩七成" if ram else "翻滾：前段躲得掉"], no.is_empty(), "\n        ".join(no))
		if not ram:
			continue
		for kind in ["boar", "wolf", "bear"]:
			main.world._clear_field()
			_rest(p)
			var e = main.world.add_enemy(main.world.make_enemy(kind, p.pos, 0))
			e.pos = p.pos + p.dir * (1.8 + e.radius)
			var at: Vector2 = p.pos
			var hp0: float = e.hp
			var least: float = {"boar": 1.6, "wolf": 3.0, "bear": 0.7}[kind]      # 沒有撞開、只是被擠開的話，分別是 0.6、2.1、0.1 公尺
			var far0: float = (e.pos - at).length()
			p._roll(p.dir)
			for i in 50:
				if e.hp == hp0:      # 站著給他撞
					e.state = "idle"
					e.t = 0.0
				_go(d, 1)
				if OS.has_environment("SAY"): print(i, " ", p.state, " %.2f" % p.t, " ", p.pos, " ", e.pos, " y ", p.y, " ", e.y, " alive ", e.alive(), " hp ", e.hp, " ", main.world.enemies.size())
			var far: float = (e.pos - at).dot(p.dir) - far0
			ck.call("%s 撞%s：扣血、推開，不會穿過去" % [Heroes.name_of(id), {"boar": "野豬", "wolf": "狼", "bear": "巨熊"}[kind]], e.hp < hp0 and far > least and (e.pos - p.pos).dot(p.dir) > 0.0, "扣 %.1f，推開 %.2f 公尺" % [hp0 - e.hp, far])
			main.world._clear_field()

## 每個角色拿每一把武器：走、跑、連段、蓄力、格擋、閃避、跳、喝藥，都做得完，手腳沒有飛走
static func _moves(d, ck: Callable) -> void:
	var main = d.main
	for id in Heroes.ORDER:
		if Heroes.DEFS[id].get("multi", false):
			continue
		var no: Array = []
		for w in Items.GEAR:
			if not Arts.W.has(w) or not Heroes.can_hold(id, w):
				continue
			var p := _stand(d, id, w)
			p.profile.set_supplies({"arrow": 20, "tonic": 3})
			if p.weapon_id() != w:
				no.append(w + " 沒換上")
			var seen := {}
			for q in [["走", 30], ["跑", 60], ["停", 20], ["連段", 90], ["蓄力", 110], ["放開", 50], ["格擋", 30], ["閃避", 60], ["跳", 60], ["喝", 90]]:
				var inp: PlayerInput = p.input
				inp.move = {"走": Vector2(0, 0.4), "跑": Vector2(0, 1), "閃避": Vector2(0, 1)}.get(q[0], Vector2.ZERO)
				inp.block = q[0] == "格擋"
				if q[0] == "閃避":
					inp.roll = 0.1
				if q[0] == "跳":
					inp.jump = 0.1
				if q[0] == "喝":
					p.hp = 40.0
					inp.item = 0.1
				for i in q[1]:
					inp.attack = q[0] == "蓄力" or q[0] == "連段" and i % 20 < 4
					p.st = p.profile.max_st()
					_go(d, 1)
					seen[p.state] = true
					if p.state == "roll" and not p.kao() and p.t > PlayerActor.ROLL_T * 0.87 and p.body.legs.any(func(g): return absf(g.pitch) > 1.0):      # 滾完一圈要當成轉回原位，不然腳掌會倒著再翻一圈
						no.append("%s %s 第 %d 格，腳掌還在翻" % [w, q[0], i])
					for x in [p.body.hand[0], p.body.hand[1], p.body.head, p.body.legs[0].nf, p.body.legs[1].nf]:
						var far: float = (x.global_position - p.ground()).length()
						if not is_finite(far) or far > 3.6:
							no.append("%s %s 第 %d 格，離身體 %.1f 公尺" % [w, q[0], i, far])
							break
				inp.attack = false
				inp.block = false
			var need: Array = ["run", "roll", "air", "heal"] + (["draw"] if w == "bow" else ["atk", "ready", "block"])
			for k in need:
				if not seen.has(k):
					no.append("%s 沒有做到 %s" % [w, k])
		ck.call("%s 拿每把武器都動得起來" % Heroes.name_of(id), no.is_empty(), "\n        ".join(no.slice(0, 12)))

## 獸人用的東西不能套到方塊人身上：方塊人照樣眨眼、圍巾不會被當成尾巴甩；獸人沒有閉眼的臉，不能眨
static func _plain(d, ck: Callable) -> void:
	for id in Heroes.ORDER:
		var beast: bool = not Heroes.race(id).is_empty()
		var p := _stand(d, Heroes.FIRST, "dao")
		if id != Heroes.FIRST:
			d.main.world.remove_player(p)
			p = d.main.world.add_player(p.profile, p.input, id)
		p.input.move = Vector2(0, 1)
		var shut := 0
		var sway := 0.0
		var rest: Transform3D = p.body._reg.scarf.transform
		for i in 480:
			if i % 60 == 0:
				_rest(p)
				p.input.move = Vector2(0, 1)
			_go(d, 1)
			shut += int(p.body.eyec.visible)
			sway = maxf(sway, (p.body._reg.scarf.transform.basis.y - rest.basis.y).length())
		var ok: bool = (shut == 0 and sway > 0.05 if beast else shut > 5 and sway < 0.0001) and p.body.fit == beast
		ck.call("%s %s" % [Heroes.name_of(id), "眼睛一直張著，尾巴會動" if beast else "會眨眼，衣服沒有被當成尾巴"], ok, "閉眼 %d 格，擺動 %.2f" % [shut, sway])

static func _pics(d) -> void:
	var main = d.main
	var only := OS.get_environment("HERO")
	for id in Heroes.ORDER:
		if only != "" and not id in only.split(","):
			continue
		Game.settings.hero = id
		main._orbit = 0.0
		main._show_title()
		await d._wait(0.4)
		await d._save("title_" + id)
		main._show_heroes(main._show_title, main._show_title, "選好了", id == "maggie")
		await d._wait(0.4)
		await d._save("pick_" + id)
		main._start(false)
		await d._wait(1.2)
		await d._save("play_" + id)
