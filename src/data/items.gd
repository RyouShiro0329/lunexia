class_name Items
## 物品資料表。kind：weapon 武器、offhand 副手、consumable 消耗品、ammo 彈藥、material 材料

const DEFS := {
	"sword": {"name": "長劍", "kind": "weapon"},
	"dagger": {"name": "短劍", "kind": "weapon"},
	"greatsword": {"name": "雙手大劍", "kind": "weapon"},
	"dao": {"name": "打刀", "kind": "weapon"},
	"bow": {"name": "短弓", "kind": "weapon"},
	"spear": {"name": "長槍", "kind": "weapon"},
	"fist": {"name": "拳套", "kind": "weapon"},
	"staff": {"name": "法杖", "kind": "weapon"},
	"relic": {"name": "魔導具", "kind": "weapon"},
	"shield": {"name": "盾", "kind": "offhand"},
	"bandage": {"name": "繃帶", "kind": "consumable", "desc": "蹲下包紮，回復生命。"},
	"salve": {"name": "礦工藥膏", "kind": "material", "desc": "礦工留在箱子裡的藥膏。帶在身上，繃帶每次多回復 10 點生命。"},
	"arrow": {"name": "箭", "kind": "ammo", "desc": "短弓用。"},
	"tusk": {"name": "污染野豬獠牙", "kind": "material", "desc": "公會認定的野豬驗證部位。"},
	"fang": {"name": "污染狼的耳與尾尖", "kind": "material", "desc": "公會認定的狼類驗證部位。"},
	"wing": {"name": "污染蝙蝠翼", "kind": "material", "desc": "驗證部位。薄膜裡卡著魔礦粉塵。"},
	"claw": {"name": "巨熊的爪與牙", "kind": "material", "desc": "公會認定的熊類驗證部位。"},
	"core": {"name": "巨熊結晶核", "kind": "material", "desc": "從晶背巨熊體內取出的深紅結晶，仍在微微發光。"},
	"pelt": {"name": "污染狼皮", "kind": "material", "desc": "毛厚，北方以外的商人搶著要。"},
	"bearskin": {"name": "晶背巨熊皮", "kind": "material", "desc": "一張就半個人重。"},
	"hide": {"name": "污染野豬皮", "kind": "material", "desc": "北方毛皮賣得掉，就是重。"},
}
## 補給品只能在村莊的補給處買。step 一次拿幾個、w 每一份的重量、max 最多帶幾個、price 一個多少銅露恩
const PACK := {
	"bandage": {"step": 1, "w": 2, "max": 8, "price": 4, "note": "蹲下包紮，回復生命"},
	"arrow": {"step": 10, "w": 2, "max": 60, "price": 1, "note": "短弓用，十支一束"},
}
## 武器與盾：重量、在補給處的售價
const GEAR := {
	"dao": {"w": 4, "price": 120},
	"bow": {"w": 3, "price": 90},
	"dagger": {"w": 2, "price": 60},
	"sword": {"w": 4, "price": 120},
	"shield": {"w": 5, "price": 80},
	"fist": {"w": 2, "price": 80},
	"spear": {"w": 6, "price": 160},
	"staff": {"w": 4, "price": 200},
	"relic": {"w": 3, "price": 260},
	"greatsword": {"w": 8, "price": 280},
}
## 已經從遊戲拿掉的東西，舊存檔裡有的就照這個價錢退錢
const REFUND := {"crossbow": 220, "musket": 500, "bolt": 2, "bullet": 5}
## 戰利品：重量、賣價。keep 是倒下時不會掉的
const LOOT := {
	"tusk": {"w": 2, "sell": 8},
	"fang": {"w": 1, "sell": 8},
	"wing": {"w": 1, "sell": 7},
	"hide": {"w": 4, "sell": 12},
	"pelt": {"w": 3, "sell": 15},
	"claw": {"w": 2, "sell": 40, "keep": true},
	"core": {"w": 8, "sell": 150, "keep": true},
	"bearskin": {"w": 12, "sell": 90},
}
## 剝取：每種魔物的屍體照順序可以下幾刀，[拿到什麼, 成功機率]。第一刀一定是驗證部位，
## 皮不一定完整。C 級以上（巨熊）照公會規定還要取結晶核
const CARVE := {
	"boar": [["tusk", 1.0], ["hide", 0.7]],
	"wolf": [["fang", 1.0], ["pelt", 0.6]],
	"bat": [["wing", 1.0]],
	"bear": [["claw", 1.0], ["core", 1.0], ["bearskin", 1.0]],
}
const CAP := 40                  ## 負重上限：隨身武器、補給、戰利品全部算在內
const START_COIN := 50           ## 新角色身上的錢（銅露恩）

## 補給品的重量
static func weight(d: Dictionary) -> int:
	var w := 0
	for k in PACK:
		w += ceili(float(d.get(k, 0)) / PACK[k].step) * PACK[k].w
	return w

## 補給品值多少錢。一個一個算，零頭才不會被湊整而白拿
static func price(d: Dictionary) -> int:
	var n := 0
	for k in PACK:
		n += int(d.get(k, 0)) * PACK[k].price
	return n

## 新角色的起始裝備，其他的要賺錢買
const STARTER := {"dao": 1, "bow": 1}

## 物品的圖示：武器與盾用武器那一套，其他的是 t- 加物品代號
static func icon_of(id: String) -> String:
	if Arts.W.has(id):
		return Arts.W[id].icon
	return "w-shield" if id == "shield" else "t-" + id

static func name_of(id: String) -> String:
	return DEFS.get(id, {"name": id}).name
