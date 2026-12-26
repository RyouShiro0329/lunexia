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
	for q in [["wolf", "leap", 100, "bleed", 1], ["wolf", "leap", 40, "bleed", 2], ["boar", "charge", 100, "infect", 1], ["boar", "charge", 40, "bone", 2], ["bear", "charge", 100, "bone", 1], ["bear", "charge", 40, "bone", 2], ["bear", "swipe", 100, "bleed", 2], ["bear", "slam", 100, "blunt", 1], ["bear", "slam", 40, "blunt", 2], ["bear", "drop", 100, "head", 1], ["bear", "drop", 40, "head", 2], ["bear", "spike", 40, "infect", 1], ["bat", "dive", 100, "poison", 1], ["bat", "dive", 40, "poison", 2]]:
		var p := _ready_(d)
		p.hp = q[2]
		_hit(p, q[0], q[1], 5.0)
		d.ok(p.wounds.all().keys() == [q[3]] and p.wounds.lv(q[3]) == q[4], "生命 %d 時挨 %s 的 %s，受的傷是 %s" % [q[2], q[0], q[1], p.wounds.all()])
	# I 級只吃一點上限；一樣輕的再挨不會加重，重一點的才會；II 級再挨，快倒下時才變 III 級
	var p := _ready_(d)
	_hit(p, "wolf", "leap", 5.0)
	_hit(p, "wolf", "leap", 5.0)
	d.ok(p.wounds.lv("bleed") == 1 and absf(p.top() - 98.0) < 0.1 and p.wounds.title("bleed") == "出血 I", "被狼撲兩次之後 %s、上限 %.0f" % [p.wounds.all(), p.top()])
	_hit(p, "bear", "swipe", 5.0)
	_hit(p, "bear", "swipe", 5.0)
	d.ok(p.wounds.lv("bleed") == 2 and absf(p.top() - 95.0) < 0.1 and p.wounds.title("bleed") == "出血 II", "挨兩掌之後 %s、上限 %.0f" % [p.wounds.all(), p.top()])
	_hit(p, "wolf", "leap", 5.0)
	d.ok(p.wounds.lv("bleed") == 2, "出血 II 再挨一下輕的，變成 %d 級" % p.wounds.lv("bleed"))
	p.hp = 28.0
	_hit(p, "bear", "swipe", 5.0)
	d.ok(p.wounds.lv("bleed") == 3 and absf(p.top() - 85.0) < 0.1 and p.wounds.title("bleed") == "出血 III", "快倒下時再挨一掌：%s、上限 %.0f" % [p.wounds.all(), p.top()])
	p = _ready_(d)
	p.hp = 28.0
	_hit(p, "bear", "swipe", 5.0)
	d.ok(p.wounds.lv("bleed") == 2, "沒有傷的時候，挨一下就直接 III 級")
	for k in Wounds.DEFS:
		while p.wounds.lv(k) < Wounds.GRAVE:
			p.wounds.worsen(k)
	d.ok(absf(p.top() - 60.0) < 0.1, "全部 III 級最多吃四成，現在上限 %.0f" % p.top())
	d.ok(p.hp <= p.top(), "生命 %.0f 超過上限 %.0f" % [p.hp, p.top()])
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
	for q in [["骨折 I", 1.10, 1.0], ["骨折 II", 1.25, 1.0], ["骨折 III", 1.5, 0.8]]:
		p.wounds.worsen("bone")
		d.ok(p.wounds.title("bone") == q[0] and absf(p.roll_cost() / roll - q[1]) < 0.001 and absf(p.run_speed() / run - q[2]) < 0.001, "%s：翻滾 ×%.2f、跑速 ×%.2f" % [q[0], p.roll_cost() / roll, p.run_speed() / run])
	p.wounds.treat("bone")
	d.ok(absf(p.roll_cost() / roll - 1.25) < 0.001 and absf(p.run_speed() / run - 0.9) < 0.001 and absf(p.top() - 90.0) < 0.1, "骨折 III 固定後：翻滾 ×%.2f、跑速 ×%.2f、上限 %.0f" % [p.roll_cost() / roll, p.run_speed() / run, p.top()])
	for q in [["內出血 I", 0.95], ["內出血 II", 0.85], ["內出血 III", 0.70]]:
		p.wounds.worsen("blunt")
		d.ok(p.wounds.title("blunt") == q[0] and absf(p.st_rate() / rate - q[1]) < 0.001, "%s：耐力恢復 ×%.2f" % [q[0], p.st_rate() / rate])
	p.wounds.rest()
	d.ok(p.wounds.held("blunt") and p.hp == p.top(), "坐營火之後內出血沒有穩住")
	# 燒傷挨打多扣、凍傷用東西變慢、腦震盪精神回得慢
	p = _ready_(d)
	var use := p.use_t("moss")
	var mp := p.mp_rate()
	var took := func() -> float:
		p.hp = 80.0
		_hit(p, "wolf", "bite", 20.0)
		return 80.0 - p.hp
	var bare: float = took.call()
	for q in [[1.04, 1.2, 0.9], [1.08, 1.5, 0.7], [1.15, 2.0, 0.5]]:
		for k in ["burn", "frost", "head"]:
			p.wounds.worsen(k)
		var got: float = took.call()
		d.ok(absf(got / bare - q[0]) < 0.002 and absf(p.use_t("moss") / use - q[1]) < 0.001 and absf(p.mp_rate() / mp - q[2]) < 0.001, "%s、%s、%s：挨打 ×%.3f、用東西 ×%.2f、精神 ×%.2f" % [p.wounds.title("burn"), p.wounds.title("frost"), p.wounds.title("head"), got / bare, p.use_t("moss") / use, p.mp_rate() / mp])
	d.ok(p.wounds.stuck() in ["frost", "head"] and p.wounds.plan(true) == ["burn", "balm"], "凍傷和腦震盪沒有東西可以處理：%s、%s" % [p.wounds.stuck(), p.wounds.plan(true)])
	# 泡冷水：25 秒凍傷 I，60 秒凍傷 II；上岸就暖回來，不會再加重
	p = _ready_(d)
	p.wounds.soak(24.0, true)
	d.ok(p.wounds.all().is_empty(), "泡 24 秒就凍傷了：%s" % [p.wounds.all()])
	p.wounds.soak(2.0, true)
	d.ok(p.wounds.lv("frost") == 1, "泡 26 秒：%s" % [p.wounds.all()])
	p.wounds.soak(10.0, false)
	p.wounds.soak(24.0, true)
	d.ok(p.wounds.lv("frost") == 1 and absf(p.wounds.chill - 30.0) < 0.01, "上岸 10 秒再泡 24 秒：%s、累積 %.0f 秒" % [p.wounds.all(), p.wounds.chill])
	p.wounds.soak(40.0, true)
	d.ok(p.wounds.lv("frost") == 2, "泡滿一分鐘：%s" % [p.wounds.all()])
	p.hp = 10.0
	p.wounds.soak(200.0, true)
	d.ok(p.wounds.lv("frost") == 2, "一直泡著，凍傷自己變成 %d 級" % p.wounds.lv("frost"))
	# 踩進自己的火：燙兩下燒傷 I，六下燒傷 II
	p = _ready_(d)
	p.scald(1.0)
	d.ok(p.wounds.all().is_empty(), "燙一下就燒傷了")
	p.scald(1.0)
	d.ok(p.wounds.lv("burn") == 1, "燙兩下：%s" % [p.wounds.all()])
	for i in 4:
		p.scald(1.0)
	d.ok(p.wounds.lv("burn") == 2, "燙六下：%s" % [p.wounds.all()])
	for i in 9:
		p.scald(1.0)
	d.ok(p.wounds.lv("burn") == 2, "一直燙，燒傷自己變成 %d 級" % p.wounds.lv("burn"))
	p.wounds.worsen("infect")
	p.wounds.worsen("infect")
	p.wounds.rest()
	d.ok(p.wounds.lv("infect") == 0, "坐營火之後 II 級沒有好")

## 把傷口放到快要變的前一秒，再往後推 more 秒
static func _wait(p: Hero, k: String, more: float) -> void:
	p.wounds.all()[k][2] = p.wounds.all()[k][3] - 1.0
	p.wounds.age(more)

static func _time(d) -> void:
	var p := _ready_(d)
	for k in Wounds.DEFS:      # 十到十五分鐘才會變，每次不一樣長
		var many := {}
		for i in 40:
			p.wounds.cure()
			p.wounds.harm(k, Wounds.MID)
			many[p.wounds.all()[k][3]] = true
			d.ok(p.wounds.all()[k][3] >= 600.0 and p.wounds.all()[k][3] <= 900.0, "%s 過 %.0f 秒就會變" % [p.wounds.title(k), p.wounds.all()[k][3]])
		d.ok(many.size() > 20, "%s 每次都一樣久" % k)
		var early: String = p.wounds.feel(k)
		_wait(p, k, 0.5)
		d.ok(p.wounds.lv(k) == Wounds.MID and p.wounds.feel(k) != early, "%s 快變重了，看起來還是「%s」" % [k, p.wounds.feel(k)])
		p.wounds.age(1.0)
		d.ok(p.wounds.lv(k) == Wounds.GRAVE, "%s 放著沒有變 III 級" % k)
		p.wounds.age(2000.0)
		d.ok(p.wounds.lv(k) == Wounds.GRAVE and not p.wounds.held(k), "III 級自己變了：%s" % [p.wounds.all()])
		# I 級多半自己好；沒好的再拖一輪，只有感染和中毒會變 II 級
		var good := 0
		for i in 400:
			p.wounds.cure()
			p.wounds.harm(k, Wounds.SMALL)
			_wait(p, k, 2.0)
			good += int(p.wounds.lv(k) == 0)
			d.ok(p.wounds.lv(k) in ([0, 2] if Wounds.DEFS[k].has("turn") else [0, 1]), "%s 放著變成 %d 級" % [k, p.wounds.lv(k)])
		d.ok(absf(good / 400.0 - Wounds.DEFS[k].heal) < 0.09, "%s 自己好的有 %.0f%%" % [Wounds.DEFS[k].name, good / 4.0])
	# 出血 III 會一直流
	p = _ready_(d)
	p.wounds.put("bleed", Wounds.GRAVE)
	p.hp = 40.0
	d.tick(150)
	d.ok(absf(p.hp - 35.0) < 0.3, "出血 III 五秒，生命從 40 變成 %.1f" % p.hp)
	d.tick(30 * 30)
	d.ok(absf(p.hp - 20.0) < 0.3, "出血 III 會停在兩成，現在 %.1f" % p.hp)
	p.wounds.treat("bleed")
	d.tick(60)
	d.ok(p.wounds.held("bleed") and absf(p.hp - 20.0) < 0.3, "止血之後還在流，剩 %.1f" % p.hp)
	p.wounds.harm("bleed", Wounds.SMALL)
	d.ok(p.wounds.held("bleed"), "輕的一下把穩住的出血 III 弄裂了")
	p.wounds.harm("bleed", Wounds.MID)
	d.ok(not p.wounds.held("bleed") and p.wounds.lv("bleed") == Wounds.GRAVE, "穩住的傷再挨一下沒有裂開")
	# 中毒 II 慢慢扣到一半，III 扣到三成；解了毒就停
	p = _ready_(d)
	p.wounds.put("poison", Wounds.MID)
	p.hp = 60.0
	d.tick(300)
	d.ok(absf(p.hp - 55.0) < 0.3, "中毒 II 十秒，生命從 60 變成 %.1f" % p.hp)
	d.tick(30 * 30)
	d.ok(absf(p.hp - 50.0) < 0.3, "中毒 II 會停在一半，現在 %.1f" % p.hp)
	p.wounds.put("poison", Wounds.GRAVE)
	d.tick(30 * 30)
	d.ok(absf(p.hp - 30.0) < 0.3, "中毒 III 會停在三成，現在 %.1f" % p.hp)
	# 頭目戰的時候不會惡化
	p = _ready_(d)
	p.wounds.harm("infect", Wounds.MID)
	d.main.world.boss = Foe.new()
	for i in 90:
		p.wounds.step(20.0)
	d.ok(p.wounds.lv("infect") == Wounds.MID, "頭目戰時感染還是變重了")
	d.main.world.boss = null
	p.wounds.step(1000.0)
	d.ok(p.wounds.lv("infect") == Wounds.GRAVE, "頭目戰以後傷口沒有繼續變")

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
	# 感染 I 不影響，II 以後才緩不回來
	for n in [Wounds.SMALL, Wounds.MID]:
		p = _ready_(d)
		p.wounds.put("infect", n)
		_hit(p, "bear", "spike", 30.0)
		d.tick(300)
		d.ok(absf(p.hp - (78.0 if n == Wounds.SMALL else 65.0)) < 0.3 and absf(p.wounds.fresh - (0.0 if n == Wounds.SMALL else 10.0)) < 0.1, "%s：生命 %.1f、還沒緩回來的 %.1f" % [p.wounds.title("infect"), p.hp, p.wounds.fresh])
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
	_hit(p, "wolf", "bite", 6.0)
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
	# 感染 III 時只剩一半效果，補不過上限
	p = _ready_(d)
	p.wounds.put("infect", Wounds.GRAVE)
	p.hp = 30.0
	p.input.item = 0.2
	d.tick(240)
	d.ok(absf(p.hp - 50.0) < 0.6, "感染 III 時喝一份應該補到 50，現在 %.1f" % p.hp)
	p.hp = 80.0
	p.input.item = 0.2
	d.tick(240)
	d.ok(absf(p.hp - 85.0) < 0.2, "上限 85，補到了 %.1f" % p.hp)

static func _tend(d) -> void:
	var p := _ready_(d)
	var pf := p.profile
	pf.bag.merge({"moss": 1, "flask": 1, "splint": 0, "stick": 1, "bladder": 0}, true)
	for q in [["bone", 2], ["infect", 2], ["bleed", 3], ["blunt", 1]]:
		p.wounds.put(q[0], q[1])
	p.input.tend = true
	d.tick(20)
	d.ok(p.state == "tend" and p.tending == ["bleed", "moss"], "應該先止血，卻在 %s %s" % [p.state, p.tending])
	p.input.tend = false
	d.tick(3)
	d.ok(p.state == "idle" and pf.count("moss") == 1 and p.wounds.lv("bleed") == 3 and not p.wounds.held("bleed"), "放開之後：%s、霜苔 %d" % [p.state, pf.count("moss")])
	p.input.tend = true
	d.tick(int(1.6 * 30) + 2)
	d.ok(p.wounds.held("bleed") and pf.count("moss") == 0, "按住一秒半，出血 III 沒有穩住")
	d.ok(p.state == "tend" and p.tending == ["infect", "flask"], "沒有接著沖洗：%s %s" % [p.state, p.tending])
	d.tick(int(3.0 * 30) + 3)
	d.ok(p.wounds.lv("infect") == 0 and pf.count("flask") == 0 and pf.count("bladder") == 1, "沖洗之後：感染 %d、囊 %d" % [p.wounds.lv("infect"), pf.count("bladder")])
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
	p.wounds.put("bleed", Wounds.MID)
	p.wounds.put("infect", Wounds.MID)
	d.ok(p.wounds.plan() == ["infect", "flask"], "沒有霜苔時應該先沖洗：%s" % [p.wounds.plan()])
	d.tick(2)
	p.input.tend = true
	d.tick(20)
	_hit(p, "bat", "dive", 5.0)
	d.tick(20)
	d.ok(pf.count("flask") == 1 and p.wounds.lv("infect") == 2, "處理到一半挨打，洗塵囊剩 %d" % pf.count("flask"))
	p.input.tend = false
	d.tick(30)
	# 解毒喝炭水角，角會留下；燒傷敷長屋膏。先解毒再敷藥
	p.wounds.cure()
	pf.bag.merge({"char": 1, "balm": 1, "horn": 0}, true)
	p.wounds.put("burn", Wounds.MID)
	p.wounds.put("poison", Wounds.MID)
	p.wounds.put("head", Wounds.MID)
	p.hp = 40.0
	p.input.tend = true
	d.tick(20)
	d.ok(p.state == "tend" and p.tending == ["poison", "char"], "應該先解毒，卻在 %s %s" % [p.state, p.tending])
	d.tick(int(1.5 * 30) + 30 + int(2.5 * 30))
	d.ok(p.wounds.all().keys() == ["head"] and pf.count("char") == 0 and pf.count("balm") == 0 and pf.count("horn") == 1 and p.state == "idle", "解毒、敷藥之後：%s、角 %d、%s" % [p.wounds.all(), pf.count("horn"), p.state])
	p.input.tend = false
	d.tick(6)
	# I 級不會自動用掉物品，要放開再按一次才處理
	p.wounds.cure()
	pf.bag.merge({"moss": 2, "flask": 1}, true)
	p.wounds.put("bleed", Wounds.MID)
	p.wounds.put("infect", Wounds.SMALL)
	d.ok(p.wounds.plan(true) == ["bleed", "moss"], "出血 II 應該先處理：%s" % [p.wounds.plan(true)])
	p.input.tend = true
	d.tick(int(1.6 * 30) + 4)
	d.ok(p.wounds.lv("bleed") == 0 and p.state == "idle" and pf.count("flask") == 1, "出血 II 好了還按著，就接著洗感染 I（%s、洗塵囊 %d）" % [p.state, pf.count("flask")])
	d.ok(p.wounds.plan(true).is_empty() and p.wounds.plan() == ["infect", "flask"], "只剩 I 級時：%s %s" % [p.wounds.plan(true), p.wounds.plan()])
	p.input.tend = false
	d.tick(6)
	p.input.tend = true
	d.tick(int(3.1 * 30) + 4)
	d.ok(p.wounds.all().is_empty() and pf.count("flask") == 0, "再按一次，感染 I 沒有洗（%s）" % [p.wounds.all()])
	p.input.tend = false
	d.tick(6)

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
	for q in [[["thong", "bog"], "moss"], [["salt", "horn", "berry"], "tonic"], [["honey", "salt", "horn"], "tonic"], [["pelt", "salt"], "thong"], [["bone", "thong", "bog"], "splint"], [["twig", "bog", "thong"], "stick"], [["bark", "tusk", "twig"], "arrow"], [["bladder", "salt"], "flask"], [["horn", "twig", "bark"], "char"], [["resin", "bark", "thong"], "balm"], [["thong", "honey", "bark"], "balm"]]:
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
	for q in [["moss", 13.0 / 4.0], ["flask", 1.0], ["splint", 5.0 + 13.0 / 4.0], ["tonic", 1.0], ["arrow", 8.0], ["char", 0.0], ["balm", 13.0 / 4.0]]:
		var n: int = Craft.RECIPES[q[0]].n
		var one := PlayerProfile.hero()
		one.bag[q[0]] = n
		one.made = {q[0]: n}
		var back := -one.pack_cost({})
		var box: float = {"flask": 8.0, "tonic": 2.0, "char": 2.0}.get(q[0], 0.0)      # 囊和角跟著退掉，拿不回來
		d.ok(back <= q[1] + box, "自己做%s退掉賺 %.1f 銅" % [Items.name_of(q[0]), back - q[1] - box])

static func _save(d) -> void:
	var p := _ready_(d)
	var pf := p.profile
	p.wounds.put("bleed", Wounds.MID)
	p.wounds.put("bone", Wounds.GRAVE)
	p.wounds.treat("bone")
	pf.wounds.bleed = [2, false, 12.0, 650.0]
	pf.wounds.bone[3] = 800.0
	pf.made = {"moss": 1}
	pf.notes.arrow = ["bark", "tusk", "twig"]
	var q := PlayerProfile.hero()
	q.from_dict(JSON.parse_string(JSON.stringify(pf.to_dict())))
	d.ok(q.wounds == {"bleed": [2, false, 12.0, 650.0], "bone": [3, true, 0.0, 800.0]}, "讀檔後的傷：%s" % [q.wounds])
	d.ok(q.made == {"moss": 1} and q.notes.get("arrow", []) == ["bark", "tusk", "twig"] and q.count("bog") == pf.count("bog"), "讀檔後：自製 %s、筆記 %s" % [q.made, q.notes])
	q = PlayerProfile.hero()      # 舊存檔：繃帶退錢，藥膏沒有賣價就不見了；壞掉的傷不要讀進來
	q.from_dict({"level": 3, "coin": 10, "bag": {"dao": 1, "bandage": 3, "salve": 1}, "wounds": {"bleed": "x", "nope": [1, false, 0.0], "dust": [7, false, 999.0], "bone": [1, false, 30.0], "blunt": [1, true, 9999.0, 5.0]}, "notes": {"moss": ["bog"], "arrow": 3}, "made": {"moss": 5}, "growth": {}})
	d.ok(q.coin == 22 and q.count("bandage") == 0, "舊存檔的繃帶應該退 12 銅，現在 %d" % q.coin)
	d.ok(q.wounds.keys() == ["infect", "bone", "blunt"] and q.wounds.infect.slice(0, 3) == [3, false, 0.0] and q.wounds.bone.slice(0, 3) == [2, false, 0.0] and q.wounds.blunt == [1, false, 720.0, 720.0] and q.notes.moss == ["bog", "thong"] and not q.notes.has("arrow") and q.made.is_empty(), "壞掉的存檔讀成 %s %s %s" % [q.wounds, q.notes, q.made])
	pf.notes.erase("arrow")
	pf.made.clear()
