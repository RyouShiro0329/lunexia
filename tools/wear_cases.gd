extends RefCounted
## 護具與負重的規則。由 trial_driver.gd 的 --trial=wear（也算在 cases 裡）呼叫，d 是那支驅動程式。

const WANT := {"": [1.0, 1.0, 1.0], "leather": [0.8, 1.0, 0.8], "mail": [0.67, 1.0, 0.67], "plate": [0.5, 0.5, 0.75]}      ## 砍、刺、砸各剩幾成
const WAYS := ["cut", "stab", "bash"]

static func run(d) -> void:
	var w = d.main.world
	var p = d.main.player
	var was: Dictionary = w.sandbox.duplicate()
	var bag: Dictionary = p.profile.bag.duplicate()
	var free: bool = p.profile.growth.free
	p.profile.growth.free = false      # 前面的測試學會的減傷不能算進來
	p.profile.growth.data.dao = Growth.fresh("dao")
	p.buffs.clear()
	w.sandbox.god = false
	for id in Wear.DEFS:
		if id != "":
			p.profile.bag[id] = 1
	_table(d)
	_blows(d, w)
	_hits(d, w, p)
	_load(d, p)
	_field(d, w, p)
	_saves(d)
	p.profile.put_on("")
	p.profile.bag = bag
	p.profile.growth.free = free
	w.sandbox.clear()
	w.sandbox.merge(was)
	print("護具：測完了")

static func _table(d) -> void:
	for id in WANT:
		for i in 3:
			d.ok(absf(Wear.mul(id, WAYS[i]) - WANT[id][i]) < 0.006, "%s 挨%s剩 %.2f，應該是 %.2f" % [Wear.name_of(id), Matchup.WAY[WAYS[i]], Wear.mul(id, WAYS[i]), WANT[id][i]])
		d.ok(UiTheme.tex(Wear.icon_of(id)) != null, "%s 沒有圖示" % Wear.name_of(id))
	d.ok(Wear.note("leather") == "傷害少 20%，怕刺（擋不住）" and Wear.note("plate") == "傷害少 50%，怕砸（只少 25%）" and Wear.note("") == "不擋傷害", "說明寫錯：%s／%s／%s" % [Wear.note("leather"), Wear.note("plate"), Wear.note("")])

## 每種敵人會傷人的每一招，都要分得出是砍、刺還是砸
static func _blows(d, w) -> void:
	for q in [["wolf", ["bite", "leap"]], ["boar", ["gore", "charge"]], ["bat", ["dive"]], ["bear", ["swipe", "slam", "charge"]]]:
		var e = d.foe(q[0], 6.0)
		for s in q[1]:
			e.state = s
			d.ok(Matchup.WAY.has(e.edge()), "%s 的 %s 沒有寫是砍、刺還是砸" % [q[0], s])
	for k in ["wave", "spike", "drop"]:
		d.ok(Matchup.WAY.has(Wear.way({"kind": k})), "機關 %s 沒有寫是砍、刺還是砸" % k)
	d.ok(Wear.way({"kind": "bite", "way": "bash"}) == "bash", "拿武器的敵人自己帶了哪一種，卻沒有照著算")
	w.enemies.clear()

## 真的讓敵人打一下，看扣多少
static func _hits(d, w, p) -> void:
	p.profile.equip("dao")
	var say := [""]
	var hear := func(_at, text, _kind): say[0] += text + " "
	w.float_text.connect(hear)
	for q in [["wolf", "bite", 0], ["boar", "gore", 1], ["boar", "charge", 2], ["bear", "swipe", 0], ["bear", "slam", 2]]:
		for id in WANT:
			var e = d.foe(q[0], 1.2)
			p.profile.put_on(id)
			p.wounds.cure()
			p.set_state("idle")
			p.inv = 0.0
			p.hp = p.profile.max_hp()
			e.pos = p.pos + p.facing() * 1.2
			e.yaw = p.yaw + PI
			e.state = q[1]
			say[0] = ""
			var before: float = p.hp
			var r: String = e.strike(20.0, 2.5, -1.0, 1)
			var want: float = 20.0 * WANT[id][q[2]]
			d.ok(r == "hit" and absf(before - p.hp - want) < 0.2, "穿%s挨 %s 的 %s：%s、扣 %.1f，應該扣 %.1f" % [Wear.name_of(id), q[0], q[1], r, before - p.hp, want])
			var hole: bool = id != "" and Matchup.WEAK[Wear.DEFS[id].flesh] == WAYS[q[2]]
			d.ok(("刺穿" in say[0] or "砸凹" in say[0]) == hole, "穿%s挨%s，頭上跳的是「%s」" % [Wear.name_of(id), Matchup.WAY[WAYS[q[2]]], say[0]])
	# 格擋漏進來的那一份也要經過護具
	var chip := {}
	for id in ["", "plate"]:
		var e = d.foe("boar", 1.2)
		p.profile.put_on(id)
		p.wounds.cure()
		p.set_state("block")
		p.block_t = 9.0
		p.st = p.profile.max_st()
		p.inv = 0.0
		p.hp = p.profile.max_hp()
		p.dir = p.facing()
		e.pos = p.pos + p.facing() * 1.2
		var was: float = p.hp
		var st: float = p.st
		var r: String = p.take_hit({"dmg": 20.0, "dir": -p.facing(), "lv": 1, "src": e, "kind": "gore"})
		chip[id] = [r, was - p.hp, st - p.st]
	d.ok(chip[""][0] == "block" and chip["plate"][0] == "block" and absf(chip["plate"][1] - chip[""][1] * 0.5) < 0.05 and chip[""][1] > 0.0 and is_equal_approx(chip[""][2], chip["plate"][2]), "格擋：沒穿 %s、鐵甲 %s" % [chip[""], chip["plate"]])
	p.set_state("idle")
	w.float_text.disconnect(hear)

## 重量、輕裝、鐵甲比較喘
static func _load(d, p) -> void:
	var pf = p.profile
	pf.put_on("")
	pf.equip("dao")
	pf.equip_off("")
	pf.set_supplies({"tonic": 3})
	d.ok(pf.weight() == 10 and pf.light() and pf.load_say() == "　輕裝", "打刀加三個蜜鹽角：%d%s" % [pf.weight(), pf.load_say()])
	var st: float = p.st_rate()
	var roll: float = p.roll_cost()
	pf.set_supplies({"tonic": 8})
	d.ok(pf.weight() == 20 and not pf.light() and pf.load_say() == "", "帶 20 還算輕裝：%d%s" % [pf.weight(), pf.load_say()])
	d.ok(absf(st / p.st_rate() - 1.1) < 0.001 and absf(roll / p.roll_cost() - 0.9) < 0.001, "輕裝的耐力恢復 %.2f 倍、翻滾 %.2f 倍" % [st / p.st_rate(), roll / p.roll_cost()])
	st = p.st_rate()
	roll = p.roll_cost()
	for q in [["leather", 5, 0.0], ["mail", 10, 0.1], ["plate", 16, 0.2]]:
		pf.put_on(q[0])
		d.ok(pf.weight() == 20 + q[1] and absf(p.st_rate() / st - 1.0 + q[2]) < 0.001 and absf(p.roll_cost() / roll - 1.0 - q[2]) < 0.001, "%s：重 %d、耐力恢復 %.2f 倍、翻滾 %.2f 倍" % [Wear.name_of(q[0]), pf.weight(), p.st_rate() / st, p.roll_cost() / roll])
	pf.set_supplies({"tonic": 0})
	d.ok(not pf.light(), "穿鐵甲還算輕裝：%d" % pf.weight())
	pf.put_on("leather")
	d.ok(pf.light() and pf.weight() == 9, "打刀加皮甲應該還是輕裝：%d" % pf.weight())
	pf.put_on("")

## 試招場那三個會打人的靶子：每個都打得到、只用自己的那一種，而且不會死
static func _field(d, w, p) -> void:
	w.sandbox.god = true
	w.go("wear")
	d.ok(not w.sandbox.god and w.enemies.size() == 3, "試護具的場地：不會受傷還開著，或靶子不是三個（%d）" % w.enemies.size())
	var said: Array = []
	var hear := func(_at, text, _kind): said.append(text)
	w.float_text.connect(hear)
	p.profile.put_on("plate")
	for i in 3:
		var e = w.enemies[i]
		said.clear()
		for k in 100:
			p.pos = e.pos + (w.center() - e.pos).normalized() * 1.4
			p.warp()
			d.tick(1)
		var want := "扣 %d（沒穿扣 %d）" % [roundi(e.HIT * Wear.mul("plate", e.how)), e.HIT]
		d.ok(p.profile.weight() == p.profile.gear_weight(), "試玩版用不完的箭也算進負重了：%d" % p.profile.weight())
		d.ok(said.has(want) and p.alive() and p.hp == p.top(), "%s：該跳「%s」，跳的是 %s" % [e.name, want, said])
	w.float_text.disconnect(hear)
	w.go("dummy")
	d.ok(w.sandbox.god, "離開試護具的場地，「不會受傷」沒有換回原本的設定")
	w.sandbox.god = false

## 存檔：穿什麼要記得；沒有的、不認得的一律當成冒險者服
static func _saves(d) -> void:
	var a := PlayerProfile.hero()
	a.coin = 500
	d.ok(a.buy("plate") and a.coin == 80 and a.owns("plate") and not a.buy("plate") and not a.buy("mail"), "買鐵甲：剩 %d" % a.coin)
	a.put_on("mail")
	d.ok(a.wear == "", "沒有的護具也穿得上")
	a.put_on("plate")
	var b := PlayerProfile.hero()
	b.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	d.ok(b.wear == "plate" and b.weight() == a.weight(), "存檔再讀回來，穿的是「%s」" % b.wear)
	for bad in ["mail", "dao", 3, null]:
		var s: Dictionary = a.to_dict().duplicate(true)
		s.wear = bad
		b = PlayerProfile.hero()
		b.from_dict(s)
		d.ok(b.wear == "", "存檔裡寫著穿 %s，讀出來是「%s」" % [bad, b.wear])
	var old: Dictionary = a.to_dict()
	old.erase("wear")
	b = PlayerProfile.hero()
	b.from_dict(old)
	d.ok(b.wear == "", "舊存檔沒有這一欄，讀出來是「%s」" % b.wear)
