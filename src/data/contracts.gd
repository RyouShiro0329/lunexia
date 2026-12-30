class_name Contracts
## 委託資料表。公會委託所的公告欄列出這些，一次接一件。
## parts 是要交回的驗證部位與數量、kind 是要打的敵人、pay 是報酬（單位：銅露恩）。
## 等級依正典：F 級是跑腿與採集、E 級是污染狼、污染野豬，D 級是調查與群體，C 級是大型污染獸（要連結晶核一起交）。
## with 是接下後會一起去的 NPC（Companions 的編號），隊伍滿了就不來。
## once 是只做得成一次的（同一封信不會送第二遍），交付過就不再出現在公告欄，記在 PlayerProfile.errands。
## map 是這件委託在哪張地圖，沒寫的是獵場村。送東西的委託沒有 parts，寫 to（交給誰，地圖上那位村民的名字）與 aim（畫面上的目標）。
## source 是原本的主線，流程寫在 Quest；其他委託只看身上帶回多少驗證部位。

const DEFS := {
	"letter": {"name": "送信到漁港", "grade": "F", "map": "tsukika", "once": true, "place": "穗月村到漁港", "kind": "", "parts": {}, "to": "船主", "aim": "把信交給漁港的船主", "pay": 30, "note": "順著大路一直往南，會經過大瀑布和月霞城。不急，沿路走走。"},
	"bamboo": {"name": "討伐竹林野豬", "grade": "E", "map": "tsukika", "place": "野豬竹林", "kind": "boar", "parts": {"tusk": 3}, "pay": 40, "note": "在穗月村西南邊。牠們晚上會來翻田。皮厚，用刺的才刺得穿；正面的頭骨要用砸的。"},
	"ridge": {"name": "清剿狼嶺", "grade": "E", "map": "tsukika", "place": "狼嶺", "kind": "wolf", "parts": {"fang": 3}, "pay": 80, "note": "在島的東岸，路遠又陡。狼會圍上來，別落單。牠們皮毛軟，用砍的最快。"},
	"boar": {"name": "討伐污染野豬", "grade": "E", "place": "針葉林南側", "kind": "boar", "parts": {"tusk": 3}, "pay": 40, "note": "近，路好走。皮厚，用刺的才刺得穿；正面的頭骨要用砸的。野豬皮可以多賺一點。"},
	"wolf": {"name": "清剿污染狼群", "grade": "E", "place": "北側小徑", "kind": "wolf", "parts": {"fang": 3}, "pay": 60, "note": "要過河。狼會圍上來，別落單。牠們皮毛軟，用砍的最快。"},
	"bat": {"name": "廢礦坑調查", "grade": "D", "place": "廢礦坑", "kind": "bat", "parts": {"wing": 4}, "pay": 120, "note": "先爬藤蔓岩壁，再進礦坑。路遠，補給要算準。"},
	"source": {"name": "追查污染源", "grade": "C", "place": "針葉林到礦坑深處", "kind": "bear", "parts": {"claw": 1, "core": 1}, "pay": 450, "with": ["hunter"], "note": "一路追到最深處。結晶核由公會收走，算在報酬裡。"},
}

## 這件委託在哪張地圖
static func map_of(id: String) -> String:
	return DEFS.get(id, {}).get("map", "hunt")

## 要交的東西寫成一行
static func parts_text(d: Dictionary) -> String:
	if d.has("to"):
		return "交給%s" % d.to
	var l := []
	for k in d.parts:
		l.append("%s×%d" % [Items.name_of(k), d.parts[k]])
	return "、".join(l)

## 錢的寫法：10 銅露恩＝1 銀露恩，10 銀露恩＝1 金露恩（正典 ECN-1-4）
static func coin(n: int) -> String:
	var s := ""
	for e in [[100, "金"], [10, "銀"], [1, "銅"]]:
		var k: int = n / e[0]
		n -= k * e[0]
		if k > 0:
			s += "%s%d %s" % [" " if s != "" else "", k, e[1]]
	return s if s != "" else "0 銅"
