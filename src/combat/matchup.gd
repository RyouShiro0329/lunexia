class_name Matchup
## 打對身體（主人 2026-12-30 同意的方案第一步）。每一下攻擊分砍、刺、砸，敵人的身體分軟、韌、硬，
## 打對了傷害多五成；沒打對照原本的倍率，不會更差。法術大多不分，只有石頭這類砸下來的才算砸。
##   軟（毛皮、薄翼）怕砍；韌（厚皮）怕刺；硬（頭骨、結晶）怕砸。敵人現在是哪一種看 Enemy.flesh()
## 只認「怎麼打」和「外面那一層是什麼」，不管是人還是魔物：以後的護甲也是一層，敵人穿了什麼就在 flesh() 回那一層。
## 招式不用逐招寫：way() 照鈍擊、動作、標籤、武器推出來。推錯的在招式的命中欄位寫 way 蓋過去

const MORE := 1.5
const RULE := "打對身體，傷害多五成：毛皮怕砍、厚皮怕刺、頭骨和結晶怕砸。"
const WAY := {"cut": "砍", "stab": "刺", "bash": "砸"}
const BODY := {"soft": "軟", "tough": "韌", "hard": "硬"}
const WEAK := {"soft": "cut", "tough": "stab", "hard": "bash"}
const SAY := {"soft": "砍開", "tough": "刺穿", "hard": "砸碎"}      ## 打對時跳在傷害數字前面

const MAGIC := ["moon", "wind", "fire", "water", "earth", "dark", "ice", "bolt"]
const FLOWS := ["wind", "water"]                                     ## 吹的、沖的：推得動人，但不是拿東西砸
const THRUSTS := ["stab", "poke", "half", "drive", "pry"]            ## 刺出去的動作
const SWEEPS := ["sweep", "l1", "l2", "l3", "up", "hv", "dash"]      ## 長槍用槍刃掃的動作
const POINTED := ["spear", "bow"]                                    ## 沒有特別的動作就是刺

## h 是命中欄位（近戰的帶著 anim），tags 是招式的標籤。回傳 cut、stab、bash，法術是空字串
static func way(weapon: String, h: Dictionary, tags: Array = []) -> String:
	if h.has("way"):
		return h.way
	var anim: String = h.get("anim", "")
	if h.get("blunt", false):
		return "" if anim == "" and FLOWS.has(h.get("el", "")) else "bash"
	if weapon == "staff" or weapon == "relic" or anim == "" and MAGIC.has(h.get("el", "")):
		return ""
	if weapon == "fist":
		return "bash"
	if weapon == "hammer":      # 頂端的尖刺捅出去才是刺，其他都是砸
		return "stab" if THRUSTS.has(anim) else "bash"
	if THRUSTS.has(anim) or anim == "plunge" and (weapon == "dagger" or tags.has("thrust")):
		return "stab"
	if POINTED.has(weapon):
		return "cut" if weapon == "spear" and (SWEEPS.has(anim) or anim == "" and tags.has("spin")) else "stab"
	return "stab" if anim == "" and (tags.has("thrust") or tags.has("throw")) else "cut"

## 這把武器的輕擊是哪幾種，寫成一行給武器頁看
static func light(weapon: String) -> String:
	var l := []
	for a in Weapons.DEFS[weapon].get("light", [{}]):
		_note(l, way(weapon, a) if not a.has("cast") else "")
	return _join(l)

## 這一招是哪幾種。二選一與強化之後才有的不算
static func of_art(tree: String, id: String) -> String:
	var a := Arts.art(tree, id)
	var l := []
	for s in a.get("seq", []):
		var only: Array = s.only if s.get("only", 0) is Array else [s.get("only", 0)]
		if not only.any(func(k): return k is String and k in ["a", "b", "x"] or k is int and k > 1):
			_dig(l, Arts.base(tree), a.tag, s)
	if a.has("hit"):      # 次元斬不走動作清單
		_note(l, way(Arts.base(tree), a.hit, a.tag))
	return _join(l)

static func _dig(l: Array, weapon: String, tags: Array, d) -> void:
	if d is Dictionary:
		if d.get("dmg", 0) is float and d.dmg > 0.0 or d.get("dmg", 0) is int and d.get("dmg", 0) > 0:
			_note(l, way(weapon, d, tags))
		for k in d:
			if not str(k).begins_with("x"):
				_dig(l, weapon, tags, d[k])
	elif d is Array and not (d.size() > 3 and d[3] is String and not d[3].begins_with("-")):      # 事件的第四格是哪一種變化才有，前面有減號的是沒選那種變化時的原本打法
		for e in d:
			_dig(l, weapon, tags, e)

static func _note(l: Array, how: String) -> void:
	var s: String = WAY.get(how, "法術")
	if not l.has(s):
		l.append(s)

static func _join(l: Array) -> String:
	return "、".join(l)

static func fits(how: String, flesh: String) -> bool:
	return how != "" and WEAK.get(flesh, "") == how

## 剝皮的成功率跟著最後一擊走：刺和砸傷口小，火會把皮燒壞。cut 是 Items.CARVE 的一刀 [拿到什麼, 機率]，獠牙那些一定拿得到的不變
static func pelt(cut: Array, how: String) -> Array:
	return cut if cut[1] >= 1.0 else [cut[0], clampf(cut[1] + {"stab": 0.2, "bash": 0.2, "burn": -0.3}.get(how, 0.0), 0.0, 1.0)]
