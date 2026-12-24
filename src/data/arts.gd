class_name Arts
## 八種武器的技能樹與招式。資料在 src/data/arts/，一種武器一個檔；這裡讀進來、排位置、回答查詢。
## 名稱、效果、數值都是提案，主人可以改。
##
## 節點：[id, 名稱, 種類, 說明, 其他]。種類 p 被動、a 招式、c 核心、x 進階（把前面學過的某一招改掉）
##   被動的「其他」是效果清單 [[鍵, 標籤, 每級數值], ...]，說明裡的 {0}、{1} 會換成目前等級的數值
##   進階的「其他」是要改的那一招的 id，改了什麼寫在那一招的 xx 裡
## 通用頁固定 7 格、職業頁固定 13 格，順序見 COMMON_AT、JOB_AT，位置與連線由順序決定。
##
## 招式：cd 冷卻、st 耐力、mp 魔力、tag 標籤（被動照標籤加成）、need 需要什麼、t3 第 10 級多了什麼、seq 依序做的動作、
##   loop 整串重複 [平常幾次, 第 10 級幾次]、read 剛格擋或看破時不管冷卻，傷害乘上這個倍率
## 動作有 anim 就是揮砍（欄位同 Weapons，拳腳的動作在 Fists），有 pose 就是擺姿勢（ArtPoses）。共同欄位：
##   dur 全長、cancel 幾秒後可以接下一招、aim 出手前轉向、inv 無敵 [起, 訖]、armor 挨打不中斷、through 穿過敵人、sheathed 刀在鞘裡、
##   left 用左手（動作左右對調）、rep 重複 [平常, 第 10 級]、again 跳回第幾個動作一起重複 [平常幾輪, 第 10 級幾輪, 第幾個]、ev 事件 [時間, 名稱, 參數, 最低段數或 "x"]、tick 每隔幾秒做一次 [間隔, 名稱, 參數]、
##   guard 架式（counter 反擊、wall 擋、soak 吸收、spear 架槍）、hit_to 被打中跳到第幾個、miss_to 沒事發生跳到第幾個、end 做完就結束、
##   release 再按一次提早放、walk 可以走多快、hover 浮在多高、hang 在空中慢慢落下、gloom 四周變暗、onland 落地時的事件、
##   chant 詠唱的咒文（長度受詠唱速度影響）、hold 抓著的敵人放在哪裡 [前, 上]、
##   only 有條件才做的動作：3 是第 10 級、"x" 是學了進階、"-x" 是還沒學進階（有 hit_to、miss_to 的招式不能用，編號會跑掉）、
##   x3 第 10 級時換掉的欄位、xx 學了進階時換掉的欄位
## 命中欄位：dmg、heavy、blunt、stun 暈眩、knock 擊退（負的是拉近）、lift 浮空、slow 緩慢、root 定身、
##   burn 燃燒、bleed 流血、crack 破甲、mark 標記（以上都是秒數）、skull 打頭骨的倍率、back 背後的倍率、vs 打暈眩或浮空敵人的倍率
##
## 被動的鍵（標籤空白＝不限；light 普攻、heavy 重擊、其他是招式的標籤）。數值是每級加多少，除了另外註明的都是 %：
##   dmg 傷害、crit 會心率、vs 對某種狀態的敵人（stun lift slow root bleed crack burn mark back boss）、rage 每打中一下疊一層（最多十層）、
##   far 八公尺外、near 貼身、still 站定、dodge 看破後三秒內、read 格擋或看破後的下一招、flow 完美格擋或看破後的下一次拔刀（而且免蓄勢）、
##   cd 冷卻縮短、st 耐力消耗減少、mpc 魔力消耗減少、mp 魔力回復、regen 耐力回復、core 核心集氣、cast 詠唱速度、draw 拉弓速度、run 跑速、reach 普攻距離、
##   roll 翻滾耗耐力減少、guard 格擋耗耐力減少、parry 完美格擋的時間（毫秒）、cut 受傷減少、armor 出這類招式時受傷減少、tough 出這類招式時不會被打斷（有就算）、
##   stun 暈眩時間、skull 打頭骨的折減減少、bleed 與 burn 命中時附加的機率、buff_t 增益時間、combo 輕擊多一下而且那一下傷害、
##   kill 擊殺回復耐力（點）、hp 擊殺回復生命（點）、thorn 擋下時反傷（點）、
##   affinity 普通的箭輪流帶上火、風、冰而且傷害增加、brawl 法杖的輕擊改成拿杖打人（有就算）

const FILES := {
	"dao": preload("res://src/data/arts/dao.gd"),
	"sword": preload("res://src/data/arts/sword.gd"),
	"greatsword": preload("res://src/data/arts/greatsword.gd"),
	"spear": preload("res://src/data/arts/spear.gd"),
	"dagger": preload("res://src/data/arts/dagger.gd"),
	"bow": preload("res://src/data/arts/bow.gd"),
	"fist": preload("res://src/data/arts/fist.gd"),
	"staff": preload("res://src/data/arts/staff.gd"),
}
const Mage := preload("res://src/data/arts/mage.gd")
const ORDER := ["dao", "sword", "greatsword", "spear", "dagger", "bow", "fist", "staff"]
const GATE := [1, 15, 30, 70, 120]       ## 每個階段要多少熟練度（主人 2026-12-23 暫定）
const STAGE := ["通用", "選職業", "一轉", "二轉", "三轉"]
const COL := [Color("9aa07a"), Color("8fa35c"), Color("6ba3c4"), Color("cf6a5d"), Color("a886cf")]
const KIND := {"p": "被動", "a": "招式", "c": "核心技能", "x": "進階"}
const TOP := {"p": 10, "a": 10, "c": 10, "x": 5}
const MAX_LV := 150                      ## 熟練度目前的上限
## [階段, 橫向 0~4, 該階段第幾列, 前置（學會其中一個就行）]
const COMMON_AT := [[0, 2, 0, []], [0, 1, 1, [0]], [0, 3, 1, [0]], [0, 0, 2, [1]], [0, 4, 2, [2]], [0, 1, 3, [1, 3]], [0, 3, 3, [2, 4]]]
const JOB_AT := [[1, 2, 0, []], [1, 1, 1, [0]], [1, 3, 1, [0]], [1, 2, 2, [1, 2]],
	[2, 1, 0, [1, 3]], [2, 3, 0, [2, 3]], [2, 2, 1, [4, 5]],
	[3, 2, 0, [6]], [3, 1, 1, [7]], [3, 3, 1, [7]],
	[4, 1, 0, [8]], [4, 3, 0, [9]], [4, 2, 1, [10, 11]]]

## 副手。拿在左手，按副手鍵做一個動作就回到主武器
const OFFS := {
	"": {"name": "不拿", "icon": "off-none", "cd": 5.0, "say": "兩手握同一把武器，傷害 +10%。"},
	"shield": {"name": "盾", "icon": "w-shield", "cd": 5.0, "say": "撞暈眼前的敵人。格擋最省力。"},
	"sword": {"name": "單手劍", "icon": "w-sword", "cd": 3.0, "say": "左手補一劍，傷害最高。"},
	"dagger": {"name": "短劍", "icon": "w-dagger", "cd": 4.0, "say": "擲出去，打得到天上的敵人。完美格擋的時間也長一點。"},
}
## 不拿副手（或雙手武器）時，副手鍵的動作
const BUTT := {
	"dao": ["柄擊", "用刀柄尾端撞開眼前的敵人。"], "sword": ["柄擊", "用劍柄尾端撞開眼前的敵人。"], "greatsword": ["柄擊", "用劍柄尾端撞開眼前的敵人。"],
	"spear": ["槍尾掃", "倒轉槍桿，掃開貼上來的敵人。"], "dagger": ["肘擊", "貼上去補一肘。"], "bow": ["踢開", "一腳踢開貼上來的敵人。"],
	"fist": ["蹬腿", "一腳蹬開眼前的敵人。"], "staff": ["杖尾戳", "用杖尾戳開貼上來的敵人。"],
}
## 增益：name 顯示的名稱、dmg 傷害 +%、spd 速度 +%、draw 拉弓速度 +%、cut 受傷 -%、tough 挨打不中斷、
##   blade 武器附上的屬性（連段最後一下放出劍氣）、el 身上冒什麼顏色的粒子
const BUFF := {
	"hard": {"name": "強體", "cut": 50, "tough": true, "el": "gold"},
	"flow": {"name": "借勢：拔刀免蓄勢"},
	"read": {"name": "看穿：下一招加成"},
	"edge": {"name": "附刃", "blade": "moon"},
	"gust": {"name": "風刃", "blade": "wind"},
	"flame": {"name": "炎刃", "blade": "fire"},
	"breeze": {"name": "乘風", "spd": 25, "dmg": 12, "el": "wind"},
	"rock": {"name": "岩鎧", "cut": 45, "tough": true, "el": "earth"},
	"hide": {"name": "潛影"},
	"cry": {"name": "戰吼", "dmg": 25, "tough": true, "el": "fire"},
	"hunt": {"name": "狩獵時刻", "dmg": 30, "spd": 25, "draw": 60, "el": "gold"},
	"focus": {"name": "凝神", "dmg": 40, "draw": 30, "el": "gold"},
	"shade": {"name": "影舞：影子跟著出手", "el": "dark"},
	"wrap": {"name": "風鎧", "cut": 25, "spd": 15, "el": "wind"},
	"iron": {"name": "鐵身", "cut": 35, "tough": true, "el": "gold"},
	"veil": {"name": "水幕", "cut": 35, "el": "water"},
}

const PERK_ICON := {"dmg": "atk", "crit": "i-crit", "vs": "i-vs", "rage": "i-rage", "far": "i-far", "near": "i-near", "still": "i-still", "dodge": "i-dodge", "read": "s-half", "flow": "flow",
	"cd": "i-cd", "st": "breath", "mpc": "i-mp", "mp": "i-mp", "regen": "breath", "core": "i-core", "cast": "i-cast", "draw": "i-draw", "run": "foot", "reach": "p-reach", "roll": "foot", "guard": "s-guard",
	"parry": "block", "cut": "i-cut", "armor": "i-cut", "tough": "i-cut", "stun": "i-stun", "skull": "i-skull", "bleed": "i-bleed", "burn": "i-burn", "buff_t": "i-time", "combo": "chain",
	"kill": "i-hp", "hp": "i-hp", "thorn": "s-guard", "affinity": "i-tri", "brawl": "atk"}
const TAG_ICON := {"iai": "sheath", "core": "i-core", "fire": "i-burn", "water": "t-water", "earth": "t-earth", "wind": "t-wind", "moon": "t-moon", "qi": "t-qi", "grab": "t-grab", "throw": "k-throw",
	"dash": "t-dash", "thrust": "t-thrust", "wave": "t-wave", "chant": "i-cast", "trap": "b-trap", "air": "i-lift", "spirit": "t-spirit", "shade": "k-hide", "shield": "w-shield", "half": "s-half", "ice": "t-water"}

static var W := {}                       ## 武器 -> {name, icon, say, jobs, nodes{id}, order[], arts{id}}

static func _static_init() -> void:
	for w in ORDER:
		var src: Script = FILES[w]
		var o := {"id": w, "jobs": [], "nodes": {}, "order": [], "arts": {}}
		o.merge(src.INFO)
		_put(o, src.COMMON, COMMON_AT, -1)
		for j in src.JOBS.size():
			var job: Dictionary = src.JOBS[j]
			var l: Array = (Mage.NODES + job.nodes) if job.get("mage", false) else job.nodes
			_put(o, l, JOB_AT, j)
			o.jobs.append({"names": job.names, "say": job.say, "icon": l[3][0]})
		var arts := {}
		if src.JOBS.any(func(j): return j.get("mage", false)):
			arts.merge(Mage.ARTS)
		arts.merge(src.ARTS, true)      # 自己有寫的就用自己的
		for id in arts:
			var a: Dictionary = _fold(arts[id], w)
			a.id = id
			a.tag = Array(a.get("tag", "").split(" ", false))
			if o.nodes[id].kind == "c":
				a.tag.append("core")
			o.arts[id] = a
		W[w] = o

static func _put(o: Dictionary, l: Array, at: Array, job: int) -> void:
	assert(l.size() == at.size(), "%s 第 %d 個職業的節點數不對：%d" % [o.id, job, l.size()])
	for i in l.size():
		var n: Array = l[i]
		var d := {"id": n[0], "name": n[1], "kind": n[2], "say": n[3], "job": job, "stage": at[i][0], "x": at[i][1], "row": at[i][2], "pre": at[i][3].map(func(k): return l[k][0]), "fx": [], "of": ""}
		if n[2] == "p":
			d.fx = n[4]
		elif n[2] == "x":
			d.of = n[4]
		o.nodes[d.id] = d
		o.order.append(d.id)

## 複製一份招式資料；共用的魔劍士招式裡，寫成 {"dao": …, "sword": …} 的值各武器挑自己的，沒寫到的就沒有這個欄位
static func _fold(v, w: String):
	if v is Dictionary:
		var d := {}
		for k in v:
			var x = v[k]
			if x is Dictionary and x.keys().any(func(q): return q in ["dao", "sword", "greatsword"]):
				if x.has(w):
					d[k] = _fold(x[w], w)
			else:
				d[k] = _fold(x, w)
		return d
	if v is Array:
		var l := []
		for x in v:
			if x is Array and x.size() == 4 and x[3] is String and x[3].begins_with("x:"):
				if x[3].substr(2) != w:
					continue
				x = [x[0], x[1], x[2], "x"]
			l.append(_fold(x, w))
		return l
	return v

static func has_art(w: String, id: String) -> bool:
	return W[w].arts.has(id)

static func art(w: String, id: String) -> Dictionary:
	return W[w].arts.get(id, {})

static func node(w: String, id: String) -> Dictionary:
	return W[w].nodes.get(id, {})

## 圖示：招式各有各的，進階用原本那一招的，被動照效果共用
static func icon_of(w: String, id: String) -> String:
	var n: Dictionary = W[w].nodes[id]
	if n.kind == "x":
		return n.of
	if n.kind != "p":
		return id
	var f: Array = n.fx[0]
	if f[0] in ["dmg", "crit"] and TAG_ICON.has(f[1]):
		return TAG_ICON[f[1]]
	return PERK_ICON.get(f[0], "i-vs")

static func name_of(w: String, id: String) -> String:
	return W[w].nodes[id].name if W[w].nodes.has(id) else ""

## 這一頁的節點。job 是 -1 就是通用頁
static func page(w: String, job: int) -> Array:
	return W[w].order.filter(func(id): return W[w].nodes[id].job == job)

## 這一頁的招式與核心
static func moves(w: String, job: int) -> Array:
	return page(w, job).filter(func(id): return W[w].nodes[id].kind in ["a", "c"])

## 熟練度 lv 時走到第幾階段
static func stage_at(lv: int) -> int:
	var s := 0
	for i in GATE.size():
		if lv >= GATE[i]:
			s = i
	return s

## 熟練度 lv 時的職業名稱，還沒選就是空的
static func job_name(w: String, job: int, lv: int) -> String:
	return W[w].jobs[job].names[clampi(stage_at(lv) - 1, 0, 3)] if job >= 0 else ""

## 招式強化到第幾段：5 級第二段、10 級第三段
static func tier(lv: int) -> int:
	return 3 if lv >= 10 else (2 if lv >= 5 else 1)

static func power(lv: int) -> float:
	return 1.0 + 0.06 * (lv - 1)

## 說明文字，把 {0} 換成等級 lv 的數值
static func say_at(n: Dictionary, lv: int) -> String:
	var s: String = n.say
	for i in n.fx.size():
		s = s.replace("{%d}" % i, num(n.fx[i][2] * lv))
	return s

static func num(v: float) -> String:
	return str(roundi(v)) if absf(v - roundf(v)) < 0.01 else str(snappedf(v, 0.01))
