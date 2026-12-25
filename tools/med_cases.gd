extends RefCounted
## 受傷、補生命、處理傷口、合成的規則。由 trial_driver.gd 的 --trial=med（也算在 cases 裡）呼叫，d 是那支驅動程式。

static func run(d) -> void:
	_wounds(d)
	_effects(d)
	_time(d)
	_fresh(d)
	_drink(d)
	_tend(d)
	_craft(d)
	_money(d)
	_save(d)
	d.main.player.wounds.cure()
	d.main.world.sandbox.god = true
	print("醫療與合成：測完了")

## 回到沒受傷、會受傷的樣子，附近沒有敵人
static func _ready_(d) -> Hero:
	var p: Hero = d.main.player
	var w = d.main.world
	d.use("sword", Growth.first("sword"), 1)
	d.go()
	w.auto = false
	w.sandbox.god = false
	for e in w.enemies:
		e.root().queue_free()
	w.enemies.clear()
	p.profile.attrs.vit = 0
	p.wounds.cure()
	p.hp = p.top()
	p.st = p.profile.max_st()
	p.input.tend = false
	p.inv = 0.0
	w.stock(true)
	d.tick(2)
	return p

class Foe:      ## 只用來當作攻擊的來源
	var kind := "bear"
	var pos := Vector2.ZERO
	var y := 0.0
	func stagger() -> void: pass

static func _hit(p: Hero, who: String, how: String, dmg: float) -> String:
	var f := Foe.new()
	f.kind = who
	f.pos = p.pos + p.dir * 2.0
	p.inv = 0.0
	if p.state in ["hurt", "down"]:
		p.set_state("idle")
	return p.take_hit({"dmg": dmg, "dir": -p.dir, "src": f, "kind": how, "lv": 1})

static func _wounds(d) -> void:
	for q in [["wolf", "leap", 100, "bleed"], ["boar", "charge", 100, ""], ["boar", "charge", 40, "bone"], ["bear", "charge", 100, ""], ["bear", "swipe", 100, "bleed"], ["bear", "slam", 100, ""], ["bear", "slam", 40, "blunt"], ["bear", "drop", 40, "blunt"], ["bear", "spike", 100, "dust"], ["bat", "dive", 40, ""]]:
		var p := _ready_(d)
		p.hp = q[2]
		_hit(p, q[0], q[1], 5.0)
		var got: Array = p.wounds.all().keys()
		d.ok(got == ([] if q[3] == "" else [q[3]]), "生命 %d 時挨 %s 的 %s，受的傷是 %s" % [q[2], q[0], q[1], got])
	var p := _ready_(d)
	_hit(p, "wolf", "leap", 5.0)
	d.ok(p.wounds.lv("bleed") == 1 and absf(p.top() - 95.0) < 0.1, "滲血之後上限 %.0f" % p.top())
	_hit(p, "wolf", "leap", 5.0)
	d.ok(p.wounds.lv("bleed") == 2 and absf(p.top() - 85.0) < 0.1 and p.wounds.title("bleed") == "湧血", "湧血之後上限 %.0f" % p.top())
	d.ok(p.hp <= p.top(), "生命 %.0f 超過上限 %.0f" % [p.hp, p.top()])
	for k in Wounds.DEFS:
		p.wounds.worsen(k)
		p.wounds.worsen(k)
	d.ok(absf(p.top() - 60.0) < 0.1, "四種重傷最多吃四成，現在上限 %.0f" % p.top())
	# 格擋不會受傷，擋下的份全部緩得回來
	p = _ready_(d)
	p.input.block = true
	d.tick(20)
	d.ok(p.state == "block", "沒有擺出格擋（%s）" % p.state)
	var was := p.hp
	var r := _hit(p, "wolf", "leap", 20.0)
	p.input.block = false
	d.ok(r == "block" and p.wounds.all().is_empty() and was > p.hp and absf(p.wounds.fresh - (was - p.hp)) < 0.01, "格擋狼撲：%s、傷 %s、扣 %.1f、緩得回來 %.1f" % [r, p.wounds.all(), was - p.hp, p.wounds.fresh])
	# 倒下之後重來，傷都治好了
	p.wounds.worsen("bone")
	d.main.world.go("dummy")
	d.ok(p.wounds.all().is_empty() and p.hp == p.profile.max_hp(), "重來之後還有傷 %s" % p.wounds.all())

static func _effects(d) -> void:
	var p := _ready_(d)
	var roll := p.roll_cost()
	var run := p.run_speed()
	var rate := p.st_rate()
	p.wounds.worsen("bone")
	d.ok(absf(p.roll_cost() / roll - 1.25) < 0.001 and p.run_speed() == run, "骨裂：翻滾 ×%.2f、跑速 ×%.2f" % [p.roll_cost() / roll, p.run_speed() / run])
	p.wounds.worsen("bone")
	d.ok(absf(p.roll_cost() / roll - 1.5) < 0.001 and absf(p.run_speed() / run - 0.8) < 0.001, "斷骨：翻滾 ×%.2f、跑速 ×%.2f" % [p.roll_cost() / roll, p.run_speed() / run])
	p.wounds.treat("bone")
	d.ok(absf(p.roll_cost() / roll - 1.25) < 0.001 and absf(p.run_speed() / run - 0.9) < 0.001 and absf(p.top() - 90.0) < 0.1, "斷骨固定後：翻滾 ×%.2f、跑速 ×%.2f、上限 %.0f" % [p.roll_cost() / roll, p.run_speed() / run, p.top()])
	p.wounds.worsen("blunt")
	d.ok(absf(p.st_rate() / rate - 0.85) < 0.001, "悶痛：耐力恢復 ×%.2f" % (p.st_rate() / rate))
	p.wounds.worsen("blunt")
	d.ok(absf(p.st_rate() / rate - 0.7) < 0.001, "內出血：耐力恢復 ×%.2f" % (p.st_rate() / rate))
	p.wounds.rest()
	d.ok(p.wounds.held("blunt") and p.hp == p.top(), "坐營火之後內出血沒有穩住")
	p.wounds.worsen("dust")
	p.wounds.rest()
	d.ok(p.wounds.lv("dust") == 0, "坐營火之後輕傷沒有好")

static func _time(d) -> void:
	var p := _ready_(d)
	p.wounds.worsen("bleed")
	p.wounds.worsen("bone")
	d.tick(int(59.0 * 30))
	d.ok(p.wounds.lv("bleed") == 1, "滲血 59 秒就變重了")
	d.tick(60)
	d.ok(p.wounds.lv("bleed") == 2, "滲血 61 秒還沒變重")
	d.ok(p.wounds.lv("bone") == 1 and p.wounds.all().bone[2] < 1.0, "站著不動，骨裂也在惡化（%.1f 秒）" % p.wounds.all().bone[2])
	p.hp = 40.0
	d.tick(150)
	d.ok(absf(p.hp - 35.0) < 0.3, "湧血五秒，生命從 40 變成 %.1f" % p.hp)
	d.tick(30 * 30)
	d.ok(absf(p.hp - 20.0) < 0.3, "湧血會停在兩成，現在 %.1f" % p.hp)
	p.wounds.treat("bleed")
	d.tick(60)
	d.ok(p.wounds.held("bleed") and absf(p.hp - 20.0) < 0.3, "止血之後還在流，剩 %.1f" % p.hp)
	p.wounds.worsen("bleed")
	d.ok(not p.wounds.held("bleed") and p.wounds.lv("bleed") == 2, "穩住的傷再挨一下沒有裂開")
	# 頭目戰的時候不會惡化
	p = _ready_(d)
	p.wounds.worsen("dust")
	d.main.world.boss = Foe.new()
	for i in 90:
		p.wounds.step(1.0)
	d.ok(p.wounds.lv("dust") == 1, "頭目戰時塵屑還是結痂了")
	d.main.world.boss = null

static func _fresh(d) -> void:
	var p := _ready_(d)
	_hit(p, "boar", "charge", 30.0)
	d.ok(absf(p.hp - 70.0) < 0.1 and absf(p.wounds.fresh - 10.0) < 0.1, "扣 30 點之後緩得回來 %.1f" % p.wounds.fresh)
	d.tick(80)
	d.ok(absf(p.hp - 70.0) < 0.2, "還沒過三秒就開始緩了（%.1f）" % p.hp)
	d.tick(120)
	d.ok(absf(p.hp - 80.0) < 0.3, "緩完應該是 80，現在 %.1f" % p.hp)
	p.mend(0.5)
	d.ok(absf(p.hp - 80.0) < 0.3, "回血技能把老傷也補回來了（%.1f）" % p.hp)
	_hit(p, "boar", "charge", 30.0)
	p.mend(0.05)
	d.ok(absf(p.hp - 55.0) < 0.3, "回血技能應該收回 5 點，現在 %.1f" % p.hp)
	# 塵傷緩不回來
	p = _ready_(d)
	_hit(p, "bear", "spike", 30.0)
	d.tick(300)
	d.ok(absf(p.hp - 70.0) < 0.2, "塵屑還在，生命卻自己緩回來（%.1f）" % p.hp)
	# 隊友的旗子讓人早一點緩過來
	p = _ready_(d)
	_hit(p, "boar", "charge", 30.0)
	for i in 80:
		p.wounds.soothe = 0.3
		d.tick()
	d.ok(p.hp > 73.0, "站在旗下沒有早一點緩過來（%.1f）" % p.hp)

static func _drink(d) -> void:
	var p := _ready_(d)
	var pf := p.profile
	p.hp = 30.0
	p.wounds.fresh = 0.0
	var n := pf.count("tonic")
	var horn := pf.count("horn")
	p.input.item = 0.2
	d.tick(32)
	d.ok(absf(p.hp - 40.0) < 1.5 and pf.count("tonic") == n - 1 and pf.count("horn") == horn + 1, "喝完：生命 %.1f、剩 %d 份、角 %d 個" % [p.hp, pf.count("tonic"), pf.count("horn")])
	_hit(p, "bat", "dive", 6.0)
	p.wounds.fresh = 0.0
	d.tick(190)
	d.ok(absf(p.hp - 64.0) < 0.6 and p.hot <= 0.0, "挨一下 6 點，補完應該是 64，現在 %.1f" % p.hp)
	# 滿血不會浪費，沒喝完就翻滾也不會
	p.hp = p.top()
	n = pf.count("tonic")
	p.input.item = 0.2
	d.tick(40)
	d.ok(pf.count("tonic") == n, "滿血還是喝掉了")
	p.hp = 50.0
	p.input.item = 0.2
	d.tick(12)
	d.ok(p.state == "heal", "沒有開始喝（%s）" % p.state)
	p.input.roll = 0.2
	d.tick(30)
	d.ok(pf.count("tonic") == n and p.hot == 0.0, "翻滾取消了，蜜鹽角還是少一份")
	# 結痂只剩一半，補不過上限
	p = _ready_(d)
	p.wounds.worsen("dust")
	p.wounds.worsen("dust")
	p.hp = 30.0
	p.input.item = 0.2
	d.tick(240)
	d.ok(absf(p.hp - 50.0) < 0.6, "結痂時喝一份應該補到 50，現在 %.1f" % p.hp)
	p.hp = 80.0
	p.input.item = 0.2
	d.tick(240)
	d.ok(absf(p.hp - 85.0) < 0.2, "上限 85，補到了 %.1f" % p.hp)

static func _tend(d) -> void:
	var p := _ready_(d)
	var pf := p.profile
	pf.bag.merge({"moss": 1, "flask": 1, "splint": 0, "stick": 1, "bladder": 0}, true)
	for k in ["bone", "dust", "bleed", "bleed"]:
		p.wounds.worsen(k)
	p.input.tend = true
	d.tick(20)
	d.ok(p.state == "tend" and p.tending == ["bleed", "moss"], "應該先止血，卻在 %s %s" % [p.state, p.tending])
	p.input.tend = false
	d.tick(3)
	d.ok(p.state == "idle" and pf.count("moss") == 1 and p.wounds.lv("bleed") == 2 and not p.wounds.held("bleed"), "放開之後：%s、霜苔 %d" % [p.state, pf.count("moss")])
	p.input.tend = true
	d.tick(int(1.6 * 30) + 2)
	d.ok(p.wounds.held("bleed") and pf.count("moss") == 0, "按住一秒半，湧血沒有穩住")
	d.ok(p.state == "tend" and p.tending == ["dust", "flask"], "沒有接著沖塵：%s %s" % [p.state, p.tending])
	d.tick(int(3.0 * 30) + 3)
	d.ok(p.wounds.lv("dust") == 0 and pf.count("flask") == 0 and pf.count("bladder") == 1, "沖洗之後：塵傷 %d、囊 %d" % [p.wounds.lv("dust"), pf.count("bladder")])
	d.ok(p.state == "tend" and p.tending == ["bone", "stick"], "沒有鯨骨夾時，沒有改用樹枝夾：%s %s" % [p.state, p.tending])
	d.tick(int(6.0 * 30) + 3)
	d.ok(p.wounds.lv("bone") == 0 and pf.count("stick") == 0 and p.state == "idle", "固定之後：骨折 %d、%s" % [p.wounds.lv("bone"), p.state])
	d.tick(30)
	d.ok(p.state == "idle", "處理完還按著，一直重來（%s）" % p.state)
	# 缺東西的先跳過，做得到的先做；挨打會中斷，東西不會少
	p.input.tend = false
	p.wounds.cure()
	pf.bag.moss = 0
	pf.bag.flask = 1
	p.wounds.worsen("bleed")
	p.wounds.worsen("dust")
	d.ok(p.wounds.plan() == ["dust", "flask"], "沒有霜苔時應該先沖塵：%s" % [p.wounds.plan()])
	d.tick(2)
	p.input.tend = true
	d.tick(20)
	_hit(p, "bat", "dive", 5.0)
	d.tick(20)
	d.ok(pf.count("flask") == 1 and p.wounds.lv("dust") == 1, "處理到一半挨打，洗塵囊剩 %d" % pf.count("flask"))
	p.input.tend = false
	d.tick(30)

static func _craft(d) -> void:
	var all: Array = Craft.TRAITS.keys()
	var seen := {}
	var two: Array = []
	var ways := 0
	for a in all.size():
		for b in range(a, all.size()):
			for c in range(b, all.size() + 1):
				var mix: Array = [all[a], all[b]] + ([all[c]] if c < all.size() else [])
				var hit := Craft.RECIPES.keys().filter(func(id): return mix.size() == Craft.RECIPES[id].need.size() and not Craft._match(mix, Craft.RECIPES[id].need).has(-1))
				ways += 1
				if hit.size() > 1:
					two.append([mix, hit])
				if hit.size() == 1:
					seen[hit[0]] = true
				d.ok(Craft.check(mix).get("make", "") == (hit[0] if hit.size() > 0 else ""), "%s 的結果不對：%s" % [mix, Craft.check(mix)])
				d.ok(Craft.hint(mix) != "", "%s 沒有提示" % [mix])
	d.ok(two.is_empty(), "同樣的材料做得出兩種東西：%s" % [two])
	d.ok(seen.size() == Craft.RECIPES.size(), "有配方湊不出來：%s" % [Craft.RECIPES.keys().filter(func(k): return not seen.has(k))])
	for id in Craft.RECIPES:
		d.ok(Items.DEFS.has(id) and Craft.RECIPES[id].need.all(func(t): return Craft.LACK.has(t)), "%s 缺名稱或提示" % id)
	print("合成：%d 種放法" % ways)
	for q in [[["thong", "bog"], "moss"], [["salt", "horn", "berry"], "tonic"], [["honey", "salt", "horn"], "tonic"], [["pelt", "salt"], "thong"], [["bone", "thong", "bog"], "splint"], [["twig", "bog", "thong"], "stick"], [["bark", "tusk", "twig"], "arrow"], [["bladder", "salt"], "flask"]]:
		d.ok(Craft.check(q[0]).get("make", "") == q[1], "%s 應該做出 %s，卻是 %s" % [q[0], q[1], Craft.check(q[0])])
	for q in [[["bog"], "能綁", ""], [["bog", "thong", "salt"], "", "salt"], [["horn", "honey"], "鹹", ""], [["twig", "tusk"], "薄片", ""]]:
		var r := Craft.check(q[0])
		d.ok(r.get("lack", "") == q[1] and r.get("extra", "") == q[2], "%s 的提示不對：%s" % [q[0], r])
	var p := _ready_(d)
	var pf := p.profile
	pf.bag.merge({"bog": 3, "thong": 2, "moss": 0, "salt": 1, "hide": 1}, true)
	pf.notes.erase("thong")
	d.ok(pf.craft(["bog", "salt"]) == "" and pf.count("bog") == 3 and pf.count("salt") == 1, "做不出來卻扣了材料")
	d.ok(pf.craft(["thong", "bog"]) == "moss" and pf.count("moss") == 1 and pf.count("bog") == 2 and pf.count("thong") == 1 and pf.made.get("moss", 0) == 1, "做霜苔之後：%s" % [pf.bag])
	d.ok(pf.craft(["hide", "salt"]) == "thong" and pf.count("thong") == 5 and pf.notes.get("thong", []) == ["hide", "salt"], "做生皮條之後 %d 條、筆記 %s" % [pf.count("thong"), pf.notes.get("thong", [])])
	d.ok(pf.craft(["hide", "salt"]) == "", "材料用完了還做得出來")
	pf.bag.moss = Items.PACK.moss.max
	d.ok(pf.craft(["thong", "bog"]) == "", "超過最多能帶的數量還做得出來")
	d.ok(Craft.fill("tonic", ["horn", "honey", "salt"], {"horn": 1, "berry": 1, "salt": 1}) == ["horn", "berry", "salt"], "沒有蜂蜜時，筆記沒有改用雲莓")
	d.ok(Craft.fill("moss", ["bog", "thong"], {"bog": 1}).is_empty() and Craft.short("moss", {"bog": 1}) == "能綁", "少了生皮條卻還能放上去")
	# 合成頁：點材料、做一份、記進筆記
	pf.bag.merge({"bog": 3, "thong": 3, "bone": 1, "splint": 0}, true)
	pf.notes.erase("splint")
	var page := CraftPage.new()
	page.bench = CraftPage.clean()
	d.main.menu.add_child(page)
	page.setup(pf, 12, 600.0)
	for k in ["bone", "bone", "bog", "thong"]:      # 鯨骨片只有一片，第二次點不進去
		page._put(k)
	d.ok(page.bench.mix == ["bone", "bog", "thong"], "格子裡是 %s" % [page.bench.mix])
	page._start(1)
	page._process(1.0)
	d.ok(pf.count("splint") == 0, "還沒到兩秒就做好了")
	page._process(1.1)
	d.ok(pf.count("splint") == 1 and pf.notes.has("splint") and page.bench.mix == ["bog", "thong"], "做好之後：鯨骨夾 %d、格子 %s" % [pf.count("splint"), page.bench.mix])
	page.queue_free()

static func _money(d) -> void:
	var pf := PlayerProfile.hero()
	pf.bag.merge({"moss": 3, "arrow": 20}, true)
	d.ok(pf.pack_cost({"moss": 0, "arrow": 0}) == -38, "買來的沒有照原價退：%d" % pf.pack_cost({}))
	pf.made = {"moss": 2, "arrow": 20}
	d.ok(pf.pack_cost({"moss": 2, "arrow": 20}) == -6, "應該先退買來的：%d" % pf.pack_cost({"moss": 2, "arrow": 20}))
	d.ok(pf.pack_cost({}) == -(6 + 4 + 6), "自己做的應該退三分之一：%d" % pf.pack_cost({}))
	d.ok(pf.pack_cost({"moss": 5, "arrow": 20}) == 12, "加買兩份要 12，算成 %d" % pf.pack_cost({"moss": 5, "arrow": 20}))
	pf.set_supplies({"moss": 1, "arrow": 20})
	d.ok(pf.made.get("moss", 0) == 1, "退掉兩份之後，自己做的剩 %s" % [pf.made])
	pf.use("moss")
	d.ok(not pf.made.has("moss"), "用完了還記著")
	# 自己做的退掉不會比材料賺
	for q in [["moss", 13.0 / 4.0], ["flask", 1.0], ["splint", 5.0 + 13.0 / 4.0], ["tonic", 1.0], ["arrow", 8.0]]:
		var n: int = Craft.RECIPES[q[0]].n
		var one := PlayerProfile.hero()
		one.bag[q[0]] = n
		one.made = {q[0]: n}
		var back := -one.pack_cost({})
		var box: float = {"flask": 8.0, "tonic": 2.0}.get(q[0], 0.0)      # 囊和角跟著退掉，拿不回來
		d.ok(back <= q[1] + box, "自己做%s退掉賺 %.1f 銅" % [Items.name_of(q[0]), back - q[1] - box])

static func _save(d) -> void:
	var p := _ready_(d)
	var pf := p.profile
	p.wounds.worsen("bleed")
	p.wounds.worsen("bone")
	p.wounds.worsen("bone")
	p.wounds.treat("bone")
	pf.wounds.bleed[2] = 12.0
	pf.made = {"moss": 1}
	pf.notes.arrow = ["bark", "tusk", "twig"]
	var q := PlayerProfile.hero()
	q.from_dict(JSON.parse_string(JSON.stringify(pf.to_dict())))
	d.ok(q.wounds == {"bleed": [1, false, 12.0], "bone": [2, true, 0.0]}, "讀檔後的傷：%s" % [q.wounds])
	d.ok(q.made == {"moss": 1} and q.notes.get("arrow", []) == ["bark", "tusk", "twig"] and q.count("bog") == pf.count("bog"), "讀檔後：自製 %s、筆記 %s" % [q.made, q.notes])
	q = PlayerProfile.hero()      # 舊存檔：繃帶退錢，藥膏沒有賣價就不見了；壞掉的傷不要讀進來
	q.from_dict({"level": 3, "coin": 10, "bag": {"dao": 1, "bandage": 3, "salve": 1}, "wounds": {"bleed": "x", "nope": [1, false, 0.0], "dust": [7, false, 999.0]}, "notes": {"moss": ["bog"], "arrow": 3}, "made": {"moss": 5}, "growth": {}})
	d.ok(q.coin == 22 and q.count("bandage") == 0, "舊存檔的繃帶應該退 12 銅，現在 %d" % q.coin)
	d.ok(q.wounds == {"dust": [2, false, 90.0]} and q.notes.moss == ["bog", "thong"] and not q.notes.has("arrow") and q.made.is_empty(), "壞掉的存檔讀成 %s %s %s" % [q.wounds, q.notes, q.made])
	pf.notes.erase("arrow")
	pf.made.clear()
