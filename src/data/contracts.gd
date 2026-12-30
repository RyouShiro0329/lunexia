class_name Contracts
## 委託資料表。公會委託所的公告欄列出這些，一次接一件。
## parts 是要交回的驗證部位與數量、kind 是要打的敵人、pay 是報酬（單位：銅露恩）。
## 等級依正典：E 級是污染狼、污染野豬，D 級是調查與群體，C 級是大型污染獸（要連結晶核一起交）。
## with 是接下後會一起去的 NPC（Companions 的編號），隊伍滿了就不來。
## source 是原本的主線，流程寫在 Quest；其他委託只看身上帶回多少驗證部位。

const DEFS := {
	"boar": {"name": "討伐污染野豬", "grade": "E", "place": "針葉林南側", "kind": "boar", "parts": {"tusk": 3}, "pay": 40, "note": "近，路好走。皮厚，用刺的才刺得穿；正面的頭骨要用砸的。野豬皮可以多賺一點。"},
	"wolf": {"name": "清剿污染狼群", "grade": "E", "place": "北側小徑", "kind": "wolf", "parts": {"fang": 3}, "pay": 60, "note": "要過河。狼會圍上來，別落單。牠們皮毛軟，用砍的最快。"},
	"bat": {"name": "廢礦坑調查", "grade": "D", "place": "廢礦坑", "kind": "bat", "parts": {"wing": 4}, "pay": 120, "note": "先爬藤蔓岩壁，再進礦坑。路遠，補給要算準。"},
	"source": {"name": "追查污染源", "grade": "C", "place": "針葉林到礦坑深處", "kind": "bear", "parts": {"claw": 1, "core": 1}, "pay": 450, "with": ["hunter"], "note": "一路追到最深處。結晶核由公會收走，算在報酬裡。"},
}

## 要交的東西寫成一行
static func parts_text(d: Dictionary) -> String:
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
