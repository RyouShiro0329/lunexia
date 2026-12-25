class_name Growth
## 每把武器的熟練度、職業、技能點與帶的招式。存在 PlayerProfile 裡，跟著角色走。
## 規則：熟練度每升一級給 1 點，只能點那把武器；15 級選職業；換職業只退回職業頁的點數，熟練度不變。

signal changed

var main := "dao"                ## 手上這一把（武器，或特殊角色的技能樹）
var second := ""                 ## 收在身上的另一把，空的是只帶一把
var known: Array = []            ## 已經得到的特殊角色技能樹（Arts.CAST）
var data := {}                   ## 武器 -> {lv, xp, job, got{id: 等級}, pick{二選一的 id: 選哪個}, slots[4], core, off, rev, set, sets}
var free := false                ## 試招場用：全部學會，等級隨便調（存在 stage）
var stage := {}
var _fx := {}                    ## 被動加總：鍵 -> {標籤: 數值}

const SETS := 3                  ## 每把武器存幾組配點
const SET := ["job", "got", "pick", "slots", "core", "off"]      ## 一組裡有什麼。熟練度三組共用，點數各算各的

func _init() -> void:
	refresh()

static func fresh(w: String) -> Dictionary:
	var a: String = first(w)
	var rev: int = Arts.W[w].get("rev", 0)      # 技能樹改版過幾次，讀舊存檔時要用
	if Arts.CAST.has(w):      # 特殊角色不用選職業，天生就會的一開始就在
		var l := gifts(w, 0)
		var o := {"lv": 1, "xp": 0, "job": 0, "got": {a: 1}, "pick": {}, "slots": [a, "", "", ""], "core": "", "off": "", "rev": rev, "set": 0, "sets": [{}, {}, {}]}
		for id in l:
			o.got[id] = 1
			if Arts.node(w, id).kind == "c":
				o.core = id
			else:
				o.slots[o.slots.find("")] = id
		return o
	return {"lv": 1, "xp": 0, "job": -1, "got": {a: 1}, "pick": {}, "slots": [a, "", "", ""], "core": "", "off": "dagger" if w == "dagger" else "", "rev": rev, "set": 0, "sets": [{}, {}, {}]}      # 短劍本來就是一對

## 剛拿到武器就會的那一招
static func first(w: String) -> String:
	return Arts.moves(w, -1)[0]

## 選了職業就送的招式，各 1 級：舊版的頁面是核心技能，新版是兩條路線的第一招
static func gifts(w: String, job: int) -> Array:
	return Arts.W[w].jobs[job].gifts if job >= 0 else []

static func gift(w: String, job: int) -> String:
	return gifts(w, job)[0]

## 送的那一級不算花掉的點數
func _given(w: String, id: String) -> int:
	return 1 if id == first(w) or id in gifts(w, of(w).job) else 0

## 這一格現在的位置與路線（法杖的兩種屬性，左右會對調）
func node(id: String, w: String = main) -> Dictionary:
	return Arts.node(w, id, of(w).job)

func of(w: String = main) -> Dictionary:
	if not data.has(w):
		data[w] = fresh(w)
	return data[w]

## 升到下一級要多少經驗
static func need(lv: int) -> int:
	return 30 + 12 * lv

## 用這把武器打倒敵人，回傳升了幾級
func gain(w: String, n: int) -> int:
	var d := of(w)
	var ups := 0
	d.xp += n
	while d.lv < Arts.MAX_LV and d.xp >= need(d.lv):
		d.xp -= need(d.lv)
		d.lv += 1
		ups += 1
	if d.lv >= Arts.MAX_LV:
		d.xp = 0
	if ups > 0:
		touch()
	return ups

func title(w: String = main) -> String:
	var d := of(w)
	var j := Arts.job_name(w, d.job)
	return j if j != "" else Arts.W[w].name

func lv(w: String = main) -> int:
	return Arts.MAX_LV if free else of(w).lv

func job(w: String = main) -> int:
	return of(w).job

func points(w: String = main) -> int:
	return of(w).lv - 1

func spent(w: String = main) -> int:
	var d := of(w)
	var n := 0
	for k in d.got:
		n += d.got[k] - _given(w, k)
	return n

## 這條路線投了幾點
func paid(side: int, w: String = main) -> int:
	var d := of(w)
	var n := 0
	for k in d.got:
		if node(k, w).side == side:
			n += d.got[k] - _given(w, k)
	return n

func left(w: String = main) -> int:
	return points(w) - spent(w)

func in_tree(id: String) -> bool:
	var n := node(id)
	return not n.is_empty() and (n.job == -1 or n.job == job())

func level(id: String) -> int:
	if not in_tree(id):
		return 0
	return clampi(stage.get(id, top(id)), 0, top(id)) if free else of().got.get(id, 0)

func top(id: String) -> int:
	return node(id).top

## 這一招有沒有被改過：進階是幾級，核心覺醒是 1，二選一是 1 或 2（選了前面還是後面那個），切回原本的打法、或原本那一招還沒練到 SPLIT 級是 0
func extra(id: String) -> int:
	for k in Arts.W[main].order:
		var n: Dictionary = Arts.W[main].nodes[k]
		if n.of == id and level(k) > 0:
			if n.kind in ["x", "e"]:
				return level(k)
			return picked(k) + 1 if level(id) >= Arts.SPLIT else 0
	return 0

## 二選一選了哪個：0 或 1，-1 是切回原本的打法
func picked(id: String) -> int:
	return of().pick.get(id, 0)

func choose_alt(id: String, k: int) -> void:
	of().pick[id] = clampi(k, -1, 1)
	touch()

## 現在為什麼不能點，空的是可以點
func why(id: String) -> String:
	var n := node(id)
	if n.job >= 0 and n.job != job():
		return "先選這個職業" if job() < 0 else "這是別的職業的技能"
	if level(id) >= top(id):
		return "已經點滿"
	if lv() < n.gate:
		return "熟練度 %d 開放" % n.gate
	if left() <= 0:
		return "沒有技能點了"
	return "" if level(id) > 0 else lack(id)

## 還缺什麼才能學，空的是都有了
func lack(id: String, w: String = main) -> String:
	var n := node(id, w)
	var got: Dictionary = of(w).got
	if n.kind == "s" and got.get(n.of, 0) < Arts.SPLIT:
		return "「%s」要練到 %d 級" % [Arts.name_of(w, n.of), Arts.SPLIT]
	if n.kind == "x" and not got.has(n.of):
		return "要先學「%s」" % Arts.name_of(w, n.of)
	if n.has("grid"):      # 每一格都要練到 LINK 級，只有 1 級的學會就好
		for k in n.pre:
			var up: int = mini(n.need, node(k, w).top)
			if got.get(k, 0) < up:
				return "要先學「%s」" % Arts.name_of(w, k) if up <= 1 else "「%s」要練到 %d 級" % [Arts.name_of(w, k), up]
	elif not n.pre.is_empty() and not n.pre.any(func(k): return got.get(k, 0) >= n.need):
		return "要先學「%s」" % "」或「".join(n.pre.map(func(k): return Arts.name_of(w, k)))
	if n.kind == "e":
		var more: int = Arts.ESSENCE - (paid(n.side, w) - got.get(id, 0))
		if more > 0:
			return "「%s」還要再投 %d 點" % [Arts.W[w].jobs[n.job].paths[n.side][0], more]
	return ""

func learn(id: String, n: int = 1) -> void:
	for i in n:
		if why(id) == "":
			_add(id)
	touch()

func _add(id: String) -> void:
	var d := of()
	d.got[id] = d.got.get(id, 0) + 1
	if d.got[id] == 1:
		_fill(id)

## 剛學會就自動放進空格
func _fill(id: String) -> void:
	var k: String = node(id).kind
	if not fits(id):
		return
	if k == "c" and of().core == "":
		of().core = id
	elif k == "a" and slots().has("") and not slots().has(id):
		slots()[slots().find("")] = id

## 選職業或換職業：退回原本職業頁的點數，送新職業的招式。法杖兩邊都有的那種屬性不用退
func choose(j: int) -> void:
	var d := of()
	if j == d.job or not free and d.lv < Arts.GATE[1]:
		return
	for id in _lost(j):
		d.got.erase(id)
	d.job = j
	d.core = ""
	tidy()      # 先把原本職業的招從格子裡拿掉，新的才放得進去
	for id in gifts(main, j):
		d.got[id] = maxi(1, d.got.get(id, 0))
		if node(id).kind == "c":
			d.core = id
		else:
			_fill(id)
	touch()

## 換成職業 j 的話，學過的哪些要退掉
func _lost(j: int) -> Array:
	var stay := Arts.page(main, j)
	return of().got.keys().filter(func(id): return node(id).job >= 0 and not stay.has(id))

# ---------- 三組配點 ----------
static func _pack(d: Dictionary) -> Dictionary:
	var o := {}
	for k in SET:
		o[k] = d[k]
	return o

## 換成第 k 組。還沒用過的那組從頭配：職業和副手照現在的，點數全部還沒花
func use_set(k: int) -> void:
	var d := of()
	if k == d.set or k < 0 or k >= SETS:
		return
	var o: Dictionary = d.sets[k]
	d.sets[d.set] = _pack(d)
	d.sets[k] = {}      # 正在用的那組直接記在外面，不重複存
	d.set = k
	var fill: int = d.job if o.is_empty() else -1
	if o.is_empty():
		o = _pack(fresh(main))
		o.off = d.off
	d.merge(o, true)
	if fill >= 0:
		choose(fill)      # 送的招式一起放好
	touch()

## 第 k 組是什麼職業，空的是還沒用過
func set_title(k: int) -> String:
	var d := of()
	var o: Dictionary = d if k == d.set else d.sets[k]
	if o.is_empty():
		return ""
	return Arts.job_name(main, o.job) if o.job >= 0 and Arts.job_name(main, o.job) != "" else Arts.W[main].name

## 收回一頁的點數：job_page 是職業頁，否則是通用頁。送的那幾招留 1 級；條件沒了的也一起退
func wipe_page(job_page: bool) -> void:
	var d := of()
	for id in d.got.keys():
		if (node(id).job >= 0) == job_page:
			d.got.erase(id)
	for id in [first(main)] + gifts(main, d.job):
		d.got[id] = maxi(1, d.got.get(id, 0))
	_prune(main)
	touch()

## 條件不再成立的格子退掉，退到沒有東西可退為止（一格退了，靠它的也站不住）
func _prune(w: String) -> void:
	var d := of(w)
	var again := true
	while again:
		again = false
		for id in d.got.keys():
			if _given(w, id) == 0 and (d.lv < node(id, w).gate or lack(id, w) != ""):
				d.got.erase(id)
				again = true

## 職業頁花了幾點。給了 j 就是換成那個職業時會退幾點
func spent_on_job(j: int = -1) -> int:
	var d := of()
	var n := 0
	for id in _lost(j) if j >= 0 else d.got.keys().filter(func(k): return node(k).job >= 0):
		n += d.got[id] - _given(main, id)
	return n

## 照一條路線把點數配完：先把整條走通，再練滿，剩下的給通用頁；四格與核心也換成這條路線的。試玩版的一鍵配點用
func plan(side: int) -> void:
	var mine := Arts.page(main, job()).filter(func(id): return node(id).side == side)
	var base := Arts.page(main, -1)
	var moves: Array = []      # 通用頁第二排的動作，連同它們的前置：便宜又常用，先拿
	for id in base:
		if node(id).kind == "b" and node(id).row == 1:
			moves += node(id).pre + [id]
	wipe_page(true)
	wipe_page(false)
	var first := mine.filter(func(id): return node(id).kind == "a").slice(0, 1)      # 核心要先開這一招的變化
	for q in [[mine, 3], [first, Arts.SPLIT], [mine, 3], [moves, 3], [mine, 5], [mine, 10], [mine, 15], [base, 3], [base, 5], [base, 10]]:
		var moved := true
		while moved:
			moved = false
			for id in q[0]:
				while level(id) < mini(q[1], top(id)) and why(id) == "":
					_add(id)      # 全部配完才重算一次，手機才不會頓
					moved = true
	var d := of()
	var l: Array = (mine + base).filter(func(id): return node(id).kind == "a" and level(id) > 0)
	for i in 4:
		d.slots[i] = l[i] if i < l.size() else ""
	for id in mine:
		if node(id).kind == "c" and level(id) > 0:
			d.core = id
	touch()

## 連線時別人的角色：只要知道拿什麼、是什麼職業，數值由他自己算
func puppet(w: String, o: String, j: int, other: String = "", other_off: String = "") -> void:
	main = w
	second = other
	if other != "":
		of(other).off = other_off
	of().off = o
	of().job = clampi(j, -1, Arts.W[w].jobs.size() - 1)
	touch()

# ---------- 帶哪幾招 ----------
func slots() -> Array:
	return of().slots

func core() -> String:
	return of().core

func off() -> String:
	return of().off

## 得到一棵特殊角色的技能樹：得到那個角色，或拜他為師
func teach(w: String) -> void:
	if Arts.CAST.has(w) and not known.has(w):
		known.append(w)
		touch()

## 換手上這一把。挑到收著的那把（或同一種武器）就是兩把對調，不會兩手拿同一把
func pick(w: String) -> void:
	if second != "" and w != main and Arts.base(w) == Arts.base(second):
		second = main if Arts.base(main) != Arts.base(w) else ""
	main = w
	touch()

## 換收著的那一把。空的是不帶；跟手上同一種的不行
func pair(w: String) -> bool:
	if w != "" and Arts.base(w) == Arts.base(main):
		return false
	second = w
	touch()
	return true

## 兩把對調。各自的職業、點數、四招、核心、副手都是自己的
func swap() -> void:
	if second != "":
		var w := main
		main = second
		second = w
		touch()

## 雙手武器沒有副手
func set_off(id: String) -> void:
	of().off = id if not Weapons.DEFS[Arts.base(main)].get("two_hand", false) else ""
	touch()

func put(i: int, id: String) -> void:
	var l := slots()
	var j := l.find(id)
	if j >= 0:
		l[j] = l[i]
	l[i] = id
	touch()

func set_core(id: String) -> void:
	of().core = id
	touch()

## 現在不能用的原因，空的是可以用
func misfit(id: String) -> String:
	return clash(id) if Arts.has_art(main, id) and level(id) > 0 else "還沒學會"

## 副手和這一招合不來的原因，空的是合得來
func clash(id: String) -> String:
	var a := Arts.art(main, id)
	if a.get("need", "") == "shield" and off() != "shield":
		return "要在副手拿盾"
	if a.get("tag", []).has("iai") and off() == "shield":
		return "拿著盾就扶不了刀鞘，不能拔刀"
	return ""

func fits(id: String) -> bool:
	return id != "" and misfit(id) == ""

## 沒學會的招從格子裡拿掉，空格自動補上會的。只是副手合不來的留著，換回副手就能用
func tidy() -> void:
	var d := of()
	if free and d.job < 0:
		d.job = 0
	for i in 4:
		if level(d.slots[i]) <= 0 or node(d.slots[i]).kind != "a":
			d.slots[i] = ""
	if level(d.core) <= 0 or node(d.core).kind != "c":
		d.core = ""
	var l: Array = Arts.moves(main, d.job) + Arts.moves(main, -1) if d.job >= 0 else Arts.moves(main, -1)
	for id in l:
		var c: bool = node(id).kind == "c"
		if not fits(id):
			continue
		if c and d.core == "":
			d.core = id
		elif not c and free and d.slots.has("") and not d.slots.has(id):
			d.slots[d.slots.find("")] = id

# ---------- 被動 ----------
func refresh() -> void:
	tidy()
	_fx.clear()
	for id in Arts.W[main].order:
		var n: Dictionary = Arts.W[main].nodes[id]
		var k := level(id)
		if k <= 0:
			continue
		_give(n.fx, k)
		if n.has("full") and k >= n.top:
			_give(n.full.fx, 1)

func _give(l: Array, k: int) -> void:
	for f in l:
		if not _fx.has(f[0]):
			_fx[f[0]] = {}
		_fx[f[0]][f[1]] = _fx[f[0]].get(f[1], 0.0) + float(f[2]) * k

func touch() -> void:
	refresh()
	changed.emit()

## 這種效果現在有哪些標籤
func tags(key: String) -> Array:
	return _fx[key].keys() if _fx.has(key) else []

func sum(key: String, tag: String = "") -> float:
	return _fx[key].get(tag, 0.0) if _fx.has(key) else 0.0

## 招式的標籤全部算進來
func sums(key: String, tags: Array) -> float:
	var v := sum(key)
	for t in tags:
		v += sum(key, t)
	return v

# ---------- 存檔 ----------
func to_dict() -> Dictionary:
	var d := {"main": main, "second": second, "data": data, "known": known}
	if free:      # 只有試招場會用到
		d.stage = stage
	return d

## 讀一組配點：看不懂的丟掉，條件對不上的退點。old 是技能樹改版之前存的
func _read(w: String, s: Dictionary, k: int, old: bool) -> Dictionary:
	var o := fresh(w)
	o.lv = k
	var j := Saved.num(s, "job", -1)
	if old and j >= 0:      # 舊的職業編號換成新的，收起來的要重選
		j = Arts.W[w].was[mini(j, Arts.W[w].was.size() - 1)]
	o.job = clampi(j, 0 if Arts.CAST.has(w) else -1, Arts.W[w].jobs.size() - 1)
	var left_hand := Saved.text(s, "off")
	o.off = left_hand if Arts.OFFS.has(left_hand) and not Weapons.DEFS[Arts.base(w)].get("two_hand", false) else ""
	var got := Saved.map(s, "got")
	for id in got:
		var n := Arts.node(w, id, o.job)
		if not n.is_empty() and (n.job == -1 or n.job == o.job):
			o.got[id] = clampi(Saved.num(got, id, 1), 1, n.top)
	for id in gifts(w, o.job):
		o.got[id] = maxi(1, o.got.get(id, 0))
	var picks := Saved.map(s, "pick")
	for id in picks:
		if Arts.node(w, id).get("kind", "") == "s":
			o.pick[id] = clampi(Saved.num(picks, id, 0), -1, 1)
	var l := Saved.list(s, "slots")
	for i in mini(4, l.size()):
		o.slots[i] = l[i] if l[i] is String else ""
	o.core = Saved.text(s, "core")
	data[w] = o
	_prune(w)      # 技能樹改版後，條件對不上的格子退掉，點數還給玩家
	if spent(w) > points(w):      # 點數算法變了就全部退回，不讓人卡住
		o.got = {first(w): 1}
		for id in gifts(w, o.job):
			o.got[id] = 1
	return _pack(o)

func from_dict(d: Dictionary) -> void:
	known = Saved.list(d, "known").filter(func(w): return Arts.CAST.has(w))
	var all := Saved.map(d, "data")
	for w in all:
		if not Arts.W.has(w) or not all[w] is Dictionary:
			continue
		var s: Dictionary = all[w]
		var o := fresh(w)
		o.lv = clampi(Saved.num(s, "lv", 1), 1, Arts.MAX_LV)
		o.xp = maxi(0, Saved.num(s, "xp", 0))
		o.set = clampi(Saved.num(s, "set", 0), 0, SETS - 1)
		var old: bool = Saved.num(s, "rev", 0) < Arts.W[w].get("rev", 0)
		var l := Saved.list(s, "sets")
		for i in mini(SETS, l.size()):
			if i != o.set and l[i] is Dictionary and not l[i].is_empty():
				o.sets[i] = _read(w, l[i], o.lv, old)
		o.merge(_read(w, s, o.lv, old), true)
		data[w] = o
	free = d.has("stage")
	var at := Saved.map(d, "stage")
	for id in at:
		stage[id] = Saved.num(at, id, 1)
	var m := Saved.text(d, "main")
	if Arts.W.has(m) and (not Arts.CAST.has(m) or known.has(m)):
		main = m
	var o2 := Saved.text(d, "second")
	second = o2 if Arts.W.has(o2) and (not Arts.CAST.has(o2) or known.has(o2)) and Arts.base(o2) != Arts.base(main) else ""
	touch()
