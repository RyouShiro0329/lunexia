class_name Growth
## 每把武器的熟練度、職業、技能點與帶的招式。存在 PlayerProfile 裡，跟著角色走。
## 規則：熟練度每升一級給 1 點，只能點那把武器；15 級選職業；換職業只退回職業頁的點數，熟練度不變。

signal changed
const FREE_LV := {"p": 10, "a": 10, "c": 10, "x": 5}

var main := "dao"
var data := {}                   ## 武器 -> {lv, xp, job, got{id: 等級}, slots[4], core, off}
var free := false                ## 試招場用：全部學會，等級隨便調（存在 stage）
var stage := {}
var _fx := {}                    ## 被動加總：鍵 -> {標籤: 數值}

func _init() -> void:
	refresh()

static func fresh(w: String) -> Dictionary:
	var a: String = first(w)
	return {"lv": 1, "xp": 0, "job": -1, "got": {a: 1}, "slots": [a, "", "", ""], "core": "", "off": "dagger" if w == "dagger" else ""}      # 短劍本來就是一對

## 剛拿到武器就會的那一招
static func first(w: String) -> String:
	return Arts.moves(w, -1)[0]

## 選了職業就送的核心技能
static func gift(w: String, job: int) -> String:
	return Arts.page(w, job)[3]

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
	var j := Arts.job_name(w, d.job, lv(w))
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
		n += d.got[k] - (1 if k == first(w) or d.job >= 0 and k == gift(w, d.job) else 0)
	return n

func left(w: String = main) -> int:
	return points(w) - spent(w)

func in_tree(id: String) -> bool:
	var n := Arts.node(main, id)
	return not n.is_empty() and (n.job == -1 or n.job == job())

func level(id: String) -> int:
	if not in_tree(id):
		return 0
	return stage.get(id, FREE_LV[Arts.node(main, id).kind]) if free else of().got.get(id, 0)

func top(id: String) -> int:
	return Arts.TOP[Arts.node(main, id).kind]

## 這一招有沒有被「進階」改過
func extra(id: String) -> int:
	for k in Arts.W[main].order:
		var n: Dictionary = Arts.W[main].nodes[k]
		if n.of == id and level(k) > 0:
			return level(k)
	return 0

## 現在為什麼不能點，空的是可以點
func why(id: String) -> String:
	var n := Arts.node(main, id)
	if n.job >= 0 and n.job != job():
		return "先選這個職業" if job() < 0 else "這是別的職業的技能"
	if level(id) >= top(id):
		return "已經點滿"
	if lv() < Arts.GATE[n.stage]:
		return "熟練度 %d 開放" % Arts.GATE[n.stage]
	if left() <= 0:
		return "沒有技能點了"
	if level(id) > 0:
		return ""
	if n.of != "" and level(n.of) <= 0:
		return "要先學「%s」" % Arts.name_of(main, n.of)
	if not n.pre.is_empty() and not n.pre.any(func(k): return level(k) > 0):
		return "要先學「%s」" % "」或「".join(n.pre.map(func(k): return Arts.name_of(main, k)))
	return ""

func learn(id: String, n: int = 1) -> void:
	var d := of()
	for i in n:
		if why(id) != "":
			break
		d.got[id] = d.got.get(id, 0) + 1
		if d.got[id] == 1:
			_fill(id)
	touch()

## 剛學會就自動放進空格
func _fill(id: String) -> void:
	var k: String = Arts.node(main, id).kind
	if not fits(id):
		return
	if k == "c" and of().core == "":
		of().core = id
	elif k == "a" and slots().has("") and not slots().has(id):
		slots()[slots().find("")] = id

## 選職業或換職業：退回原本職業頁的點數，送新職業的核心技能
func choose(j: int) -> void:
	var d := of()
	if j == d.job or not free and d.lv < Arts.GATE[1]:
		return
	for id in d.got.keys():
		if Arts.node(main, id).job >= 0:
			d.got.erase(id)
	d.job = j
	d.got[gift(main, j)] = 1
	d.core = gift(main, j)
	touch()

## 收回一頁的點數：job_page 是職業頁，否則是通用頁。送的那兩招留 1 級；前置沒了的也一起退
func wipe_page(job_page: bool) -> void:
	var d := of()
	var keep := [first(main)] + ([gift(main, d.job)] if d.job >= 0 else [])
	for id in d.got.keys():
		if (Arts.node(main, id).job >= 0) == job_page:
			d.got.erase(id)
	for id in keep:
		d.got[id] = maxi(1, d.got.get(id, 0))
	var again := true
	while again:
		again = false
		for id in d.got.keys():
			var n := Arts.node(main, id)
			if not id in keep and (n.of != "" and not d.got.has(n.of) or not n.pre.is_empty() and not n.pre.any(func(k): return d.got.has(k))):
				d.got.erase(id)
				again = true
	touch()

## 職業頁花了幾點，換職業時會退這麼多
func spent_on_job() -> int:
	var d := of()
	var n := 0
	for id in d.got:
		if Arts.node(main, id).job >= 0:
			n += d.got[id]
	return maxi(0, n - 1)

## 連線時別人的角色：只要知道拿什麼、是什麼職業，數值由他自己算
func puppet(w: String, o: String, j: int) -> void:
	main = w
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

func pick(w: String) -> void:
	main = w
	touch()

## 雙手武器沒有副手
func set_off(id: String) -> void:
	of().off = id if not Weapons.DEFS[main].get("two_hand", false) else ""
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
		if level(d.slots[i]) <= 0 or Arts.node(main, d.slots[i]).kind != "a":
			d.slots[i] = ""
	if level(d.core) <= 0 or Arts.node(main, d.core).kind != "c":
		d.core = ""
	var l: Array = Arts.moves(main, d.job) + Arts.moves(main, -1) if d.job >= 0 else Arts.moves(main, -1)
	for id in l:
		var c: bool = Arts.node(main, id).kind == "c"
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
		if n.kind != "p" or k <= 0:
			continue
		for f in n.fx:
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
	var d := {"main": main, "data": data}
	if free:      # 只有試招場會用到
		d.stage = stage
	return d

func from_dict(d: Dictionary) -> void:
	var all := Saved.map(d, "data")
	for w in all:
		if not Arts.W.has(w) or not all[w] is Dictionary:
			continue
		var s: Dictionary = all[w]
		var o := fresh(w)
		o.lv = clampi(Saved.num(s, "lv", 1), 1, Arts.MAX_LV)
		o.xp = maxi(0, Saved.num(s, "xp", 0))
		o.job = clampi(Saved.num(s, "job", -1), -1, Arts.W[w].jobs.size() - 1)
		var left_hand := Saved.text(s, "off")
		o.off = left_hand if Arts.OFFS.has(left_hand) and not Weapons.DEFS[w].get("two_hand", false) else ""
		var got := Saved.map(s, "got")
		for id in got:
			var n := Arts.node(w, id)
			if not n.is_empty() and (n.job == -1 or n.job == o.job):
				o.got[id] = clampi(Saved.num(got, id, 1), 1, Arts.TOP[n.kind])
		if o.job >= 0:
			o.got[gift(w, o.job)] = maxi(1, o.got.get(gift(w, o.job), 0))
		var l := Saved.list(s, "slots")
		for i in mini(4, l.size()):
			o.slots[i] = l[i] if l[i] is String else ""
		o.core = Saved.text(s, "core")
		data[w] = o
		if spent(w) > points(w):      # 改版後點數算法變了就全部退回，不讓人卡住
			o.got = {first(w): 1}
			if o.job >= 0:
				o.got[gift(w, o.job)] = 1
	free = d.has("stage")
	var at := Saved.map(d, "stage")
	for id in at:
		stage[id] = Saved.num(at, id, 1)
	if Arts.W.has(Saved.text(d, "main")):
		main = d.main
	touch()
