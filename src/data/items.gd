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
	"arrow": {"name": "箭", "kind": "ammo", "desc": "短弓用。"},
	"bolt": {"name": "弩箭", "kind": "ammo", "desc": "輕弩用。"},
	"bullet": {"name": "魔石彈", "kind": "ammo", "desc": "魔石步槍用。"},
	"tusk": {"name": "污染野豬獠牙", "kind": "material", "desc": "討伐的驗證部位，可向冒險者公會回報。"},
	"hide": {"name": "污染野豬皮", "kind": "material", "desc": "之後可以拿來交易或製作。"},
}
## 每次出發時補滿的數量
const SUPPLY := {"bandage": 3, "arrow": 20, "bolt": 10, "bullet": 8}
## 新角色的起始物品（試玩版先全部給）
const STARTER := {"sword": 1, "greatsword": 1, "dagger": 1, "dao": 1, "bow": 1, "crossbow": 1, "musket": 1, "shield": 1}

static func name_of(id: String) -> String:
	return DEFS.get(id, {"name": id}).name
