class_name Heroes
## 可以選的角色。代號會存進設定；連線時用 ORDER 裡排第幾個來說是誰，所以新的一律加在最後面。
## race 是種族，no 是這一族拿不了的武器，dodge 是閃避鍵做的動作（沒寫就是翻滾），say 寫在選角色的畫面上。role 是只有多人連線能選的（單人時麥琪是同伴）。

const FIRST := "ryohaku"
const RACES := {
	"fox": {"name": "狐人", "no": ["staff"], "say": "不能施法，拿不了法杖；魔石自己出力的魔導具可以用。"},
	"wolf": {"name": "狼人", "no": ["staff"], "say": "不能施法，拿不了法杖；魔石自己出力的魔導具可以用。"},
	"bull": {"name": "米諾陶斯", "no": ["staff"], "dodge": "鐵山靠", "say": "不能施法，拿不了法杖。不會翻滾，閃避鍵是「鐵山靠」：用肩背撞開敵人，撞的時候打不斷、受傷少三成，但是躲不掉攻擊。"},
}
const TEACH := {      # 鐵山靠躲不掉攻擊，這幾句不能只換名字
	"或翻滾閃開": "或用鐵山靠硬撞過去",
	"翻滾閃過攻擊會放慢時間": "鐵山靠打不斷、受傷少三成，但是躲不掉攻擊",
}
const ORDER := ["ryohaku", "maggie", "X2", "X3", "Q2", "Q3", "K2", "K3"]
const DEFS := {
	"ryohaku": {"name": "了白", "say": "九種武器都能用，張得開魔眼。"},
	"maggie": {"name": "麥琪", "multi": true, "say": "九種武器都能用。單人遊戲時她是同伴，多人連線才能選。"},
	"X2": {"name": "狐人男生", "race": "fox"},
	"X3": {"name": "狐人女生", "race": "fox"},
	"Q2": {"name": "狼人男生", "race": "wolf"},
	"Q3": {"name": "狼人女生", "race": "wolf"},
	"K2": {"name": "米諾陶斯男生", "race": "bull"},
	"K3": {"name": "米諾陶斯女生", "race": "bull"},
}

## 沒有這個角色就用了白（讀到別的版本的存檔、連到別的版本的人）
static func valid(id: String) -> String:
	return id if DEFS.has(id) else FIRST

## 單人遊戲實際上用誰：只有多人能選的換成了白
static func solo(id: String) -> String:
	return FIRST if DEFS[valid(id)].get("multi", false) else valid(id)

static func name_of(id: String) -> String:
	return DEFS[valid(id)].name

static func race(id: String) -> Dictionary:
	return RACES.get(DEFS[valid(id)].get("race", ""), {})

static func say(id: String) -> String:
	return DEFS[valid(id)].get("say", race(id).get("say", ""))

## 操作說明裡的「翻滾」換成這個角色真正會做的動作
static func teach(id: String, text: String) -> String:
	var d: String = race(id).get("dodge", "")
	if d == "":
		return text
	for k in TEACH:
		text = text.replace(k, TEACH[k])
	return text.replace("翻滾", d)

static func can_hold(id: String, weapon: String) -> bool:
	return not weapon in race(id).get("no", [])

## 連線時用編號說是誰
static func index(id: String) -> int:
	return ORDER.find(valid(id))

static func at(i: int) -> String:
	return ORDER[i] if i >= 0 and i < ORDER.size() else FIRST
