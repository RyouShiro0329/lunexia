class_name Skills
## 角色等級與屬性。武器的熟練度、職業與技能點另外算，見 Growth。

const ATTRS := {
	"vit": {"name": "體魄", "desc": "每點生命上限 +12"},
	"end": {"name": "耐力", "desc": "每點耐力上限 +10"},
	"str": {"name": "力量", "desc": "每點近戰傷害 +6%"},
	"dex": {"name": "技巧", "desc": "每點箭與投擲的傷害 +6%"},
	"spi": {"name": "精神", "desc": "每點法術與劍氣的傷害 +6%，魔力回復 +3%"},
}
const ATTR_PER_LEVEL := 2

static func xp_need(level: int) -> int:
	return 60 + 40 * level
