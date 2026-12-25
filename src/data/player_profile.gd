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
	return Arts.base(growth.main) if growth != null else slots[active]

## 左手拿的東西。同伴拿短劍時兩手各一把
func off() -> String:
	return growth.off() if growth != null else ("dagger" if weapon() == "dagger" else "")

## 看得到帶在身上的武器：手上的在前面，收著的在後面
func carried() -> Array:
	if growth == null:
		return slots
	return [weapon()] + ([Arts.base(growth.second)] if growth.second != "" else [])

## 收著的那把武器配的副手
func spare_off() -> String:
	return growth.of(growth.second).off if growth != null and growth.second != "" else ""

## 帶出門的武器與副手，每樣只算一次（兩把共用一面盾就是一面）
func gear() -> Array:
	var l := carried().duplicate()
	for o in [off(), spare_off()]:
		if o != "" and not l.has(o):
			l.append(o)
	return l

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

## 隨身兩把武器、副手、戰利品的重量（不含補給）
func gear_weight() -> int:
	var w := 0
	for id in gear():
		w += Items.GEAR[id].w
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

## 換主武器，或換成特殊角色的技能樹（要會，也要有那把武器）
func equip(id: String) -> void:
	if can_equip(id):
		growth.pick(id)

## 換收著的那一把，空的是不帶
func equip_second(id: String) -> void:
	if id == "" or can_equip(id):
		growth.pair(id)

func can_equip(id: String) -> bool:
	return Arts.W.has(id) and owns(Arts.base(id)) and (not Arts.CAST.has(id) or growth.known.has(id))

## 換副手。空的是不拿；短劍配短劍是本來就有的一對
func equip_off(id: String) -> void:
	if id == "" or owns(id):
		growth.set_off(id)

func to_dict() -> Dictionary:
	return {"name": name, "level": level, "xp": xp, "attr_pts": attr_pts, "attrs": attrs, "bag": bag, "coin": coin, "growth": growth.to_dict()}

func from_dict(d: Dictionary) -> void:
	old = false
	name = Saved.text(d, "name", name)
	level = maxi(1, Saved.num(d, "level", 1))
	xp = maxi(0, Saved.num(d, "xp", 0))
	attr_pts = maxi(0, Saved.num(d, "attr_pts", 0))
	for k in attrs:
		attrs[k] = maxi(0, Saved.num(Saved.map(d, "attrs"), k, 0))
	var back := 0
	var has := Saved.map(d, "bag")
	for k in has:
		if Items.DEFS.has(k):
			bag[k] = maxi(0, Saved.num(has, k, count(k)))
		elif Items.REFUND.has(k):
			back += Items.REFUND[k] * maxi(0, Saved.num(has, k, 0))
	if not Weapons.DEFS.keys().any(owns):      # 不會有空手的人
		bag.dao = 1
	if d.has("coin"):
		coin = maxi(0, Saved.num(d, "coin", 0))
	else:      # 0.8 以前的存檔沒有錢也不算戰利品的重量：把以前撿的都換成錢
		coin = Items.START_COIN
		for k in Items.LOOT:
			sell(k, count(k))
	coin += back
	if d.get("growth") is Dictionary:
		growth.from_dict(d.growth)
	else:
		_adopt(d)
	if growth.second != "" and not can_equip(growth.second):
		growth.pair("")
	if not owns(weapon()):
		growth.pick(_spare())
	if growth.off() != "" and growth.off() != weapon() and not owns(growth.off()):
		growth.set_off("")

## 手邊隨便一把有的武器，先挑刀
func _spare() -> String:
	return "dao" if owns("dao") else Weapons.DEFS.keys().filter(owns)[0]

## 0.10 以前的存檔沒有熟練度：當時帶著的兩把武器從角色等級開始，拿在手上的那把照樣在手上，另一把收在身上
func _adopt(d: Dictionary) -> void:
	old = true
	var s := Saved.list(d, "slots")
	var l := s.filter(func(k): return k is String and Weapons.DEFS.has(k) and owns(k))
	if l.is_empty():      # 帶的是弩和步槍，兩把都拿掉了：等級算在手邊的刀上
		l = [_spare()]
	for k in l:
		growth.of(k).lv = clampi(level, 1, Arts.MAX_LV)
	var i := Saved.num(d, "active", 0)
	growth.pick(s[i] if i >= 0 and i < s.size() and l.has(s[i]) else l[0])
	for k in l:      # 當時本來就帶兩把
		if k != growth.main:
			growth.pair(k)
	if Saved.flag(d, "shield_on") and owns("shield"):
		growth.set_off("shield")
		if not growth.fits(growth.slots()[0]):      # 刀一開始只會拔刀斬，拿著盾就一招都放不出來
			growth.set_off("")
