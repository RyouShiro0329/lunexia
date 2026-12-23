class_name Items
## 物品資料表。kind：weapon 武器、offhand 副手、consumable 消耗品、ammo 彈藥、material 材料

const DEFS := {
	"sword": {"name": "長劍", "kind": "weapon"},
	"dagger": {"name": "短劍", "kind": "weapon"},
	"greatsword": {"name": "雙手大劍", "kind": "weapon"},
	"dao": {"name": "打刀", "kind": "weapon"},
	"bow": {"name": "短弓", "kind": "weapon"},
	"crossbow": {"name": "輕弩", "kind": "weapon"},
	"musket": {"name": "魔石步槍", "kind": "weapon"},
	"shield": {"name": "盾", "kind": "offhand"},
	"bandage": {"name": "繃帶", "kind": "consumable", "desc": "蹲下包紮，回復生命。"},
	"salve": {"name": "礦工藥膏", "kind": "material", "desc": "礦工留在箱子裡的藥膏。帶在身上，繃帶每次多回復 10 點生命。"},
	"arrow": {"name": "箭", "kind": "ammo", "desc": "短弓用。"},
	"bolt": {"name": "弩箭", "kind": "ammo", "desc": "輕弩用。"},
	"bullet": {"name": "魔石彈", "kind": "ammo", "desc": "魔石步槍用。"},
	"tusk": {"name": "污染野豬獠牙", "kind": "material", "desc": "討伐的驗證部位，可向冒險者公會回報。"},
	"fang": {"name": "污染狼牙", "kind": "material", "desc": "泛著青光的犬齒。"},
	"wing": {"name": "污染蝙蝠翼", "kind": "material", "desc": "薄膜裡卡著魔礦粉塵。"},
	"core": {"name": "巨熊結晶核", "kind": "material", "desc": "從晶背巨熊背上取下的魔礦核心，仍在微微發光。"},
	"hide": {"name": "污染野豬皮", "kind": "material", "desc": "之後可以拿來交易或製作。"},
}
## 補給品只能在村莊的補給處拿。step 一次拿幾個、w 每一份的重量、max 最多帶幾個
const PACK := {
	"bandage": {"step": 1, "w": 2, "max": 8, "note": "蹲下包紮，回復生命"},
	"arrow": {"step": 5, "w": 2, "max": 30, "note": "短弓用，五支一束"},
	"bolt": {"step": 5, "w": 2, "max": 20, "note": "輕弩用，五支一束"},
	"bullet": {"step": 2, "w": 2, "max": 16, "note": "魔石步槍用，兩發一包"},
}
const CAP := 20                  ## 補給品的負重上限

static func weight(d: Dictionary) -> int:
	var w := 0
	for k in PACK:
		w += ceili(float(d.get(k, 0)) / PACK[k].step) * PACK[k].w
	return w

## 新角色的起始物品（試玩版先全部給）
const STARTER := {"sword": 1, "greatsword": 1, "dagger": 1, "dao": 1, "bow": 1, "crossbow": 1, "musket": 1, "shield": 1}

static func name_of(id: String) -> String:
	return DEFS.get(id, {"name": id}).name
