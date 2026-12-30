class_name Wear
## 身上穿的護具。挨打的那一下也分砍、刺、砸，和打敵人是同一條規則（Matchup）：護具固定擋掉幾成，怕的那一種再多五成。
## 沒買護具的人穿的是冒險者服，和沒有護具以前一模一樣：不擋傷害、不佔負重，也沒有特別怕的。
## flesh 是外面那一層算哪一種（韌怕刺、硬怕砸），guard 是擋掉幾成，w 是重量，price 是售價（銅露恩），
## tire 是翻滾多耗、耐力慢回幾成：穿全套鋼甲跑步，花的力氣差不多是平常的 1.9 倍（Askew 等人 2012 年的跑步機實測），遊戲裡沒有罰那麼重
## 皮甲和鎖子甲被刺等於沒穿，鐵甲被砸還能少四分之一。數字用自動操作打巨熊調過，愈重愈安全、打得愈久

const DEFS := {
	"": {"flesh": "", "guard": 0.0, "w": 0, "price": 0, "tire": 0.0},
	"leather": {"flesh": "tough", "guard": 0.2, "w": 5, "price": 140, "tire": 0.0},
	"mail": {"flesh": "tough", "guard": 0.33, "w": 10, "price": 260, "tire": 0.1},
	"plate": {"flesh": "hard", "guard": 0.5, "w": 16, "price": 420, "tire": 0.2},
}
const PLAIN := "冒險者服"
const HOLE := {"tough": "刺穿", "hard": "砸凹"}      ## 被打中怕的那一種，頭上跳的字

## 敵人和機關的哪一招算哪一種。拿武器的敵人之後自己在 info 裡帶 way
const BLOW := {
	"bite": "cut", "leap": "cut", "swipe": "cut",          # 咬住會甩頭撕扯，熊爪是一排刀
	"gore": "stab", "dive": "stab", "spike": "stab",       # 獠牙、蝙蝠的尖牙、地上竄出來的結晶
	"charge": "bash", "slam": "bash", "drop": "bash", "wave": "bash",
}

const RULE := "狼咬和熊爪算砍；獠牙、尖牙、結晶算刺；衝撞、重踏、落石算砸。"

static func way(info: Dictionary) -> String:
	return info.get("way", BLOW.get(info.get("kind", ""), ""))

## 穿著 id 挨這一種攻擊，剩幾成傷害
static func mul(id: String, how: String) -> float:
	var d: Dictionary = DEFS[id]
	return minf(1.0, (1.0 - d.guard) * (Matchup.MORE if Matchup.fits(how, d.flesh) else 1.0))      # 再怎麼怕，也不會比沒穿更痛

static func icon_of(id: String) -> String:
	return "t-" + (id if id != "" else "cloth")

static func name_of(id: String) -> String:
	return PLAIN if id == "" else Items.name_of(id)

## 「少受 50%，怕砸（只少 25%）」：選單、補給處共用的一行
static func note(id: String) -> String:
	var d: Dictionary = DEFS[id]
	if id == "":
		return "不擋傷害"
	var bad: String = Matchup.WEAK[d.flesh]
	var left := roundi((1.0 - mul(id, bad)) * 100.0)
	return "傷害少 %d%%，怕%s（%s）" % [roundi(d.guard * 100.0), Matchup.WAY[bad], "只少 %d%%" % left if left > 0 else "擋不住"]
