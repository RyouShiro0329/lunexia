class_name Holds
## 招式怎麼按（主人 2026-12-26）：只要不是點一下就放完的，一律「按住是準備，放開才出手」，點一下就是最短的版本。
## 這裡只看資料，回答「這一招是哪一種按法」，Hero 的判斷、按鍵上的記號、說明頁與 docs/SKILLS.md 共用。
##
## 按住的種類：
##   charge 蓄力：動作寫 store 與 release。按著蓄，放開出手；蓄滿可以繼續按著。寫了 march 的會一直往前跑，跑到底自己出手
##   keep   維持：動作只寫 release。按著撐住，放開收招；撐到動作的 dur 自己收
##   more   持續：動作寫 leave。按著一直做，放開就做最後一個動作收尾
##   chain  連續：recast 寫 how "chain"。條件成立時按著自動接下一次，放開就到這一下為止
##   let    看準：recast 寫 how "let"。按著等，放開的那一刻發動第二段，cue 是畫面上的提示。寫 eager 的點一下就是馬上發動
##   chant  詠唱：第一個動作寫 chant。點一下照舊唸完就放；按著則唸完先扣住，放開才施放
##   rift   次元斬：規則是主人另外定的，在 PlayerActor 的 iai
## 第二段（again）：recast 沒寫 how。放出去之後留在場上或身上好幾秒，中間還要打別的，所以第二段是另外點一下。
##   能點的時候按鍵亮框、倒數、換成 recast 的 name
##
## 電腦、測試與連線重播走 Hero.press()，不算按住：照舊跑完整個動作，「再按一次」才提早放。

const MIN := 0.25                ## 按下去之後至少過這麼久，放開才算數（點一下也會做完這一小段）

## 按鍵上的兩個字
const BADGE := "長按"
## 說明頁那一行
const HOW := {
	"charge": "按住蓄力，放開出手。蓄滿之後可以繼續按著。",
	"keep": "按住維持，放開就收招。",
	"more": "按住一直做，放開就收尾。",
	"chain": "按住會自動接下一次，放開就到這一下為止。",
	"let": "按住，看準時機再放開。",
	"chant": "點一下唸完就放。按住的話唸完先扣著，放開才施放。",
	"rift": "按住蓄滿再放開。沒蓄滿就放開算施放失敗。",
}
## 第二段要另外點一下的招，說明頁那一行（%s 是 recast 的 name）
const AGAIN := "放出去之後鍵會亮起來倒數，這時候再點一下：%s。"
## docs/SKILLS.md 冷卻那一欄的標示
const TAG := {"charge": "長按蓄力", "keep": "長按維持", "more": "長按持續", "chain": "長按連續", "let": "長按看準", "chant": "可長按扣咒", "rift": "長按蓄滿"}
## 按著的時候角色旁邊那一條寫什麼：[還在準備, 準備好了]
const CUE := {
	"charge": ["蓄力", "蓄滿　放開出手"],
	"keep": ["放開收招", "放開收招"],
	"more": ["放開收尾", "放開收尾"],
	"chant": ["詠唱", "詠唱完成　放開施放"],
	"rift": ["蓄力　還不能放開", "蓄滿　放開出手"],
}

## 這一招是哪一種按法，點一下的回傳空字串。a 是招式資料，tier 強化到第幾段，adv 是進階幾級或二選一選了哪個
static func kind(a: Dictionary, tier: int = 1, adv: int = 0) -> String:
	if not a.has("seq"):
		return ""
	var chant := false
	var out := ""
	var first := true
	for d in a.seq:
		if not met(d.get("only", 0), tier, adv):
			continue
		var r := grown(d, tier, adv)
		if r.get("release", false):
			if r.has("store"):
				return "charge"
			if out == "":
				out = "keep"
		if r.get("leave", false) and out == "":
			out = "more"
		if first and r.has("chant"):
			chant = true
		first = false
	if out != "":
		return out
	var how: String = top(a, adv).get("recast", {}).get("how", "")
	if how != "":
		return how
	return "chant" if chant else ""

## 樹上的一招（次元斬沒有動作資料，另外認）
static func kind_of(w: String, id: String, tier: int = 1, adv: int = 0) -> String:
	if id == "rift":
		return "rift"
	return kind(Arts.art(w, id), tier, adv) if Arts.has_art(w, id) else ""

## 第二段要另外點一下的招：回傳它的 recast，沒有就是空的
static func again(a: Dictionary, adv: int = 0) -> Dictionary:
	var r: Dictionary = top(a, adv).get("recast", {})
	return r if r.get("buff", "") != "" and r.get("how", "") == "" else {}

## 寫在招式最外層的二選一、覺醒先蓋上去
static func top(a: Dictionary, adv: int) -> Dictionary:
	var k := swap(a, adv)
	return a.merged(a[k], true) if k != "" else a

## n 是「進階」幾級或二選一選了哪個，回傳要蓋上去的是哪個欄位
static func swap(d: Dictionary, n: int) -> String:
	if n > 0 and d.has("xx"):
		return "xx"
	var k: String = ["", "xa", "xb"][n if n < 3 else 0]
	return k if k != "" and d.has(k) else ""

## 動作的 only 條件：數字是要強化到第幾段，"x" 學了進階、"a"、"b" 二選一選了哪個，前面加減號是反過來；陣列是全部都要
static func met(o, tier: int, adv: int) -> bool:
	if o is int:
		return tier >= o
	if o is Array:
		return o.all(func(q): return met(q, tier, adv))
	match o:
		"x": return adv > 0
		"-x": return adv == 0
		"a": return adv == 1
		"b": return adv == 2
		"-a": return adv != 1
		"-b": return adv != 2
	return false

## 強化（x2～x4）與進階、二選一的欄位一層一層蓋上去
static func grown(d: Dictionary, tier: int, adv: int) -> Dictionary:
	var o := _tiers(d, tier)
	var k := swap(d, adv)
	return o.merged(_tiers(d[k], tier), true) if k != "" else o

static func _tiers(d: Dictionary, tier: int) -> Dictionary:
	var o := d
	for i in range(2, tier + 1):
		var k: String = ["x2", "x3", "x4"][i - 2]
		if d.has(k):
			o = o.merged(d[k], true)
	return o
