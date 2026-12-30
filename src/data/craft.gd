class_name Craft
## 三格合成：放一到三樣材料，照材料的特性對配方。順序不影響，同一格的角色換別的材料也行（沒有蜂蜜可以用雲莓）。
## 配方之間不能有兩可，改這裡之後跑 --trial=med 會把所有放法列一遍檢查。

## 材料 -> 特性。畫面上照這個字寫，所以特性直接用中文
const TRAITS := {
	"bog": ["吸水", "柔軟"],
	"twig": ["直硬", "乾柴"],
	"bark": ["薄片", "引火"],
	"resin": ["黏", "耐燒"],
	"berry": ["甜"],
	"hide": ["生皮"],
	"pelt": ["生皮"],
	"tusk": ["尖"],
	"salt": ["鹹"],
	"honey": ["甜", "黏"],
	"bone": ["直硬", "輕韌"],
	"bladder": ["擠水"],
	"horn": ["裝水"],
	"thong": ["能綁"],
}
## 做得出來的東西 -> 要哪幾種特性、一次做幾個、為什麼這樣就行（老獵人的說法）
const RECIPES := {
	"thong": {"need": ["生皮", "鹹"], "n": 4, "say": "鹽把水吸走，皮就不會爛。割成條，泡濕了綁，乾了自己收緊。"},
	"moss": {"need": ["吸水", "能綁"], "n": 1, "say": "苔會喝血，綁緊了就不流。"},
	"flask": {"need": ["擠水", "鹹"], "n": 1, "say": "髒東西不沖掉，傷口就不肯合。水要帶點鹹。"},
	"splint": {"need": ["輕韌", "能綁", "柔軟"], "n": 1, "say": "皮會自己收，骨頭就不敢動。底下記得墊軟的。"},
	"stick": {"need": ["乾柴", "能綁", "柔軟"], "n": 1, "say": "沒有鯨骨，兩根直的枝子也撐得住。"},
	"tonic": {"need": ["裝水", "甜", "鹹"], "n": 1, "say": "流了血，要喝甜的，也要喝鹹的。"},
	"char": {"need": ["裝水", "乾柴", "引火"], "n": 1, "say": "柴燒成炭，磨碎了沖水喝。炭會把肚子裡的毒吸住。"},
	"balm": {"need": ["黏", "薄片", "能綁"], "n": 1, "say": "黏的東西把燒傷封住，髒東西就進不去。樺樹皮折成盒子裝，綁緊了才不會漏。"},
	"kit": {"need": ["乾柴", "耐燒", "生皮"], "n": 1, "say": "乾柴起火，樹脂讓火燒得久，皮子撐起來擋風擋雨。"},
	"arrow": {"need": ["乾柴", "尖", "薄片"], "n": 10, "say": "桿要直，頭要尖，尾巴貼上薄片才飛得正。"},
}
const LACK := {
	"吸水": "還差會吸水的東西。", "柔軟": "會磨破皮，底下還差墊的軟東西。", "直硬": "還差又直又硬的東西。", "乾柴": "還差一根乾的木頭。",
	"薄片": "還差輕薄的片。", "引火": "點不著，還差好引火的東西。", "黏": "還差會黏的東西。", "耐燒": "一下就燒完了，還差耐燒的東西。",
	"甜": "還差甜的。", "生皮": "還差一張生皮。", "尖": "還差尖的東西。", "鹹": "還差一點鹹的。",
	"輕韌": "還差撐得住又不重的東西。", "擠水": "沒辦法擠出水來，還差能擠的東西。", "裝水": "沒有東西裝，還差能裝水的。", "能綁": "鬆鬆的，還差能綁的東西。",
}
const NOTHING := "這幾樣湊不出東西。"
const SLOTS := 3
const TIME := 2.0                ## 做一次要幾秒

## 這幾樣放在一起會怎樣：{"make": 做得出什麼}、{"lack": 少了哪種特性}、{"extra": 多了哪一樣}，兩個都有就是放錯一樣；都不像就是空的
static func check(mix: Array) -> Dictionary:
	if mix.is_empty() or mix.size() > SLOTS or mix.any(func(k): return not (k is String) or not TRAITS.has(k)):
		return {}
	var out := {}
	var off := 9
	for id in RECIPES:
		var need: Array = RECIPES[id].need
		var got := _match(mix, need)      # 每一種特性由第幾格頂上，-1 是沒有
		var miss: int = got.count(-1)
		var more: int = mix.size() - need.size() + miss
		if miss == 0 and more == 0:
			return {"make": id}
		if miss > 1 or more > 1 or miss == need.size() or miss * 2 + more >= off:      # 多一樣最接近，再來少一樣，最後是放錯一樣
			continue
		off = miss * 2 + more
		out = {"near": id}
		if miss == 1:
			out.lack = need[got.find(-1)]
		if more == 1:
			out.extra = mix[range(mix.size()).filter(func(i): return not got.has(i))[0]]
	return out

## 把材料分給各個特性，能對上越多越好
static func _match(mix: Array, need: Array, i: int = 0, used: Array = []) -> Array:
	if i == need.size():
		return []
	var best := [-1] + _match(mix, need, i + 1, used)
	for j in mix.size():
		if not used.has(j) and TRAITS[mix[j]].has(need[i]):
			var g := [j] + _match(mix, need, i + 1, used + [j])
			if g.count(-1) < best.count(-1):
				best = g
	return best

## 沒做成時跟玩家說什麼
static func hint(mix: Array) -> String:
	if mix.is_empty():
		return "點材料，放進三個格子裡。"
	var r := check(mix)
	if r.has("make"):
		return RECIPES[r.make].say
	var s := ""
	if r.has("extra"):
		s = "%s用不上。" % Items.DEFS[r.extra].name
	if r.has("lack"):
		s += LACK[r.lack]
	return s if s != "" else NOTHING

## 身上的材料夠做幾份
static func times(mix: Array, bag: Dictionary) -> int:
	var n := 99
	for k in mix:
		n = mini(n, int(bag.get(k, 0)) / mix.count(k))
	return n if not mix.is_empty() else 0

static func enough(mix: Array, bag: Dictionary) -> bool:
	return times(mix, bag) > 0

## 照筆記上次的放法找材料，那一樣用完了就換別的能頂的。湊不齊是空的
static func fill(id: String, note: Array, bag: Dictionary) -> Array:
	var l: Array = []
	for t in RECIPES[id].need:
		var can: Array = (note + TRAITS.keys()).filter(func(k): return TRAITS[k].has(t) and bag.get(k, 0) > l.count(k))
		if can.is_empty():
			return []
		l.append(can[0])
	return l

## 湊不齊的話，第一樣缺的是哪種特性
static func short(id: String, bag: Dictionary) -> String:
	for t in RECIPES[id].need:
		if not TRAITS.keys().any(func(k): return TRAITS[k].has(t) and bag.get(k, 0) > 0):
			return t
	return ""

## 做得出來、又用得到這樣材料的東西
static func uses(id: String) -> Array:
	return RECIPES.keys().filter(func(k): return RECIPES[k].need.any(func(t): return TRAITS[id].has(t)))
