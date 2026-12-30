extends RefCounted
## 打對身體（砍、刺、砸對軟、韌、硬）的規則。由 trial_driver.gd 的 --trial=match（也算在 cases 裡）呼叫，d 是那支驅動程式。

const WAYS := ["cut", "stab", "bash", ""]

static func run(d) -> void:
	var box: Dictionary = d.main.world.sandbox
	var was := box.duplicate()
	box.match = true
	box.even = true      # 不要亂數，才比得出倍率
	_ways(d)
	_table(d)
	_real(d)
	_drops(d)
	_pelts(d)
	_pace(d)
	box.clear()
	box.merge(was)
	print("打對身體：測完了")

## 每把武器的輕擊與招式是哪幾種
static func _ways(d) -> void:
	for q in [["dao", "砍"], ["sword", "砍"], ["greatsword", "砍"], ["spear", "刺、砍"], ["hammer", "砸"], ["dagger", "砍"], ["bow", "刺"], ["fist", "砸"], ["staff", "法術"], ["relic", "法術"]]:
		d.ok(Matchup.light(q[0]) == q[1], "%s 的輕擊寫成「%s」，應該是「%s」" % [q[0], Matchup.light(q[0]), q[1]])
	for q in [["dao", "iai", "砍"], ["dao", "d-scab", "砸"], ["sword", "s-thrust", "刺"], ["sword", "s-bash", "砸"], ["greatsword", "g-pierce", "刺"], ["greatsword", "g-crack", "砸"], ["hammer", "c-spike", "刺"], ["hammer", "c-crack", "砸"], ["hammer", "c-peck", "刺"], ["spear", "p-sweep", "砸"], ["spear", "p-brace", "刺"],
			["dagger", "k-throw", "刺"], ["bow", "b-three", "刺"], ["fist", "f-rush", "砸"], ["staff", "w-fire", "法術"], ["relic", "r-rock", "砸"], ["staff", "w-flood", "法術"], ["dao", "d-gut", "刺、砸"], ["ryohaku", "rift", "砍"]]:
		d.ok(Matchup.of_art(q[0], q[1]) == q[2], "%s %s 寫成「%s」，應該是「%s」" % [q[0], q[1], Matchup.of_art(q[0], q[1]), q[2]])
	# 每一招會傷人的都要寫得出是哪一種，技能頁才不會少一行。這四招學會時不傷人，強化或選了變化才會
	for t in Arts.ORDER + Arts.CAST:
		for id in Arts.W[t].arts:
			d.ok(Matchup.of_art(t, id) != "" or id in ["s-wall", "m-edge", "w-crust", "r-light"] or not _hurts(Arts.art(t, id)), "%s %s 會傷人，卻寫不出是砍、刺還是砸" % [t, id])
	# 每把武器都要有一種辦法對付硬的：不拿副手時的那一下是砸
	for w in Arts.ORDER:
		d.ok(Matchup.way(w, Hero.BUTT.get(w, Hero.BUTT.dao)) == "bash", "%s 的副手鍵不是砸" % w)
	# 左手的東西照那樣東西算，不管右手拿什麼
	d.ok(Matchup.way("staff", Hero.OFF.sword.seq[0]) == "cut" and Matchup.way("dao", Hero.OFF.dagger.seq[0].ev[0][2]) == "stab", "左手的劍與短劍算錯")

static func _hurts(v) -> bool:
	if v is Dictionary:
		return v.has("dmg") and v.dmg > 0 or v.keys().any(func(k): return not str(k).begins_with("x") and _hurts(v[k]))
	return v is Array and not (v.size() > 3 and v[3] is String and not v[3].begins_with("-")) and v.any(_hurts)

## 每種敵人的每一面、每一種打法的倍率。打對多五成，其他和關掉的時候一模一樣
static func _table(d) -> void:
	var w = d.main.world
	for q in [["wolf", "stalk", 1, "soft"], ["wolf", "stalk", -1, "soft"], ["bat", "stalk", 1, "soft"], ["boar", "stalk", 1, "hard"], ["boar", "stalk", -1, "tough"], ["boar", "charge", 1, "hard"],
			["bear", "walk", 1, ""], ["bear", "swipe", 1, ""], ["bear", "slam", 1, "soft"], ["bear", "tele", 1, "tough"], ["bear", "charge", 1, "tough"], ["bear", "slam", -1, "hard"], ["bear", "walk", -1, "hard"]]:
		var e = d.foe(q[0], 6.0)
		e.state = q[1]
		e.t = 0.3
		d.ok(e.flesh(q[2]) == q[3], "%s %s 的%s是「%s」，應該是「%s」" % [q[0], q[1], "正面" if q[2] > 0 else "背後", e.flesh(q[2]), q[3]])
		for how in WAYS:
			var hit := {"dmg": 1000.0, "dir": -e.facing() * q[2], "way": how, "skull": 1.0 if how == "bash" else 0.6}
			w.sandbox.match = false
			var plain: int = e.measure(hit)[0]
			w.sandbox.match = true
			var now: Array = e.measure(hit)
			var fit: bool = how != "" and Matchup.WEAK.get(q[3], "") == how
			var want := plain
			if fit:
				want = 1500 if q[0] == "bear" else roundi(maxf(plain, 1000.0) * 1.5)
			d.ok(now[0] == want, "%s %s %s 用%s打：%d，應該是 %d（原本 %d）" % [q[0], q[1], "正面" if q[2] > 0 else "背後", Matchup.WAY.get(how, "法術"), now[0], want, plain])
			d.ok((now[1] in Matchup.SAY.values()) == fit and (not fit or now[1] == Matchup.SAY[q[3]]), "%s %s 用%s打，跳的字是「%s」" % [q[0], q[1], how, now[1]])

## 真的揮下去：從按下攻擊到扣血，整條路都要帶著是砍是刺
static func _real(d) -> void:
	var p = d.main.player
	var w = d.main.world
	for q in [["dao", "wolf", 1, true], ["spear", "wolf", 1, false], ["spear", "boar", -1, true], ["dao", "boar", -1, false], ["fist", "boar", 1, true], ["sword", "boar", 1, false], ["bow", "boar", -1, true]]:
		var got := []
		for on in [false, true]:
			d.use(q[0], Growth.first(q[0]), 1)
			d.go()
			var e = d.foe(q[1], 6.0 if q[0] == "bow" else 1.5)
			e.max_hp = 9999.0
			e.hp = 9999.0
			w.sandbox.match = on
			for i in 90:      # 釘在原地，不然牠會走開
				e.pos = p.pos + p.dir * (6.0 if q[0] == "bow" else 1.5)
				e.yaw = p.yaw + (PI if q[2] > 0 else 0.0)
				e.set_state("roam")
				p.input.attack = i < 2 if q[0] != "bow" else i < 40
				d.tick()
				if e.hp < 9999.0:
					break
			p.input.attack = false
			got.append(9999.0 - e.hp)
		var k: float = got[1] / maxf(got[0], 1.0)
		d.ok(got[0] > 0.0 and absf(k - (1.5 if q[3] else 1.0)) < 0.06, "%s 打%s%s：%d → %d，%.2f 倍" % [q[0], "狼" if q[1] == "wolf" else "野豬", "正面" if q[2] > 0 else "背後", got[0], got[1], k])
	# 招式走另一條路算傷害，也要認得
	for q in [["sword", "s-bash", "boar", 1, true], ["sword", "s-thrust", "boar", -1, true], ["sword", "s-bash", "boar", -1, false], ["greatsword", "g-pierce", "boar", -1, true], ["spear", "p-sweep", "boar", 1, true], ["staff", "w-fire", "wolf", 1, false]]:
		var got := []
		for on in [false, true]:
			d.use(q[0], q[1], 1)
			d.go()
			var e = d.foe(q[2], 1.8)
			e.max_hp = 9999.0
			e.hp = 9999.0
			w.sandbox.match = on
			for i in 90:
				e.pos = p.pos + p.dir * 1.8
				e.yaw = p.yaw + (PI if q[3] > 0 else 0.0)
				e.set_state("roam")
				if i == 1:
					d.cast(q[1])
				d.tick()
				if e.hp < 9999.0:
					break
			got.append(9999.0 - e.hp)
			d.tick(60)
		var k: float = got[1] / maxf(got[0], 1.0)
		d.ok(got[0] > 0.0 and absf(k - (1.5 if q[4] else 1.0)) < 0.06, "%s 打%s%s：%d → %d，%.2f 倍" % [q[1], "狼" if q[2] == "wolf" else "野豬", "正面" if q[3] > 0 else "背後", got[0], got[1], k])
	w.sandbox.match = true

## 戰錘砸到的那一刻很短：畫面再慢也要打得到人（畫面幀數可以選 30，手機忙的時候更低）
static func _drops(d) -> void:
	var p = d.main.player
	var w = d.main.world
	for fps in [12, 20, 30, 45, 60, 120]:
		for q in ["light", "drop", "c-drop", "c-crack"]:
			d.use("hammer", q if q.begins_with("c-") else Growth.first("hammer"), 1)
			d.go()
			var e = d.foe("boar", 1.3)
			e.max_hp = 9999.0
			e.hp = 9999.0
			var first := 0.0      # 第一下打掉多少。跳劈、墜錘是錘子本身，震波另外算
			for i in fps * 3:
				e.pos = p.pos + p.dir * 1.3
				e.set_state("roam")
				if i == 1 and q.begins_with("c-"):
					d.cast(q)
				if q == "drop":
					p.input.jump = 0.2 if i == 1 else 0.0
					p.input.attack = i >= fps / 4 and i < fps / 4 + 2
				elif q == "light":
					p.input.attack = i < 2
				w._hold = 0.0
				w._slow = 0.0
				w.step(1.0 / fps)
				if first == 0.0 and e.hp < 9999.0:
					first = 9999.0 - e.hp
			p.input.attack = false
			var all: float = 9999.0 - e.hp
			d.ok(first > 0.0 and (q != "c-drop" or all > 150.0), "每秒 %d 格，戰錘的 %s 打野豬只扣 %d" % [fps, q, all])

## 皮完不完整看最後一下
static func _pelts(d) -> void:
	for q in [["boar", "stab", 0.9], ["boar", "bash", 0.9], ["boar", "cut", 0.7], ["boar", "burn", 0.4], ["boar", "", 0.7], ["wolf", "stab", 0.8], ["wolf", "cut", 0.6], ["wolf", "burn", 0.3]]:
		var e = d.foe(q[0], 6.0)
		e.take_hit({"dmg": 5000.0, "dir": e.facing(), "way": "" if q[1] == "burn" else q[1], "el": "fire" if q[1] == "burn" else ""})
		e.cuts = 0      # 試招場打死就不讓人剝
		d.ok(not e.alive() and e.next_cut()[1] == 1.0, "%s 的驗證部位不能剝壞" % q[0])
		e.cuts = 1
		d.ok(absf(e.next_cut()[1] - q[2]) < 0.001, "%s 被%s打死，皮完整的機會 %s，應該是 %s" % [q[0], q[1], e.next_cut()[1], q[2]])
	for q in [["y", 0.4], ["r", 0.7]]:      # 燒死、流血流死
		var e = d.foe("boar", 6.0)
		e.drain(5000, null, q[0])
		e.cuts = 1
		d.ok(absf(e.next_cut()[1] - q[1]) < 0.001, "慢慢扣血扣死的，皮完整的機會 %s，應該是 %s" % [e.next_cut()[1], q[1]])

## 練第二把武器，經驗兩倍
static func _pace(d) -> void:
	var g := Growth.new()
	g.of("dao").lv = 20
	g.of("spear").lv = 9
	g.of("bow").lv = 10
	d.ok(g.pace("dao") == 1 and g.pace("spear") == 2 and g.pace("bow") == 1, "經驗倍數不對：%d、%d、%d" % [g.pace("dao"), g.pace("spear"), g.pace("bow")])
	d.ok(Growth.new().pace() == 1, "只有一把武器時不該加倍")
