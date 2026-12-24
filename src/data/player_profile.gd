class_name PlayerProfile
## 一名玩家的成長與背包。每個玩家各一份，連線時各自帶進房間。
## 真人玩家有 growth（主武器、副手、熟練度、職業與技能）；同伴沒有，改用 slots 裡的兩把武器。

signal changed

var name := "了白"
var level := 1
var xp := 0
var attr_pts := 0
var attrs := {"vit": 0, "end": 0, "str": 0, "dex": 0, "spi": 0}
var growth: Growth = null
var bag := {}                    ## 物品 id -> 數量
var slots := ["dagger", "bow"]   ## 同伴隨身的兩把武器
var active := 0                  ## 同伴目前拿在手上的是第幾把
var coin := Items.START_COIN     ## 身上的錢，單位是銅露恩
var old := false                 ## 讀進來的是 0.10 以前的存檔

func _init() -> void:
	for k in Items.STARTER:
		bag[k] = Items.STARTER[k]

## 真人玩家的成長資料
static func hero() -> PlayerProfile:
	var p := PlayerProfile.new()
	p.growth = Growth.new()
	p.growth.changed.connect(p._bubble)
	return p

func _bubble() -> void:
	changed.emit()

func max_hp() -> float:
	return 100.0 + 12.0 * attrs.vit

func max_st() -> float:
	return 100.0 + 10.0 * attrs.end

func melee_mul() -> float:
	return 1.0 + 0.06 * attrs.str

func ranged_mul() -> float:
	return 1.0 + 0.06 * attrs.dex

func magic_mul() -> float:
	return 1.0 + 0.06 * attrs.spi

func weapon() -> String:
	return growth.main if growth != null else slots[active]

## 左手拿的東西。同伴拿短劍時兩手各一把
func off() -> String:
	return growth.off() if growth != null else ("dagger" if weapon() == "dagger" else "")

## 看得到帶在身上的武器
func carried() -> Array:
	return [growth.main] if growth != null else slots

func count(id: String) -> int:
	return bag.get(id, 0)

func add(id: String, n: int = 1) -> void:
	bag[id] = max(0, count(id) + n)
	changed.emit()

## 目前帶著的補給品數量
func supplies() -> Dictionary:
	var d := {}
	for k in Items.PACK:
		d[k] = count(k)
	return d

func set_supplies(d: Dictionary) -> void:
	for k in Items.PACK:
		bag[k] = int(d.get(k, 0))
	changed.emit()

## 身上的戰利品：物品 id -> 數量，沒有的不列
func loot() -> Dictionary:
	var d := {}
	for k in Items.LOOT:
		if count(k) > 0:
			d[k] = count(k)
	return d

## 隨身武器、副手、戰利品的重量（不含補給）
func gear_weight() -> int:
	var w := 0
	for id in carried():
		w += Items.GEAR[id].w
	if off() != "" and off() != weapon():
		w += Items.GEAR[off()].w
	for k in Items.LOOT:
		w += count(k) * Items.LOOT[k].w
	return w

## 目前的負重
func weight() -> int:
	return gear_weight() + Items.weight(supplies())

## 超重的程度：0 是沒超重，1 是嚴重超重（超過上限一半）
func over() -> float:
	return clampf((float(weight()) / Items.CAP - 1.0) * 2.0, 0.0, 1.0)

## 賣掉戰利品，回傳拿到多少錢
func sell(id: String, n: int) -> int:
	n = clampi(n, 0, count(id))
	var got: int = n * Items.LOOT[id].sell
	coin += got
	add(id, -n)
	return got

## 買武器或盾
func buy(id: String) -> bool:
	if count(id) > 0 or coin < Items.GEAR[id].price:
		return false
	coin -= Items.GEAR[id].price
	add(id, 1)
	return true

## 倒下時掉一半戰利品，零頭算掉。回傳掉了什麼
func drop_half() -> Dictionary:
	var d := {}
	for k in loot():
		if Items.LOOT[k].get("keep", false):
			continue
		d[k] = ceili(count(k) / 2.0)
		bag[k] -= d[k]
	if not d.is_empty():
		changed.emit()
	return d

## 角色升了幾級
func gain_xp(n: int) -> int:
	xp += n
	var ups := 0
	while xp >= Skills.xp_need(level):
		xp -= Skills.xp_need(level)
		level += 1
		attr_pts += Skills.ATTR_PER_LEVEL
		ups += 1
	changed.emit()
	return ups

func spend_attr(id: String) -> bool:
	if attr_pts <= 0 or not attrs.has(id):
		return false
	attr_pts -= 1
	attrs[id] += 1
	changed.emit()
	return true

## 這把武器拿得到嗎（有買）
func owns(id: String) -> bool:
	return count(id) > 0

## 換主武器
func equip(id: String) -> void:
	if owns(id) and Weapons.DEFS.has(id):
		growth.pick(id)

## 換副手。空的是不拿；短劍配短劍是本來就有的一對
func equip_off(id: String) -> void:
	if id == "" or owns(id):
		growth.set_off(id)

func to_dict() -> Dictionary:
	return {"name": name, "level": level, "xp": xp, "attr_pts": attr_pts, "attrs": attrs, "bag": bag, "coin": coin, "growth": growth.to_dict()}

func from_dict(d: Dictionary) -> void:
	name = d.get("name", name)
	level = int(d.get("level", 1))
	xp = int(d.get("xp", 0))
	attr_pts = int(d.get("attr_pts", 0))
	for k in attrs:
		attrs[k] = int(d.get("attrs", {}).get(k, 0))
	var back := 0
	for k in d.get("bag", {}):
		if Items.DEFS.has(k):
			bag[k] = int(d.bag[k])
		elif Items.REFUND.has(k):
			back += Items.REFUND[k] * int(d.bag[k])
	if d.has("coin"):
		coin = int(d.coin)
	else:      # 0.8 以前的存檔沒有錢也不算戰利品的重量：把以前撿的都換成錢
		coin = Items.START_COIN
		for k in Items.LOOT:
			sell(k, count(k))
	coin += back
	if d.get("growth") is Dictionary:
		growth.from_dict(d.growth)
	else:
		_adopt(d)
	if not owns(growth.main):
		growth.pick("dao" if owns("dao") else Weapons.DEFS.keys().filter(owns)[0])
	if growth.off() != "" and growth.off() != growth.main and not owns(growth.off()):
		growth.set_off("")

## 0.10 以前的存檔沒有熟練度：當時帶著的兩把武器從角色等級開始，拿在手上的那把當主武器
func _adopt(d: Dictionary) -> void:
	old = true
	var l: Array = d.get("slots", []).filter(func(k): return Weapons.DEFS.has(k) and owns(k))
	if l.is_empty():
		return
	for k in l:
		growth.of(k).lv = clampi(level, 1, Arts.MAX_LV)
	var s: Array = d.slots
	var hold: String = str(s[clampi(int(d.get("active", 0)), 0, s.size() - 1)])
	growth.pick(hold if l.has(hold) else l[0])
	if bool(d.get("shield_on", false)) and owns("shield"):
		growth.set_off("shield")
