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
var made := {}                   ## 補給品裡有幾個是自己做的：用的時候先用這些，退錢時只退三分之一
var notes := {"moss": ["bog", "thong"], "tonic": ["horn", "honey", "salt"]}      ## 合成筆記：做得出來的東西 -> 上次放了什麼。前兩樣是老獵人教的
var wounds := {}                 ## 身上的傷：哪一種 -> [幾級, 穩住了沒, 放了幾秒, 滿幾秒會變]，見 Wounds
var stash := false               ## 材料放在村裡的箱子裡、箭用不完，都不算負重（試玩版用）
var slots := ["dagger", "bow"]   ## 同伴隨身的兩把武器
var active := 0                  ## 同伴目前拿在手上的是第幾把
var wear := ""                   ## 身上穿的護具，見 Wear。空的是平常那身冒險者服
var coin := Items.START_COIN     ## 身上的錢，單位是銅露恩
var who := Heroes.FIRST          ## 現在用哪個角色。跟著設定走，不存在這裡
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

## 看得到帶在身上的武器
func carried() -> Array:
	return [weapon()] if growth != null else slots

func count(id: String) -> int:
	return bag.get(id, 0)

func add(id: String, n: int = 1) -> void:
	bag[id] = max(0, count(id) + n)
	if n < 0 and made.has(id):
		made[id] += n
	_tidy()
	changed.emit()

## 自己做的不會比身上有的多，用完就不用記了
func _tidy() -> void:
	for k in made.keys():
		made[k] = mini(made[k], count(k))
		if made[k] <= 0:
			made.erase(k)

## 再做一份這個，帶得下嗎
func fits(id: String) -> bool:
	return not Items.PACK.has(id) or count(id) + Craft.RECIPES[id].n <= Items.PACK[id].max

## 照格子裡的材料做一份。回傳做出什麼，做不成是空的，材料也不會少
func craft(mix: Array) -> String:
	var id: String = Craft.check(mix).get("make", "")
	if id == "" or not Craft.enough(mix, bag) or not fits(id):
		return ""
	for k in mix:
		bag[k] -= 1
	var n: int = Craft.RECIPES[id].n
	bag[id] = count(id) + n
	if Items.PACK.has(id):
		made[id] = made.get(id, 0) + n
	notes[id] = mix.duplicate()
	changed.emit()
	return id

## 撿到補給品，多的帶不走
func give(id: String, n: int) -> void:
	add(id, clampi(Items.PACK[id].max - count(id), 0, n))

## 用掉一份醫療物品，裝東西的角和囊會留下
func use(id: String) -> void:
	add(id, -1)
	if Items.CARE[id].has("left"):
		add(Items.CARE[id].left, 1)

## 目前帶著的補給品數量
func supplies() -> Dictionary:
	var d := {}
	for k in Items.PACK:
		d[k] = count(k)
	return d

func set_supplies(d: Dictionary) -> void:
	for k in Items.PACK:
		bag[k] = int(d.get(k, 0))
	_tidy()      # 退貨先退買來的，剩下的才是自己做的
	changed.emit()

## 補給從現在的樣子換成 d 要付多少錢。買來的照原價退，自己做的退三分之一
func pack_cost(d: Dictionary) -> int:
	var n := 0
	for k in Items.PACK:
		var more := int(d.get(k, 0)) - count(k)
		var own := maxi(0, mini(made.get(k, 0), count(k)) - int(d.get(k, 0)))      # 退到只剩這麼少，得動到自己做的幾個
		n += (more + own) * Items.PACK[k].price - own * Items.PACK[k].price / Items.BACK
	return n

## 身上的戰利品：物品 id -> 數量，沒有的不列
func loot() -> Dictionary:
	var d := {}
	for k in Items.LOOT:
		if count(k) > 0:
			d[k] = count(k)
	return d

## 隨身武器、副手、護具、戰利品、材料的重量（不含補給）
func gear_weight() -> int:
	var w := 0
	for id in carried():
		w += Items.GEAR[id].w
	if off() != "" and off() != weapon():
		w += Items.GEAR[off()].w
	w += Wear.DEFS[wear].w
	if stash:
		return w
	for k in Items.LOOT:
		w += count(k) * Items.LOOT[k].w
	return w + Items.mats_weight(bag)

## 目前的負重
func weight() -> int:
	var d := supplies()
	if stash:
		d.erase("arrow")
	return gear_weight() + Items.weight(d)

## 超重的程度：0 是沒超重，1 是嚴重超重（超過上限一半）
func over() -> float:
	return clampf((float(weight()) / Items.CAP - 1.0) * 2.0, 0.0, 1.0)

## 背得輕，耐力好用一點
func light() -> bool:
	return weight() <= Items.LIGHT

## 負重後面接的那句話
func load_say() -> String:
	return "　太重，跑不快" if over() > 0.0 else ("　輕裝" if light() else "")

## 賣掉戰利品，回傳拿到多少錢
func sell(id: String, n: int) -> int:
	n = clampi(n, 0, count(id))
	var got: int = n * Items.LOOT[id].sell
	coin += got
	add(id, -n)
	return got

## 買武器、盾或護具
func buy(id: String) -> bool:
	var price: int = (Wear.DEFS if Wear.DEFS.has(id) else Items.GEAR)[id].price
	if count(id) > 0 or coin < price:
		return false
	coin -= price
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

## 換護具，空的是換回冒險者服
func put_on(id: String) -> void:
	if id == "" or owns(id):
		wear = id
		changed.emit()

## 換主武器，或換成特殊角色的技能樹（要會，也要有那把武器）
func equip(id: String) -> void:
	if can_equip(id):
		growth.pick(id)

func can_equip(id: String) -> bool:
	return Arts.W.has(id) and owns(Arts.base(id)) and Heroes.can_hold(who, Arts.base(id)) and (not Arts.CAST.has(id) or growth.known.has(id))

## 換角色。手上那把是這個種族拿不了的，就換成手邊別的，原本那把留著
func play_as(id: String) -> void:
	who = id
	if can_equip(growth.main):
		return
	if not Weapons.DEFS.keys().any(can_equip):
		bag.dao = 1
	growth.pick(_spare())

## 一模一樣的另一份，怎麼動都不影響原本這份
func twin() -> PlayerProfile:
	var p := hero()
	p.from_dict(to_dict().duplicate(true))
	return p

## 換副手。空的是不拿；短劍配短劍是本來就有的一對
func equip_off(id: String) -> void:
	if id == "" or owns(id):
		growth.set_off(id)

func to_dict() -> Dictionary:
	return {"name": name, "level": level, "xp": xp, "attr_pts": attr_pts, "attrs": attrs, "bag": bag, "made": made, "notes": notes, "wounds": wounds, "wear": wear, "coin": coin, "growth": growth.to_dict()}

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
	var mine := Saved.map(d, "made")
	made = {}
	for k in mine:
		if Items.PACK.has(k):
			made[k] = maxi(0, Saved.num(mine, k, 0))
	_tidy()
	var learnt := Saved.map(d, "notes")
	for k in learnt:
		if learnt[k] is Array and Craft.check(learnt[k]).get("make", "") == k:      # 配方改過的，照新的規則對不上就不留
			notes[k] = learnt[k]
	wounds.clear()
	var hurt := Saved.map(d, "wounds")
	for k in hurt:
		var id: String = Wounds.OLD.get(k, k)
		var w := Wounds.read(id, hurt[k])
		if not w.is_empty():
			wounds[id] = w
	wear = Saved.text(d, "wear", "")
	if not Wear.DEFS.has(wear) or wear != "" and not owns(wear):
		wear = ""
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
	if not owns(weapon()):
		growth.pick(_spare())
	if growth.off() != "" and growth.off() != weapon() and not owns(growth.off()):
		growth.set_off("")

## 手邊隨便一把有的武器，先挑刀
func _spare() -> String:
	var l := Weapons.DEFS.keys().filter(can_equip)
	return "dao" if owns("dao") or l.is_empty() else l[0]

## 0.10 以前的存檔沒有熟練度：當時帶著的兩把武器從角色等級開始，拿在手上的那把當主武器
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
	if Saved.flag(d, "shield_on") and owns("shield"):
		growth.set_off("shield")
		if not growth.fits(growth.slots()[0]):      # 刀一開始只會拔刀斬，拿著盾就一招都放不出來
			growth.set_off("")
