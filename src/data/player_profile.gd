class_name PlayerProfile
## 一名玩家的成長與背包。每個玩家各一份，之後連線時各自帶進房間。

signal changed

var name := "了白"
var level := 1
var xp := 0
var attr_pts := 0
var skill_pts := 0
var attrs := {"vit": 0, "end": 0, "str": 0, "dex": 0}
var skills := {}                 ## 已學會的技能 id -> true
var bag := {}                    ## 物品 id -> 數量
var slots := ["dao", "bow"]    ## 隨身的兩把武器
var active := 0                  ## 目前拿在手上的是第幾把
var shield_on := false
var coin := Items.START_COIN     ## 身上的錢，單位是銅露恩

func _init() -> void:
	for k in Items.STARTER:
		bag[k] = Items.STARTER[k]

func max_hp() -> float:
	return 100.0 + 12.0 * attrs.vit

func max_st() -> float:
	return 100.0 + 10.0 * attrs.end

func melee_mul() -> float:
	return 1.0 + 0.06 * attrs.str

func ranged_mul() -> float:
	return 1.0 + 0.06 * attrs.dex

func has_skill(id: String) -> bool:
	return skills.has(id)

func weapon() -> String:
	return slots[active]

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

## 隨身武器、盾、戰利品的重量（不含補給）
func gear_weight() -> int:
	var w := 0
	for id in slots:
		w += Items.GEAR[id].w
	if shield_on and count("shield") > 0:
		w += Items.GEAR.shield.w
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

## 回傳升了幾級
func gain_xp(n: int) -> int:
	xp += n
	var ups := 0
	while xp >= Skills.xp_need(level):
		xp -= Skills.xp_need(level)
		level += 1
		attr_pts += Skills.ATTR_PER_LEVEL
		skill_pts += Skills.SKILL_PER_LEVEL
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

func learn(id: String) -> bool:
	if skill_pts <= 0 or skills.has(id) or not Skills.SKILLS.has(id):
		return false
	skill_pts -= 1
	skills[id] = true
	changed.emit()
	return true

func equip(slot: int, id: String) -> void:
	if count(id) <= 0 or not Weapons.DEFS.has(id):
		return
	var other := 1 - slot
	if slots[other] == id:
		slots[other] = slots[slot]
	slots[slot] = id
	changed.emit()

func to_dict() -> Dictionary:
	return {"name": name, "level": level, "xp": xp, "attr_pts": attr_pts, "skill_pts": skill_pts, "attrs": attrs, "skills": skills, "bag": bag, "slots": slots, "active": active, "shield_on": shield_on, "coin": coin}

func from_dict(d: Dictionary) -> void:
	name = d.get("name", name)
	level = int(d.get("level", 1))
	xp = int(d.get("xp", 0))
	attr_pts = int(d.get("attr_pts", 0))
	skill_pts = int(d.get("skill_pts", 0))
	for k in attrs:
		attrs[k] = int(d.get("attrs", {}).get(k, 0))
	skills = {}
	for k in d.get("skills", {}):
		if Skills.SKILLS.has(k):
			skills[k] = true
	for k in d.get("bag", {}):
		if Items.DEFS.has(k):
			bag[k] = int(d.bag[k])
	var s: Array = d.get("slots", slots)
	if s.size() == 2 and Weapons.DEFS.has(s[0]) and Weapons.DEFS.has(s[1]):
		slots = [s[0], s[1]]
	active = clampi(int(d.get("active", 0)), 0, 1)
	shield_on = bool(d.get("shield_on", true))
	if d.has("coin"):
		coin = int(d.coin)
	else:      # 0.8 以前的存檔沒有錢也不算戰利品的重量：把以前撿的都換成錢
		coin = Items.START_COIN
		for k in Items.LOOT:
			sell(k, count(k))
