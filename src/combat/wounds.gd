class_name Wounds
## 真人玩家身上的傷：出血、骨折、內傷、塵傷，各分輕傷與重傷。同伴與敵人沒有。
## 輕傷放著會變重傷；重傷在野外只能穩住，要回村治療。傷只吃掉生命上限、拖慢動作，
## 不降低攻擊力，也不會自己讓人倒下。傷記在 PlayerProfile.wounds，存檔會跟著走。

const LIGHT := 1
const GRAVE := 2
const EAT := [0.0, 0.05, 0.15]   ## 輕傷、重傷各吃掉幾成生命上限
const HELD := 0.10               ## 穩住的重傷吃幾成
const MOST := 0.40               ## 全部加起來最多吃幾成
const LOW := 0.5                 ## 生命剩不到幾成時，衝撞和重壓才會傷到骨頭與內臟
const FRESH := 1.0 / 3.0         ## 剛挨打的傷害有幾成緩得過來
const QUIET := 3.0               ## 幾秒沒再挨打才開始緩
const SOON := 1.5                ## 待在隊友的旗或結界裡，等這麼久就夠了
const EASE := 4.0                ## 緩的時候每秒回多少生命
const DRIP := 1.0                ## 湧血每秒扣多少生命
const FLOOR := 0.2               ## 湧血扣到剩幾成就停
## 依處理的順序排：先止血，再沖粉塵，最後固定骨頭。T 是輕傷幾秒後變重；fix 是處理用的物品，前面的先用
const DEFS := {
	"bleed": {"name": "出血", "lv": ["滲血", "湧血"], "icon": "h-bleed", "T": 60.0, "fix": ["moss"], "why": "被狼撲中，或被巨熊的爪子掃到。",
		"say": ["只吃掉生命上限", "每秒流失 1 點生命，剩兩成時會停"], "act": "止血"},
	"dust": {"name": "塵傷", "lv": ["塵屑", "結痂"], "icon": "h-dust", "T": 90.0, "fix": ["flask"], "why": "被魔礦結晶刺傷，粉塵嵌進傷口。",
		"say": ["剛挨打的生命不會自己緩回來", "剛挨打的生命不會自己緩回來，蜜鹽角只剩一半效果"], "act": "沖洗"},
	"bone": {"name": "骨折", "lv": ["骨裂", "斷骨"], "icon": "h-bone", "T": 120.0, "fix": ["splint", "stick"], "why": "生命不到一半時被衝撞。",
		"say": ["翻滾多耗 25% 耐力", "翻滾多耗 50% 耐力，跑速少 20%"], "act": "固定"},
	"blunt": {"name": "內傷", "lv": ["悶痛", "內出血"], "icon": "h-blunt", "T": 90.0, "fix": [], "why": "生命不到一半時被重踏，或被落石砸中。",
		"say": ["耐力恢復慢 15%", "耐力恢復慢 30%"], "act": ""},
}

var by                           ## 哪個玩家（Hero）
var fresh := 0.0                 ## 剛挨打、還緩得過來的生命
var calm := 9.0                  ## 多久沒挨打了
var soothe := 0.0                ## 隊友的旗或結界罩著，還剩幾秒

func _init(who) -> void:
	by = who

## 傷 -> [輕重, 是不是穩住了, 放了幾秒]
func all() -> Dictionary:
	return by.profile.wounds

func lv(k: String) -> int:
	return all()[k][0] if all().has(k) else 0

func held(k: String) -> bool:
	return all().has(k) and all()[k][1]

## 影響有多大：重傷算 1，輕傷和穩住的重傷算一半
func bite(k: String) -> float:
	return 0.0 if lv(k) == 0 else (1.0 if lv(k) == GRAVE and not held(k) else 0.5)

func title(k: String) -> String:
	return DEFS[k].lv[lv(k) - 1]

## 現在的生命上限
func cap() -> float:
	var e := 0.0
	for k in all():
		e += HELD if held(k) else EAT[lv(k)]
	return by.profile.max_hp() * (1.0 - minf(MOST, e))

# ---------- 影響 ----------
func roll_mul() -> float:
	return 1.0 + 0.5 * bite("bone")

func run_mul() -> float:
	return 1.0 - (0.2 * bite("bone") if lv("bone") == GRAVE else 0.0)

func st_mul() -> float:
	return 1.0 - 0.3 * bite("blunt")

## 補血物品剩幾成效果
func drink_mul() -> float:
	return 1.0 - (0.5 * bite("dust") if lv("dust") == GRAVE else 0.0)

## 剛挨打的生命緩不回來
func clotted() -> bool:
	return lv("dust") > 0 and not held("dust")

# ---------- 受傷 ----------
## 這一下會受什麼傷，空的是不會。看招式決定，不擲骰子
static func of(info: Dictionary, low: bool) -> String:
	var src = info.get("src")
	match String(info.get("kind", "")):
		"leap":
			return "bleed" if src != null and src.kind == "wolf" else ""
		"swipe":
			return "bleed"
		"spike":
			return "dust"
		"charge":
			return "bone" if low else ""
		"slam", "drop":
			return "blunt" if low else ""
	return ""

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
		var k := of(info, by.hp < by.profile.max_hp() * LOW)
		if k != "":
			worsen(k)

## 多一處傷，或輕傷變重傷。穩住的又裂開
func worsen(k: String) -> void:
	var n := mini(GRAVE, lv(k) + 1)
	all()[k] = [n, false, 0.0]
	by.hp = minf(by.hp, cap())
	by._say(DEFS[k].lv[n - 1], "r")

## 頭目戰的時候倒數停住
func paused() -> bool:
	return by.world.boss != null

## 再幾秒變重傷，不會變的是 -1
func left(k: String) -> float:
	return DEFS[k].T - all()[k][2] if lv(k) == LIGHT else -1.0

func step(dt: float) -> void:
	calm += dt
	soothe = maxf(0.0, soothe - dt)
	if not by.alive():
		return
	if lv("bleed") == GRAVE and not held("bleed"):
		var low: float = by.profile.max_hp() * FLOOR
		if by.hp > low:
			by.hp = maxf(low, by.hp - DRIP * dt)
	if not paused():
		for k in all().keys():
			if lv(k) == LIGHT and (k != "bone" or by.vnow.length() > 1.0):      # 骨裂是走動才會惡化
				all()[k][2] += dt
				if left(k) <= 0.0:
					worsen(k)
	if fresh > 0.0 and calm > (SOON if soothe > 0.0 else QUIET) and not clotted():
		regain(EASE * dt)

## 收回剛挨打、還緩得過來的生命，回傳收回多少。自己的回血技能也只能收回這一段
func regain(v: float) -> float:
	v = clampf(minf(v, fresh), 0.0, maxf(0.0, cap() - by.hp))
	fresh = maxf(0.0, fresh - v)
	by.hp += v
	if by.hp >= cap():
		fresh = 0.0
	return v

# ---------- 處理 ----------
## 接下來處理哪一處：[哪種傷, 用什麼]。先挑手邊有東西處理的；都缺的話，第二欄是空的
func plan() -> Array:
	var l := DEFS.keys().filter(func(k): return lv(k) > 0 and not held(k) and not DEFS[k].fix.is_empty())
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

## 處理好了：輕傷治好，重傷穩住
func treat(k: String) -> void:
	if lv(k) == GRAVE:
		all()[k][1] = true
	else:
		all().erase(k)

## 坐在營火旁休息過：輕傷都好，重傷（連內傷）穩住，生命回到上限
func rest() -> void:
	for k in all().keys():
		treat(k)
	by.hp = cap()
	fresh = 0.0

## 療養所：全部治好
func cure() -> void:
	all().clear()
	fresh = 0.0
