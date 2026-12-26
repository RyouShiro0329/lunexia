class_name Wounds
## 真人玩家身上的傷與病。八種狀態（出血、中毒、感染、燒傷、骨折、內出血、凍傷、腦震盪）各分三級，
## 畫面上寫成「出血 I、出血 II、出血 III」。同伴與敵人沒有。
## I 級幾乎不影響，過一陣子多半自己好；II 級用隨身物品或到營火旁休息就治得好，拖太久會變 III 級；
## III 級在野外只能穩住，要回村治療。多久會變不告訴玩家，只看得出傷口的樣子。
## 傷只吃掉生命上限、拖慢動作，不降低攻擊力，也不會自己讓人倒下。
## 傷記在 PlayerProfile.wounds，存檔會跟著走。

const SMALL := 1
const MID := 2
const GRAVE := 3
const NUM := ["I", "II", "III"]  ## 畫面上的級數
const EAT := [0.0, 0.02, 0.05, 0.15]   ## I、II、III 級各吃掉幾成生命上限
const HELD := 0.10               ## 穩住的 III 級吃幾成
const MOST := 0.40               ## 全部加起來最多吃幾成
const LOW := 0.5                 ## 生命剩不到幾成時，挨打會直接受 II 級的傷
const EDGE := 0.25               ## 生命剩不到幾成時，II 級的傷再挨一下會變 III 級
const FRESH := 1.0 / 3.0         ## 剛挨打的傷害有幾成緩得過來
const QUIET := 3.0               ## 幾秒沒再挨打才開始緩
const SOON := 1.5                ## 待在隊友的旗或結界裡，等這麼久就夠了
const EASE := 4.0                ## 緩的時候每秒回多少生命
const LATE := 0.7                ## 時間過了幾成，傷口的樣子才看得出要變了
const COLD := [25.0, 60.0]       ## 泡在冷水裡累積幾秒會凍傷 I、II
const WARM := 2.0                ## 上岸以後，每秒抵掉幾秒
const HEAT := [2.0, 6.0]         ## 在火裡被燙幾下會燒傷 I、II
const COOL := 0.2                ## 離開火以後，每秒抵掉幾下
## 依處理的順序排：先止血、解毒，再沖洗、敷藥，最後固定骨頭；沒有隨身物品可用的排後面。
## T 是幾秒後會變（在這個範圍裡擲一次），I 級和 II 級都用它；heal 是 I 級時間到了自己好的機率，
## 沒好的再拖一輪，有 turn 的會往下變成 II 級。fix 是處理用的物品，前面的先用，空的是只能到營火旁休息；
## feel 是每一級剛開始和快要變的時候，傷口的樣子；say 是每一級的影響；
## drip 是每一級 [每秒流失多少生命, 剩幾成時停]
const DEFS := {
	"bleed": {"name": "出血", "icon": "h-bleed", "T": [600.0, 720.0], "heal": 0.9, "fix": ["moss"], "act": "止血",
		"why": "野狼撲咬、巨熊揮掌。",
		"feel": [["破了一塊皮，血自己停了。"], ["血流得慢，動作大一點又滲出來。", "傷口裂得更開，快要按不住了。"], ["血止不住，要用力壓住。"]],
		"say": ["", "", "每秒流失 1 點生命，剩兩成時會停"],
		"drip": [[0.0, 0.0], [0.0, 0.0], [1.0, 0.2]]},
	"poison": {"name": "中毒", "icon": "h-poison", "T": [600.0, 780.0], "heal": 0.75, "turn": true, "fix": ["char"], "act": "解毒",
		"why": "污染蝙蝠撲過來時，翼上的魔礦粉塵跟著進了嘴和傷口。",
		"feel": [["嘴裡發苦，有點想吐。", "肚子開始絞，手心冒汗。"], ["手腳發麻，一直冒冷汗。", "眼前發黑，站著都在晃。"], ["吐個不停，手腳使不上力。"]],
		"say": ["", "每 2 秒流失 1 點生命，剩一半時會停", "每秒流失 1 點生命，剩三成時會停"],
		"drip": [[0.0, 0.0], [0.5, 0.5], [1.0, 0.3]]},
	"infect": {"name": "感染", "icon": "h-fester", "T": [660.0, 840.0], "heal": 0.6, "turn": true, "fix": ["flask"], "act": "沖洗",
		"why": "野豬的獠牙、地上竄出的結晶。洞很小卻很深，髒東西容易留在裡面。",
		"feel": [["洞口很小，周圍有點紅。", "洞口有點癢，摸起來溫溫的。"], ["周圍又紅又腫，一碰就痛。", "傷口越來越燙，開始有味道。"], ["發著高燒，身體一直抖。"]],
		"say": ["", "剛挨打的生命不會自己緩回來", "剛挨打的生命不會自己緩回來，蜜鹽角只剩一半效果"]},
	"burn": {"name": "燒傷", "icon": "h-burn", "T": [660.0, 840.0], "heal": 0.7, "fix": ["balm"], "act": "敷藥",
		"why": "踩進火裡，自己放的火也算。",
		"feel": [["皮膚發紅，碰到會刺痛。"], ["起了水泡，衣服磨到就痛。", "水泡破了，傷口一直濕濕的。"], ["皮焦了一片，反而不太痛。"]],
		"say": ["挨打多扣 4% 生命", "挨打多扣 8% 生命", "挨打多扣 15% 生命"]},
	"bone": {"name": "骨折", "icon": "h-bone", "T": [780.0, 900.0], "heal": 0.8, "fix": ["splint", "stick"], "act": "固定",
		"why": "被巨熊撞翻；快撐不住時被野豬或巨熊衝撞。",
		"feel": [["腫了起來，骨頭大概裂了一點，還走得動。"], ["一使力就痛，裂得不小。", "每走一步都喀喀響，再撐會斷。"], ["骨頭斷了，撐不住重量。"]],
		"say": ["翻滾多耗 10% 耐力", "翻滾多耗 25% 耐力", "翻滾多耗 50% 耐力，跑速少 20%"]},
	"blunt": {"name": "內出血", "icon": "h-blunt", "T": [720.0, 900.0], "heal": 0.9, "fix": [], "act": "",
		"why": "被巨熊重踏。",
		"feel": [["青了一塊，按下去會痛。"], ["胸口悶悶的，吸氣會痛。", "臉色發白，肚子越來越硬。"], ["肚子裡在流血，外面看不出來。"]],
		"say": ["耐力恢復慢 5%", "耐力恢復慢 15%", "耐力恢復慢 30%"]},
	"frost": {"name": "凍傷", "icon": "h-frost", "T": [600.0, 780.0], "heal": 0.9, "fix": [], "act": "",
		"why": "泡在河水或水池裡太久。北方的水一年到頭都是冰的。",
		"feel": [["手指發白，又麻又刺。"], ["皮膚發硬，摸了沒什麼感覺。", "起了水泡，顏色開始發紫。"], ["指頭發黑，完全沒有知覺。"]],
		"say": ["用物品、處理傷口多花 20% 時間", "用物品、處理傷口多花 50% 時間", "用物品、處理傷口多花一倍時間"]},
	"head": {"name": "腦震盪", "icon": "h-head", "T": [660.0, 840.0], "heal": 0.85, "fix": [], "act": "",
		"why": "被落石砸中。",
		"feel": [["頭有點暈，耳朵嗡嗡響。"], ["頭痛想吐，看東西有兩個影子。", "越來越想睡，要人叫才有反應。"], ["一邊瞳孔放大，話說不清楚。"]],
		"say": ["精神恢復慢 10%", "精神恢復慢 30%", "精神恢復慢 50%"]},
}
const OLD := {"dust": "infect", "stab": "infect"}     ## 改過名字的傷，讀舊存檔用

var by                           ## 哪個玩家（Hero）
var fresh := 0.0                 ## 剛挨打、還緩得過來的生命
var calm := 9.0                  ## 多久沒挨打了
var soothe := 0.0                ## 隊友的旗或結界罩著，還剩幾秒
var chill := 0.0                 ## 泡在冷水裡累積了幾秒
var heat := 0.0                  ## 在火裡被燙了幾下

func _init(who) -> void:
	by = who

## 傷 -> [幾級, 是不是穩住了, 放了幾秒, 滿幾秒會變]
func all() -> Dictionary:
	return by.profile.wounds

func lv(k: String) -> int:
	return all()[k][0] if all().has(k) else 0

func held(k: String) -> bool:
	return all().has(k) and all()[k][1]

## 畫面上的名字：出血 II
func title(k: String) -> String:
	return "%s %s" % [DEFS[k].name, NUM[lv(k) - 1]]

func icon(k: String) -> String:
	return DEFS[k].icon

## 傷口現在看起來怎樣。快要變的時候換一句，不說還有多久
func feel(k: String) -> String:
	var l: Array = DEFS[k].feel[lv(k) - 1]
	return l[-1] if all()[k][2] > all()[k][3] * LATE else l[0]

## 這一種傷的影響：I、II、III 級各多少，穩住的 III 級剩一半
func bite(k: String, much: Array) -> float:
	return 0.0 if lv(k) == 0 else much[lv(k) - 1] * (0.5 if held(k) else 1.0)

## 現在的生命上限
func cap() -> float:
	var e := 0.0
	for k in all():
		e += HELD if held(k) else EAT[lv(k)]
	return by.profile.max_hp() * (1.0 - minf(MOST, e))

# ---------- 影響 ----------
func roll_mul() -> float:
	return 1.0 + bite("bone", [0.10, 0.25, 0.50])

func run_mul() -> float:
	return 1.0 - bite("bone", [0.0, 0.0, 0.20])

func st_mul() -> float:
	return 1.0 - bite("blunt", [0.05, 0.15, 0.30])

## 補血物品剩幾成效果
func drink_mul() -> float:
	return 1.0 - bite("infect", [0.0, 0.0, 0.50])

## 剛挨打的生命緩不回來
func clotted() -> bool:
	return lv("infect") >= MID and not held("infect")

## 挨打多扣幾倍
func sore_mul() -> float:
	return 1.0 + bite("burn", [0.04, 0.08, 0.15])

## 用物品、處理傷口要多花幾倍時間
func slow_mul() -> float:
	return 1.0 + bite("frost", [0.20, 0.50, 1.00])

func mp_mul() -> float:
	return 1.0 - bite("head", [0.10, 0.30, 0.50])

# ---------- 受傷 ----------
## 這一下會受什麼傷：[哪一處, 幾級]，空的是不會。看招式和剩下的生命決定，不擲骰子
static func of(info: Dictionary, low: bool) -> Array:
	var src = info.get("src")
	var who := String(src.kind) if src != null and "kind" in src else ""
	match String(info.get("kind", "")):
		"dive":
			return ["poison", MID if low else SMALL] if who == "bat" else []
		"leap":
			return ["bleed", MID if low else SMALL] if who == "wolf" else []
		"swipe":
			return ["bleed", MID]
		"spike":
			return ["infect", SMALL]
		"charge":
			return ["bone", MID] if low else (["infect", SMALL] if who == "boar" else ["bone", SMALL])
		"slam":
			return ["blunt", MID if low else SMALL]
		"drop":
			return ["head", MID if low else SMALL]
	return []

## 挨了一下、扣了 got 點生命。擋下來的不會受傷，擋下的份全部緩得回來
func hit(got: float, info: Dictionary, blocked: bool) -> void:
	if got <= 0.0:
		return
	calm = 0.0
	if blocked:
		fresh += got
		return
	fresh = got * FRESH
	if by.alive():
		var w := of(info, by.hp < by.profile.max_hp() * LOW)
		if not w.is_empty():
			harm(w[0], w[1])

## 這一種傷又來了一下 n 級的。原本比較輕就換成重的；II 級再挨一下，只有快倒下的時候才會變 III 級；穩住的 III 級會裂開
func harm(k: String, n: int) -> void:
	var now := lv(k)
	if n > now:
		put(k, n)
	elif n >= MID and (held(k) or now == MID and by.hp < by.profile.max_hp() * EDGE):
		put(k, GRAVE)

func put(k: String, n: int) -> void:
	all()[k] = [n, false, 0.0, randf_range(DEFS[k].T[0], DEFS[k].T[1])]
	by.hp = minf(by.hp, cap())
	by._say(title(k), "r" if n >= MID else "d")

## 直接加重一級，測試與試玩版用
func worsen(k: String) -> void:
	put(k, mini(GRAVE, lv(k) + 1))

## 頭目戰的時候時間停住
func paused() -> bool:
	return by.world.boss != null

func step(dt: float) -> void:
	calm += dt
	soothe = maxf(0.0, soothe - dt)
	if not by.alive():
		return
	for k in all():
		var d: Array = DEFS[k].get("drip", [])
		if not d.is_empty() and not held(k):
			var low: float = by.profile.max_hp() * d[lv(k) - 1][1]
			if by.hp > low:
				by.hp = maxf(low, by.hp - d[lv(k) - 1][0] * dt)
	soak(dt, by.on_ground and by.world.has_method("surface") and by.world.surface(by.pos) == "step_water")
	heat = maxf(0.0, heat - COOL * dt)
	if not paused():
		age(dt)
	if fresh > 0.0 and calm > (SOON if soothe > 0.0 else QUIET) and not clotted():
		regain(EASE * dt)

## 泡在冷水裡：泡夠久會凍傷，上岸就慢慢暖回來
func soak(dt: float, wet: bool) -> void:
	var was := chill
	chill = minf(COLD[1], chill + dt) if wet else maxf(0.0, chill - WARM * dt)
	for i in COLD.size():
		if was < COLD[i] and chill >= COLD[i]:
			harm("frost", i + 1)

## 在火裡被燙了一下：燙夠多下會燒傷
func scorch() -> void:
	var was := heat
	heat = minf(HEAT[1], heat + 1.0)
	for i in HEAT.size():
		if was < HEAT[i] and heat >= HEAT[i]:
			harm("burn", i + 1)

## 傷口過了 dt 秒：時間到了，I 級多半自己好，II 級變 III 級
func age(dt: float) -> void:
	for k in all().keys():
		if lv(k) == GRAVE:
			continue
		all()[k][2] += dt
		if all()[k][2] < all()[k][3]:
			continue
		if lv(k) == MID or randf() >= DEFS[k].heal:
			put(k, lv(k) + 1 if lv(k) == MID or DEFS[k].has("turn") else SMALL)
		else:
			by._say(DEFS[k].name + "好了", "g")
			all().erase(k)

## 收回剛挨打、還緩得過來的生命，回傳收回多少。自己的回血技能也只能收回這一段
func regain(v: float) -> float:
	v = clampf(minf(v, fresh), 0.0, maxf(0.0, cap() - by.hp))
	fresh = maxf(0.0, fresh - v)
	by.hp += v
	if by.hp >= cap():
		fresh = 0.0
	return v

# ---------- 處理 ----------
## 接下來處理哪一處：[哪種傷, 用什麼]。先挑手邊有東西處理的；都缺的話，第二欄是空的。
## I 級放著多半會好，所以排最後；must 是只看非處理不可的
func plan(must: bool = false) -> Array:
	var l := DEFS.keys().filter(func(k): return lv(k) > 0 and not held(k) and not DEFS[k].fix.is_empty())
	var bad := l.filter(func(k): return lv(k) >= MID)
	if must or not bad.is_empty():
		l = bad
	for k in l:
		if tool(k) != "":
			return [k, tool(k)]
	return [] if l.is_empty() else [l[0], ""]

## 處理這種傷要用身上的哪一件，沒有是空的
func tool(k: String) -> String:
	for id in DEFS[k].fix:
		if by.profile.count(id) > 0:
			return id
	return ""

## 沒有隨身物品可以處理、只能到營火旁休息的傷裡，最重的一種（II 級以上）；沒有是空的
func stuck() -> String:
	var l := DEFS.keys().filter(func(k): return lv(k) >= MID and not held(k) and DEFS[k].fix.is_empty())
	l.sort_custom(func(a, b): return lv(a) > lv(b))
	return "" if l.is_empty() else l[0]

## 處理好了：I 級和 II 級治好，III 級穩住
func treat(k: String) -> void:
	if lv(k) == GRAVE:
		all()[k][1] = true
	else:
		all().erase(k)

## 在營火旁休息過：I 級和 II 級都好，III 級穩住。fill 是生命也回到上限（試玩版的按鈕才會）
func rest(fill: bool = true) -> void:
	for k in all().keys():
		treat(k)
	if fill:
		by.hp = cap()
		fresh = 0.0
	chill = 0.0
	heat = 0.0

## 療養所：全部治好
func cure() -> void:
	all().clear()
	fresh = 0.0
	chill = 0.0
	heat = 0.0

## 讀存檔裡的一種傷，看不懂的回傳空的。三格的是還沒分三級以前的：輕傷算 II 級，重傷還是 III 級
static func read(k: String, v) -> Array:
	if not DEFS.has(k) or not v is Array or v.size() not in [3, 4] or not (v[0] is float or v[0] is int):
		return []
	var n := clampi(int(v[0]) + (1 if v.size() == 3 else 0), SMALL, GRAVE)
	var most: float = randf_range(DEFS[k].T[0], DEFS[k].T[1])
	var t := 0.0
	if v.size() == 4:
		if v[3] is float or v[3] is int:
			most = clampf(v[3], DEFS[k].T[0], DEFS[k].T[1])
		if v[2] is float or v[2] is int:
			t = clampf(v[2], 0.0, most)
	return [n, n == GRAVE and v[1] is bool and v[1], t, most]
