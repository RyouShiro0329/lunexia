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
	"hammer": {"name": "戰錘", "kind": "weapon"},
	"shield": {"name": "盾", "kind": "offhand"},
	"leather": {"name": "皮甲", "kind": "armor", "desc": "用熱水燙硬的厚牛皮，肩、肘、胸口補了鐵片。爪子抓不破，被撞也有得緩衝；尖的東西一刺就穿。"},
	"mail": {"name": "鎖子甲", "kind": "armor", "desc": "幾萬個鐵環一個扣一個。刀砍不開，尖的會從環中間鑽進去。重量幾乎都掛在肩上，翻滾和喘氣都比較吃力。"},
	"plate": {"name": "鐵甲", "kind": "armor", "desc": "一片一片照身形打出來的鋼板。砍和刺都會滑開；鈍的砸下去，鋼板凹進來，力道照樣傳到身上。穿著跑，很快就喘。"},
	"tonic": {"name": "蜜鹽角", "kind": "consumable", "desc": "獸角裝的蜂蜜鹽水。先回 10 點生命，再慢慢回 30 點，挨打也不會中斷。喝完角還在。"},
	"moss": {"name": "霜苔", "kind": "consumable", "desc": "曬乾壓緊的水苔，止血用。出血 II 直接好，出血 III 先穩住。"},
	"flask": {"name": "洗塵囊", "kind": "consumable", "desc": "獸囊裝的鹽水，用力一擠就有水柱，把傷口裡的髒東西沖掉。用完囊還在。"},
	"splint": {"name": "鯨骨夾", "kind": "consumable", "desc": "鯨骨片墊上水苔，用生皮條綁緊。皮乾了會自己收，把骨頭夾牢。"},
	"stick": {"name": "樹枝夾", "kind": "consumable", "desc": "沒有鯨骨時的替代品，用途一樣，要綁比較久。"},
	"char": {"name": "炭水角", "kind": "consumable", "desc": "獸角裝的炭粉水，解毒用。喝下去，炭會把肚子裡的毒吸住。喝完角還在。"},
	"balm": {"name": "長屋膏", "kind": "consumable", "desc": "樺樹皮盒裝的松脂膏，長屋裡家家都備著。敷在燒傷上，把空氣隔開。"},
	"arrow": {"name": "箭", "kind": "ammo", "desc": "短弓用。"},
	"tusk": {"name": "污染野豬獠牙", "kind": "material", "desc": "公會認定的野豬驗證部位。"},
	"fang": {"name": "污染狼的耳與尾尖", "kind": "material", "desc": "公會認定的狼類驗證部位。"},
	"wing": {"name": "污染蝙蝠翼", "kind": "material", "desc": "驗證部位。薄膜裡卡著魔礦粉塵。"},
	"claw": {"name": "巨熊的爪與牙", "kind": "material", "desc": "公會認定的熊類驗證部位。"},
	"core": {"name": "巨熊結晶核", "kind": "material", "desc": "從晶背巨熊體內取出的深紅結晶，仍在微微發光。"},
	"pelt": {"name": "污染狼皮", "kind": "material", "desc": "毛厚，北方以外的商人搶著要。"},
	"bearskin": {"name": "晶背巨熊皮", "kind": "material", "desc": "一張就半個人重。"},
	"hide": {"name": "污染野豬皮", "kind": "material", "desc": "北方毛皮賣得掉，就是重。"},
	"bog": {"name": "水苔", "kind": "material", "desc": "苔原和沼地邊上到處都是，踩下去會冒水。"},
	"twig": {"name": "樹枝", "kind": "material", "desc": "筆直的乾枝，折斷時聲音很脆。"},
	"bark": {"name": "樺樹皮", "kind": "material", "desc": "一撕就是一大片，下雨天也點得著。"},
	"resin": {"name": "樹脂", "kind": "material", "desc": "松樹受傷時流出來的，放久了變硬。"},
	"berry": {"name": "雲莓", "kind": "material", "desc": "夏天的沼地才有，熟了是金黃色。"},
	"salt": {"name": "海鹽", "kind": "material", "desc": "海邊曬的粗鹽。北方人醃肉、鞣皮都靠它。"},
	"honey": {"name": "蜂蜜", "kind": "material", "desc": "村裡買得到的一小罐。"},
	"bone": {"name": "鯨骨片", "kind": "material", "desc": "漁村削好的薄片，又直又韌。"},
	"bladder": {"name": "獸囊", "kind": "material", "desc": "洗乾淨吹乾的海豹胃囊。"},
	"horn": {"name": "獸角", "kind": "material", "desc": "挖空打磨過的牛角，獵人拿來裝水。"},
	"thong": {"name": "生皮條", "kind": "material", "desc": "抹過鹽的生皮割成的長條，泡濕了綁，乾了會收緊。"},
}
## 補給品只能在村莊的補給處買。step 一次拿幾個、w 每一份的重量、max 最多帶幾個、price 一個多少銅露恩
const PACK := {
	"tonic": {"step": 1, "w": 2, "max": 6, "price": 4, "note": "補生命，一口喝完，挨打不中斷"},
	"moss": {"step": 1, "w": 1, "max": 6, "price": 6, "note": "止血"},
	"flask": {"step": 1, "w": 3, "max": 3, "price": 10, "note": "沖洗又深又髒的傷口"},
	"splint": {"step": 1, "w": 3, "max": 3, "price": 12, "note": "固定骨折"},
	"char": {"step": 1, "w": 2, "max": 3, "price": 5, "note": "解毒"},
	"balm": {"step": 1, "w": 1, "max": 4, "price": 6, "note": "敷燒傷"},
	"arrow": {"step": 10, "w": 2, "max": 60, "price": 1, "note": "短弓用，十支一束"},
}
## 材料，和只能自己做的東西：幾份算一份重量、重量、在村裡買多少錢（0 是買不到，要自己採或自己做）
const MATS := {
	"bog": {"step": 5, "w": 1, "price": 0},
	"twig": {"step": 1, "w": 1, "price": 0},
	"bark": {"step": 5, "w": 1, "price": 0},
	"resin": {"step": 5, "w": 1, "price": 0},
	"berry": {"step": 5, "w": 1, "price": 0},
	"salt": {"step": 5, "w": 1, "price": 1},
	"honey": {"step": 5, "w": 1, "price": 1},
	"bone": {"step": 1, "w": 2, "price": 5},
	"bladder": {"step": 1, "w": 1, "price": 8},
	"horn": {"step": 1, "w": 1, "price": 2},
	"thong": {"step": 5, "w": 1, "price": 0},
	"stick": {"step": 1, "w": 3, "price": 0},
}
## 醫療物品。t 是要花幾秒，left 是用完會留下的容器
const CARE := {
	"tonic": {"t": 1.0, "left": "horn"},
	"moss": {"t": 1.5},
	"flask": {"t": 3.0, "left": "bladder"},
	"splint": {"t": 4.0},
	"stick": {"t": 6.0},
	"char": {"t": 1.5, "left": "horn"},
	"balm": {"t": 2.5},
}
const SIP := 10.0                ## 蜜鹽角一喝下去回多少生命
const SLOW := 30.0               ## 之後再慢慢回多少
const SLOW_T := 6.0              ## 分幾秒回完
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
	"hammer": {"w": 9, "price": 260},
}
## 已經從遊戲拿掉的東西，舊存檔裡有的就照這個價錢退錢
const REFUND := {"crossbow": 220, "musket": 500, "bolt": 2, "bullet": 5, "bandage": 4}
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
const CAP := 40                  ## 負重上限：隨身武器、護具、補給、戰利品全部算在內
const LIGHT := 16                ## 到這裡為止算輕裝：耐力恢復快一成，翻滾少耗一成
const START_COIN := 50           ## 新角色身上的錢（銅露恩）
const BACK := 3                  ## 自己做的東西退給補給處，只拿得回幾分之一的錢（主人 2026-12-25）

## 補給品的重量
static func weight(d: Dictionary) -> int:
	return _weigh(d, PACK)

static func _weigh(d: Dictionary, table: Dictionary) -> int:
	var w := 0
	for k in table:
		w += ceili(float(d.get(k, 0)) / table[k].step) * table[k].w
	return w

## 材料的重量
static func mats_weight(d: Dictionary) -> int:
	return _weigh(d, MATS)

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
