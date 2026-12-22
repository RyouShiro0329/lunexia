class_name Skills
## 技能與能力資料表。技能目前都是被動，各花 1 點技能點。

const SKILLS := {
	"combo": {"name": "連擊", "desc": "近戰輕擊的連段多一擊，最後一擊傷害 +30%。"},
	"guard": {"name": "鐵壁", "desc": "格擋消耗的耐力減少 30%。"},
	"parry": {"name": "見切", "desc": "完美格擋的判定時間多 0.08 秒。"},
	"light_foot": {"name": "身輕", "desc": "翻滾消耗的耐力減少 30%。"},
	"hunter": {"name": "獵手", "desc": "拉弓與裝填快 25%。"},
	"medic": {"name": "急救", "desc": "包紮快 35%，多回復 15 點生命。"},
	"execute": {"name": "處決", "desc": "攻擊暈眩或失衡的敵人，傷害再 +50%。"},
	"second_wind": {"name": "喘息", "desc": "每次擊殺回復 30 點耐力。"},
}
const ATTRS := {
	"vit": {"name": "體魄", "desc": "每點生命上限 +12"},
	"end": {"name": "耐力", "desc": "每點耐力上限 +10"},
	"str": {"name": "力量", "desc": "每點近戰傷害 +6%"},
	"dex": {"name": "技巧", "desc": "每點遠程傷害 +6%"},
}
const ATTR_PER_LEVEL := 2
const SKILL_PER_LEVEL := 1

static func xp_need(level: int) -> int:
	return 60 + 40 * level
