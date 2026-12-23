extends RefCounted
## 試作（可丟棄）：每種武器學了什麼、帶了哪幾招。free 是全部學會；關掉就照「22 點」的規則自己點。

const Arts := preload("res://src/trial/arts.gd")
const POINTS := 22
const PATH := "user://trial.json"
signal changed

var main := "dao"
var off := "bow"
var core := ""
var free := true
var kit := {}                    ## 武器 -> {slots, core, off}
var stage := {}                  ## 全部學會時，各招調成第幾段（沒寫就是 3）
var learned := {}                ## 武器 -> {招式: 第幾段}，22 點規則用

var _js: JavaScriptObject = null  ## 瀏覽器：同步寫一份，分頁突然被關掉也不會遺失

func _init() -> void:
	if OS.has_feature("web"):
		_js = JavaScriptBridge.get_interface("LunTrial")
	for w in Arts.WEAPONS:
		_default(w)
	_load()
	pick(main)

func _default(w: String) -> void:
	var d: Dictionary = Arts.WEAPONS[w]
	kit[w] = {"slots": d.slots.duplicate(), "core": d.core, "off": d.off}
	learned[w] = {}

func pick(w: String) -> void:
	main = w
	off = kit[w].off
	core = kit[w].core
	_tidy()
	touch()

func touch() -> void:
	changed.emit()
	var s := JSON.stringify({"main": main, "free": free, "kit": kit, "stage": stage, "learned": learned})
	if _js != null:
		_js.put(s)
		return
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(s)

func _load() -> void:
	var s := str(_js.take()) if _js != null else (FileAccess.get_file_as_string(PATH) if FileAccess.file_exists(PATH) else "")
	var d = JSON.parse_string(s) if s.begins_with("{") else null
	if not d is Dictionary or not Arts.WEAPONS.has(d.get("main", "")):
		return
	main = d.main
	free = d.free
	for k in d.get("stage", {}):
		if Arts.ARTS.has(k):
			stage[k] = int(d.stage[k])
	for w in kit:
		var k: Dictionary = d.get("kit", {}).get(w, {})
		if k.get("slots", []).size() == 4:
			kit[w] = {"slots": k.slots, "core": k.core, "off": k.off}
		for n in d.get("learned", {}).get(w, {}):
			learned[w][n] = int(d.learned[w][n])

func set_off(id: String) -> void:
	kit[main].off = id
	off = id
	_tidy()
	touch()

func set_free(on: bool) -> void:
	free = on
	_tidy()
	touch()

func trees() -> Array:
	return Arts.WEAPONS[main].trees

func slots() -> Array:
	return kit[main].slots

func in_tree(id: String) -> bool:
	return trees().any(func(t): return Arts.TREES[t].nodes.any(func(n): return n[0] == id))

func level(id: String) -> int:
	if not in_tree(id):
		return 0
	if free:
		return stage.get(id, 3) if Arts.ARTS.has(id) else 1
	return learned[main].get(id, 0)

func spent() -> int:
	var n := 0
	for k in learned[main]:
		n += learned[main][k]
	return n

func left() -> int:
	return POINTS - spent()

func _tree_of(id: String) -> String:
	for t in trees():
		if Arts.TREES[t].nodes.any(func(n): return n[0] == id):
			return t
	return ""

func _count(t: String, lo: int, hi: int) -> int:
	return Arts.TREES[t].nodes.filter(func(n): return n[2] >= lo and n[2] <= hi and learned[main].has(n[0])).size()

## 現在為什麼不能點，空的是可以點。只有 22 點規則時才問
func why(id: String) -> String:
	var n := Arts.node(id)
	var t := _tree_of(id)
	var now: int = learned[main].get(id, 0)
	var top: int = 3 if Arts.ARTS.has(id) and id != "rift" else 1
	if now >= top:
		return "已經點滿"
	if left() <= 0:
		return "點數用完了"
	if now > 0:
		return ""
	var big: bool = Arts.TREES[t].nodes.filter(func(x): return x[2] == 0).size() > 6
	if n[2] == 1 and _count(t, 0, 0) < (4 if big else 2):
		return "要先學初學階段 %d 招" % (4 if big else 2)
	if n[2] == 2 and _count(t, 1, 1) < 2:
		return "要先學熟練階段 2 招"
	if n[2] == 3:
		var need: int = Arts.TREES[t].get("gate", 2)
		if Arts.TREES[t].nodes.any(func(x): return x[2] == 2):
			need = need if t != "mage" else 2
			if _count(t, 2, 2) < need:
				return "要先學精通階段 %d 招" % need
		elif _count(t, 1, 1) < 2:
			return "要先學熟練階段 2 招"
	if n[8] != "":
		for x in Arts.TREES[t].nodes:
			if x[8] != "" and x[8] != n[8] and learned[main].has(x[0]):
				return "已經選了另一個方向"
	if not n[6].is_empty() and not n[6].any(func(k): return learned[main].has(k)):
		return "要先學「%s」" % "」或「".join(n[6].map(func(k): return Arts.name_of(k)))
	return ""

func learn(id: String) -> void:
	if free:
		stage[id] = stage.get(id, 3) % 3 + 1
		touch()
	elif why(id) == "":
		learned[main][id] = learned[main].get(id, 0) + 1
		if learned[main][id] == 1 and Arts.ARTS.has(id):      # 剛學會就自動放進空格
			var n := Arts.node(id)
			if n[5] == "c" and core == "":
				kit[main].core = id
			elif n[5] == "a" and slots().has(""):
				slots()[slots().find("")] = id
		_tidy()
		touch()

func wipe() -> void:
	learned[main] = {}
	_tidy()
	touch()

func put(i: int, id: String) -> void:
	var l := slots()
	var j := l.find(id)
	if j >= 0:
		l[j] = l[i]
	l[i] = id
	touch()

func set_core(id: String) -> void:
	kit[main].core = id
	core = id
	touch()

func fits(id: String) -> bool:
	return id != "" and level(id) > 0 and not (Arts.ARTS[id].get("need", "") == "shield" and off != "shield")

## 沒學會或帶不了的招從格子裡拿掉；全部學會時補回預設
func _tidy() -> void:
	var l := slots()
	for i in 4:
		if not fits(l[i]):
			l[i] = ""
	if not fits(kit[main].core):
		kit[main].core = ""
	if free:
		for id in Arts.WEAPONS[main].slots + trees().map(func(t): return Arts.moves(t)).reduce(func(a, b): return a + b):
			var c: bool = Arts.ARTS[id].get("core", false)
			if fits(id) and c and kit[main].core == "":
				kit[main].core = id
			elif fits(id) and not c and l.has("") and not l.has(id):
				l[l.find("")] = id
	core = kit[main].core
