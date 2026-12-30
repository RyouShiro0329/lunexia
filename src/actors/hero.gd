class_name Hero
extends PlayerActor
## 真人玩家的角色：在 PlayerActor 的普攻、格擋、翻滾之外，多了招式、核心技能、副手與被動。
## 招式照 Arts 的資料一個動作一個動作做：揮砍借用 atk 狀態（刀光、前衝、判定都一樣），其他用 art 狀態，姿勢在 ArtPoses。
## 每個動作裡的事件（放特效、位移、抓人…）在 ArtEvents；放出去的東西由 ArtFx 推進，打到人時回來呼叫 hurt()。

const MAGIC := ["wave", "fire", "water", "wind", "earth", "moon", "ice", "chant", "qi"]      ## 有這些標籤就算法術，看精神
const OFF := {      # 副手鍵的動作：做完就回到主武器，不能強化
	"shield": {"seq": [{"anim": "bash", "dur": 0.5, "a0": 0.12, "a1": 0.26, "dmg": 18, "blunt": true, "stun": 1.7, "reach": 2.0, "arc": 1.2, "lunge": 6.0}]},
	"sword": {"seq": [{"anim": "l1", "left": true, "dur": 0.42, "a0": 0.12, "a1": 0.24, "dmg": 42, "reach": 2.0, "arc": 1.2, "lunge": 4.5, "way": "cut"}]},
	"dagger": {"tag": ["light", "off", "throw"], "seq": [{"pose": "throw", "left": true, "dur": 0.34, "cancel": 0.24, "ev": [[0.12, "fire", {"proj": "dagger", "dmg": 30, "speed": 30.0, "skull": 0.8, "way": "stab"}]]}]},
}
const BUTT := {      # 沒有副手時的動作
	"dao": {"anim": "butt", "dur": 0.42, "a0": 0.12, "a1": 0.24, "dmg": 16, "blunt": true, "stun": 0.9, "reach": 1.7, "arc": 1.0, "lunge": 5.0},
	"spear": {"anim": "sweep", "flip": true, "dur": 0.5, "a0": 0.16, "a1": 0.3, "dmg": 18, "blunt": true, "knock": 6.0, "reach": 2.2, "arc": 1.7, "lunge": 1.0},
	"hammer": {"anim": "stab", "flip": true, "dur": 0.5, "a0": 0.15, "a1": 0.28, "dmg": 18, "blunt": true, "knock": 6.0, "stun": 0.6, "reach": 1.9, "arc": 0.8, "lunge": 4.0},
	"dagger": {"anim": "elbow", "dur": 0.36, "a0": 0.1, "a1": 0.2, "dmg": 16, "blunt": true, "stun": 0.8, "reach": 1.5, "arc": 0.9, "lunge": 6.0},
	"bow": {"anim": "fkick", "dur": 0.46, "a0": 0.13, "a1": 0.26, "dmg": 16, "blunt": true, "knock": 8.0, "reach": 1.8, "arc": 0.9, "lunge": 2.0},
	"fist": {"anim": "fkick", "dur": 0.42, "a0": 0.12, "a1": 0.24, "dmg": 24, "blunt": true, "knock": 8.0, "reach": 1.9, "arc": 0.9, "lunge": 3.0},
	"staff": {"anim": "stab", "flip": true, "dur": 0.44, "a0": 0.13, "a1": 0.25, "dmg": 16, "blunt": true, "knock": 6.0, "reach": 2.0, "arc": 0.7, "lunge": 3.0},
	"relic": {"anim": "point", "dur": 0.42, "a0": 0.1, "a1": 0.2, "dmg": 14, "blunt": true, "knock": 9.0, "reach": 1.9, "arc": 1.0, "lunge": 1.0},
}
const GEMS := 6                  ## 魔導具有幾顆魔石：放招式花存量，不用唸也不花魔力
const GEM_T := 1.8               ## 幾秒充好一顆
const GEM_WAIT := 1.0            ## 放完招式要隔幾秒才開始回充
const GEM_HIT := 0.12            ## 普攻打中一下充多少顆
const POUR := [30.0, 3.0]        ## 灌注：花多少魔力、充好幾顆
const BANK := 100.0              ## 蓄盾：最多存多少傷害
const STANCES := ["grit", "ward", "fury"]      ## 長按副手鍵輪流換的架式：忍痛、守勢、攻勢
const OWN_CAST := 10.0           ## 法杖：主屬性的咒唸得快幾 %
const PAUSE := 4.0               ## 續詠：幾秒內接得回去
const POSE_ST := 10.0            ## 換一次架式耗多少耐力
const BIG := 0.6                 ## 身體半徑多少以上算大型敵人，爬得上去
const RUSH := {"name": "衝刺斬", "anim": "dash", "dur": 0.74, "a0": 0.14, "a1": 0.30, "dmg": 62, "reach": 3.0, "arc": 1.6, "lunge": 11.0, "st": 14, "heavy": true, "knock": 7.0}
const DRAW := {"name": "拔刀", "saya": true, "anim": "dash", "dur": 0.66, "a0": 0.09, "a1": 0.22, "dmg": 74, "reach": 3.7, "arc": 1.6, "lunge": 11.0, "st": 10, "heavy": true}
const IAI_GROW := 0.21           ## 次元斬每練一級重多少
const CALM := 5                  ## 不動心最多疊幾層
const SURGE := 5                 ## 氣勢最多疊幾次
const SURGE_T := 4.0             ## 幾秒沒突進就歸零
const FAST := 12.0               ## 借力：敵人衝到每秒幾公尺算最快（野豬的衝撞）
const RUSH_BY := {"spear": {"name": "順勢刺", "anim": "stab", "dur": 0.70, "a0": 0.13, "a1": 0.30, "dmg": 62, "reach": 3.6, "arc": 0.5, "lunge": 13.0, "st": 14, "heavy": true, "knock": 5.0},
	"hammer": {"name": "順勢掄", "anim": "haul", "dur": 0.92, "a0": 0.22, "a1": 0.42, "land": 0.27, "ease": 1.3, "dmg": 64, "reach": 2.8, "arc": 1.5, "lunge": 9.0, "st": 14, "heavy": true, "blunt": true, "knock": 9.0},
	"fist": {"name": "飛膝", "anim": "knee", "dur": 0.66, "a0": 0.14, "a1": 0.32, "dmg": 58, "reach": 1.9, "arc": 0.8, "lunge": 13.0, "st": 14, "heavy": true, "blunt": true, "knock": 6.0}}
const PULL := 3.0                ## 招式的拉弓最多快幾倍
const RISING := {"name": "起身斬", "anim": "l3", "dur": 0.80, "a0": 0.20, "a1": 0.44, "dmg": 54, "reach": 3.1, "arc": 3.2, "lunge": 0.0, "st": 14, "heavy": true, "knock": 8.0}
const RISING_BY := {"hammer": {"name": "起身掄", "anim": "l3", "dur": 0.92, "a0": 0.24, "a1": 0.52, "dmg": 54, "reach": 2.9, "arc": 3.2, "lunge": 0.0, "st": 14, "heavy": true, "blunt": true, "knock": 9.0},
	"fist": {"name": "起身掃腿", "anim": "round", "spin": 1.0, "dur": 0.80, "a0": 0.20, "a1": 0.44, "dmg": 46, "reach": 2.4, "arc": 3.2, "lunge": 0.0, "st": 14, "heavy": true, "blunt": true, "floor": 1.4, "knock": 3.0}}

var cds := {}                    ## 招式 -> [剩幾秒, 總共幾秒]
var buffs := {}                  ## 增益 -> 剩幾秒
var wounds := Wounds.new(self)
var tending := []                ## 正在處理 [哪種傷, 用什麼]
var _ask_tend := false
var _was_tend := false
var sneak := false               ## 連線中的別人：他自己說正藏著
var art := ""                    ## 正在用的招式，空的是沒有
var lv := 1
var tier := 1                    ## 招式強化到第幾段
var adv := 0                     ## 這一招的「進階」幾級；二選一是 1 或 2（選了前面還是後面那個）
var seq: Array = []
var cur := {}                    ## 正在做的那一個動作
var ctx := {}                    ## 出招那一刻的倍率：{pw 倍率, tags, core, id, soak}
var want := ""                   ## 剛按下、等著出的招式
var want_t := 0.0
var held = null                  ## 抓在手上的敵人
var grip = null                  ## 正被我抓投的敵人（頭目抓不動，但一樣吃傷害）
var gloom := 0.0                 ## 四周要壓多暗
var since_fire := 9.0            ## 這個動作射出去幾秒了（後座力姿勢用）
var serial := 0                  ## 做到第幾個動作，連線同步用
var rage := 0                    ## 連續打中幾下
var _rage_t := 0.0
var _calm := 0.0                 ## 站著不動幾秒了
var _sharp := 0.0                ## 看破之後的加成還剩幾秒
var _i := 0
var _rep := 0
var _loop := 0
var _back := 0                   ## again：已經做完幾輪
var _done: Array = []
var _tk := [0.0, 0.0]
var _dash := {}
var _leap := Vector2.ZERO        ## 跳躍時的水平速度
var _leap_t := 0.0
var _high := 0.0                ## 從多高開始往下劈
var _paused := {}                ## 續詠：剛才翻滾打斷的咒 {id, i 第幾個動作, k 唸了幾成, t 什麼時候}
var _mark := Vector3.ZERO
var _seen: Array = []
var _half := false
var _flip := false
var _wave_at := -1.0             ## 附刃：這一刀揮到幾秒時放出劍氣
var _wave_el := ""               ## 那道劍氣的屬性
var _wave_big := false           ## 那道劍氣是不是連段的最後一下
var edge := {}                   ## 附刃強化到哪裡：each 每一刀都放、big 最後一刀放大月牙
var _run := 0.0                  ## 連續跑了幾秒，衝刺斬用
var _rolls := 0                  ## 連翻：這一串翻了幾次
var _second := false             ## 正要翻的是第二次，只耗一半
var moons: Array = []            ## 殘輪：繞在身邊的月刃，各剩幾秒，最多三輪
var moon_cut := 0.0              ## 繞身月刃再幾秒割下一次
var far_apex := 0                ## 別人的角色有沒有影子與繞身月刃（見 apex）
var _moon_t := 0.0               ## 殘輪：隔一下才會再多一輪
var _cast_at := -1.0             ## 法杖：這一下在幾秒時射出魔力彈
var _spark := 0.0
var _said := 0                   ## 咒文唸到第幾句
var _tip: Array = []             ## 踢技與拳技的刀光用
var perch = null                 ## 正掛在哪隻大型敵人身上（見動作的 cling）
var gift := 0.0                  ## 連掃：下一招傷害多幾 %
var spite := 0.0                 ## 不死不休：下一劍傷害多幾 %
var _easy := false               ## 連掃：下一招不耗耐力
var _swept: Array = []           ## 這一招打中過哪些敵人
var shown := 9.0                 ## 出手之後過了幾秒（白霧要隔一下才又藏得住人）
var heart := 0                   ## 不動心疊了幾層，剩幾秒看 buffs.heart
var breath := 0                  ## 三疊：放過幾次風屬性招式
var _no_saya := false            ## 刀鞘丟出去了，腰上不畫
var _out := false                ## 盾丟出去了，還沒回到手上
var far_rear := 0                ## 別人的角色學了幾成的後盾（見 rear）
var _turn := 0                   ## 同一招連著按了第幾次（見招式的 recast）
var manual := false              ## 這一招是玩家親手按鍵放的：按著是準備，放開才出手（見 Holds）。電腦、測試與連線重播用 press()，照舊「再按一次」
var _keyed := false              ## 等著放的那一招（want）是不是親手按的
var _fuse := ""                  ## 放開的那一刻要發動第二段的招（recast 的 how "let"）
var _lit := false                ## 那一招的第二段出現時鍵還按著（不是 eager 的要這樣才算數）
var _full := false               ## 這個動作「蓄滿」「詠唱完成」的提示給過了
var _pend := ""                  ## 按下去的時候還在別的動作裡、鍵還按著的那一招：能放的時候馬上放（只管要按住的招）
var _prick = null                ## 連珠：正在連刺哪一隻、刺了幾下
var _pricks := 0
var dart = null                  ## 插在外面的短劍（ArtFx 的飛行物），再按一次就衝過去拔
var _saw := false                ## 次元斬蓄勢時眼睛會閉上，但是出手之前已經看清楚了：張著眼睛的加成照算
var omen := {}                   ## 預見：躲開之後要做什麼，left 還能躲幾次。還剩幾秒看 buffs.omen
var _tree := ""                  ## 上一次整理裝備時用的是哪棵技能樹，換了就把附在武器上的增益收掉
var gems := float(GEMS)          ## 魔石還有幾顆存量，正在充的那一顆算小數
var gem_wait := 0.0              ## 再幾秒才開始回充
var bank := 0.0                  ## 蓄盾：自己的盾擋掉的傷害存了多少，下一次核心技能用掉
var bog := 0.0                   ## 踩在自己放的重壓裡，還剩幾秒
var curse := {}                  ## 逆咒：{h 命中欄位, c 倍率, left 還能炸幾次}
var _hopped := false             ## 浮步：這次離地已經在空中多跳過了
var _surge := 0                  ## 氣勢：連續突進了幾次，下一次突進照這個加成
var _surge_t := 0.0
var _bare := false               ## 槍擲出去了，還沒回到手上
var dim := 0.0                   ## 站在自己的煙裡看不遠，還剩幾秒
var _flick = null                ## 連中：正在連續丟哪一隻、丟中幾支
var _flicks := 0
var shed = null                  ## 剛從手上放開的敵人
var _streak := 0                 ## 加速：不中斷地打中了幾下
var loan := 0.0                  ## 借勁：沉肩吃下的力道，下一記重拳傷害多幾 %
var _rear_hit := false           ## 剛才那一下是不是從背後打中的
var _ran := 0.0                  ## 回馬箭：一直跑了幾秒，停下來就歸零
var _rested := 0.0               ## 停下來幾秒了
var _rolled := 0.0               ## 搭箭：剛翻滾完，還剩幾秒來得及
var _shove := false              ## 起身射：這一箭會把人推開

# ---------- 查詢 ----------
func perk(key: String, tag: String = "") -> float:
	return profile.growth.sum(key, tag) if not remote else 0.0

## 招式標籤的加成全部加起來
func perks(key: String, tags: Array) -> float:
	return profile.growth.sums(key, tags) if not remote else 0.0

func cine() -> Array:
	return cur.get("cam", [])

func hidden() -> bool:
	return sneak if remote else buffs.has("hide")

func has_shield() -> bool:
	return super() and not _out

func can_guard() -> bool:
	return not _out and not _bare

## 後盾：舉盾時替身後的隊友擋掉幾 %。連線時跟著狀態一起送，別人的角色用收到的
func rear() -> int:
	return far_rear if remote else mini(63, int(perk("rear")))

## 正把盾立在身前嗎
func shielding() -> bool:
	return has_shield() and alive() and (state == "block" or art != "" and cur.get("guard", "") in ["wall", "soak"])

func busy() -> bool:
	return super() or state == "art"

func style() -> String:
	return "half" if armed and _half else super()

func run_speed() -> float:
	return super() * wounds.run_mul() * (1.0 + _buff("spd") / 100.0) * (0.55 if bog > 0.0 else 1.0)

## 輕身：起跳高四成
func spring() -> float:
	return 1.4 if airy() else 1.0

func airy() -> bool:
	return buffs.keys().any(func(b): return Arts.BUFF[b].has("airy"))

func draw_rate() -> float:
	return super() * (1.0 + _buff("draw") / 100.0) / (1.0 - minf(0.8, perk("weakdraw") / 100.0) if buffs.has("quick") else 1.0)

## 招式拉著弓、箭還沒放出去的時候，手上也看得到箭
func nocked() -> bool:
	return super() or weapon_id() == "bow" and art != "" and cur.get("draw", 0.0) > 0.0 and since_fire > 1.0

## 弓瞄準誰。動作的 sight 是看得到多遠，nearby 是這麼近的不必在鏡頭前面也算（誰近就射誰）
func _aim_target():
	var e = super()
	if art == "" or weapon_id() != "bow":
		return e
	if e == null and cur.has("sight"):
		e = world.nearest_enemy(pos, cur.sight, Vector2(sin(input.cam_yaw), cos(input.cam_yaw)), 0.72)
	if cur.has("nearby"):
		var q = foe(cur.nearby)
		if q != null and (e == null or q.pos.distance_to(pos) < e.pos.distance_to(pos)):
			e = q
	return e

## 目前增益的某一項加總
func _buff(k: String) -> float:
	var v := 0.0
	for b in buffs:
		v += Arts.BUFF[b].get(k, 0.0)
	return v

func gain_ult(v: float) -> void:
	super(v * (1.0 + perk("core") / 100.0))

## 現在用的是哪一棵技能樹：一般的就是手上的武器，特殊角色的樹自成一棵（了白拿的是刀）
func tree() -> String:
	return profile.growth.main

## 張得開魔眼嗎：了白自己，或是拜他為師、正在用他的招式的人
func can_eye() -> bool:
	return super() or tree() == "ryohaku"

func eye_cost() -> float:
	return maxf(0.3, 1.0 - perk("eye") / 100.0)

func dry_eye() -> bool:
	return perk("tear") > 0.0

func seer() -> float:
	return perk("seer") / 1000.0

## 魔眼看得出來 e 正要做什麼嗎：已經起手，或正在出手
func acting(e) -> bool:
	return e.striking() or not e.foresee().is_empty()

func core_cost() -> float:
	return 85.0 if Arts.tier(profile.growth.level(core_id())) >= 2 and not def_of(core_id()).has("t2") else 100.0

func iai_mul() -> float:
	return profile.melee_mul() * (1.0 + IAI_GROW * (maxi(1, profile.growth.level("rift")) - 1)) * _grip()

## 沒拿副手＝兩手握同一把
func _grip() -> float:
	return 1.1 if off_id() == "" and not Weapons.DEFS[weapon_id()].get("two_hand", false) else 1.0

## 屬性倍率：法術看精神，箭與投擲看技巧，其他看力量
func _attr(tags: Array) -> float:
	if weapon_id() in ["staff", "relic"] or tags.any(func(k): return k in MAGIC):
		return profile.magic_mul()
	return profile.ranged_mul() if weapon_id() == "bow" or tags.has("throw") or tags.has("trap") else profile.melee_mul()

func _place_weapons() -> void:
	super()
	if _flip and armed and weapon_id() != "fist":      # 倒過來握：尾端朝前
		_wnode(weapon_id()).transform = Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0, {"spear": 0.62, "hammer": 0.34}.get(weapon_id(), 0.0)))
	if _out:
		_shield.visible = false
	if _bare and _wn.has("spear"):
		_wn["spear"].visible = false
	if _half and off_id() in ["sword", "dagger"]:      # 兩手都握在劍上，副手先收著
		_move_to(_lnode(off_id())[0], _lnode(off_id())[1])

func _slide(n: Node3D) -> void:
	if not _flip:
		super(n)

func refresh_equipment() -> void:
	super()
	if art != "" and not Arts.has_art(tree(), art) and not art.begins_with("off:"):      # 換了武器，招式就停
		set_state("idle")
	for id in cds.keys():
		if not id.begins_with("off:") and not Arts.has_art(tree(), id):
			cds.erase(id)
	if _tree != tree():
		_tree = tree()
		for k in buffs.keys():
			if Arts.BUFF[k].get("held", false):
				buffs.erase(k)
		edge = {}
		moons.clear()
		bank = 0.0
		loan = 0.0
		_streak = 0
		_paused = {}

func respawn(p: Vector2, face: float = 0.0) -> void:
	wounds.cure()      # 療養所還沒做好：回到村裡先當作都治好了
	super(p, face)
	cds.clear()
	buffs.clear()
	moons.clear()
	edge = {}
	rage = 0
	_streak = 0
	loan = 0.0
	shed = null
	gift = 0.0
	spite = 0.0
	_easy = false
	heart = 0
	breath = 0
	_surge = 0
	gems = gem_max()
	gem_wait = 0.0
	bank = 0.0
	bog = 0.0
	curse = {}
	dart = null
	_ran = 0.0
	_rolled = 0.0
	omen = {}
	shown = 9.0

# ---------- 出招 ----------
## key 是玩家親手按下那顆鍵：這一招照「按著是準備，放開才出手」算（見 Holds）
func press(id: String, key: bool = false) -> void:
	if id != "":
		want = id
		want_t = 0.35
		_keyed = key

func press_slot(i: int, key: bool = false) -> void:
	var id: String = profile.growth.slots()[i]
	if id == "":
		_say("這格還沒放招式", "d")
	press(id, key)
	_pend = id if key and id != "" and blocked(id) == "" and touch_of(id) != "" else ""

## 這一招（沒寫就是正在放的那一招）的鍵現在還按著嗎
func pressing(id: String = "") -> bool:
	if id == "":
		id = art
	if id == "" or remote:
		return false
	if id == core_id():
		return input.ult
	return input.held >= 0 and profile.growth.slots()[input.held] == id

## 現在按著的是哪一招的鍵
func _key_down() -> String:
	if input.held >= 0:
		return profile.growth.slots()[input.held]
	return core_id() if input.ult else ""

## 這一招的按法（見 Holds），照現在練到的等級與選的變化
func touch_of(id: String) -> String:
	if id == "" or id.begins_with("off:"):
		return ""
	return Holds.kind_of(tree(), id, Arts.tier(maxi(1, profile.growth.level(id))), profile.growth.extra(id))

func press_off() -> void:
	press("off:" + off_id())

func def_of(id: String) -> Dictionary:
	if not id.begins_with("off:"):
		return Arts.art(tree(), id)
	var o := id.substr(4)
	return OFF[o] if o != "" and not (o == "dagger" and weapon_id() == "dagger") else {"seq": [BUTT.get(weapon_id(), BUTT.dao)]}

## 這一招現在的資料：寫在最外層的二選一、覺醒（冷卻、耗費、recast）也換好
func spec(id: String) -> Dictionary:
	var a := def_of(id)
	if id.begins_with("off:"):
		return a
	var k := _swap(a, profile.growth.extra(id))
	return a.merged(a[k], true) if k != "" else a

## n 是「進階」幾級或二選一選了哪個，回傳要蓋上去的是哪個欄位
func _swap(d: Dictionary, n: int) -> String:
	if n > 0 and d.has("xx"):
		return "xx"
	var k: String = ["", "xa", "xb"][n if n < 3 else 0]
	return k if k != "" and d.has(k) else ""

## 身上還有這一招放出來的增益，再按一次是接著收尾
func renew(a: Dictionary) -> bool:
	return a.has("recast") and buffs.has(a.recast.buff)

func is_core(id: String) -> bool:
	return Arts.node(tree(), id).get("kind", "") == "c"

## 現在為什麼不能用這一招，空的是可以用
func blocked(id: String) -> String:
	var a := spec(id)
	if _resumes(id):
		return ""
	var again := renew(a)
	if cds.has(id) and not again and not (a.has("read") and buffs.has("read")):
		return "冷卻中"
	var no := profile.growth.clash(id)
	if no != "":
		return no
	if a.get("need", "") == "arrow" and ammo() <= 0:
		return "沒有箭"
	if a.get("need", "") == "hide" and not hidden():
		return "要在潛影中"
	if a.get("tag", []).has("throw") and not is_core(id) and not again and weapon_id() == "dagger":
		if world.fxs.knives.out(self):
			return "刀還沒飛回來"
		if buffs.has("restock"):
			return "短劍還沒補好"
	if _bare and not again:
		return "槍還沒回來"
	if is_core(id) and ult < core_cost() and not again:
		return "核心還沒集滿"
	if _no_saya and a.get("tag", []).has("iai") and a.seq[0].get("sheathed", false):
		return "刀鞘不在身上"
	if _out and not again and (a.get("need", "") == "shield" or id == "off:shield"):
		return "盾還沒回來"
	if mp < a.get("mp", 0) * _thrift(a) and not again:
		return "魔力不足"
	if gems + 0.001 < gem_cost(a) and not again:
		return "魔石還沒充好"
	if again and a.get("air", false) and on_ground:
		return "要在空中再按"
	if st <= 0.0 and a.get("st", 0) > 0 and not _easy:
		return "耐力不足"
	return ""

# ---------- 魔石 ----------
func gem_max() -> float:
	return GEMS + perk("gemmax")

func gem_cost(a: Dictionary) -> float:
	return 0.0 if buffs.has("gemfree") else a.get("gem", 0)

## 充好 n 顆。say 是要不要告訴玩家
func charge_gem(n: float, say: bool = false) -> void:
	if weapon_id() != "relic" or gems >= gem_max():
		return
	gems = minf(gem_max(), gems + n)
	if say:
		_say("魔石 +%s" % Arts.num(n), "g")
		snd("rune", 1.2, -2.0)

## 自己慢慢回充。魔導具留守在外面的時候充不了
func _recharge(dt: float) -> void:
	gem_wait -= dt
	if world.sandbox.nocd:
		gems = maxf(gems, gem_max())
	elif gem_wait <= 0.0 and gems < gem_max() and world.fxs.relics.post_of(self) == null:
		var full := int(gems)
		gems = minf(gem_max(), gems + dt / GEM_T * (1.0 + perk("gem") / 100.0))
		if int(gems) > full and weapon_id() == "relic":
			snd("rune", 1.6, -10.0)

## 盾與護符擋掉了多少：存起來留給下一次核心技能
func shielded(v: float) -> void:
	if v <= 0.0 or remote:
		return
	bank = minf(BANK * (2.0 if perk("bankmax") > 0.0 else 1.0), bank + v * perk("bank") / 100.0)
	if perk("wardheal") > 0.0:
		mend(perk("wardheal") / 100.0)

## 續詠：剛才滾到一半的那個咒還接得回去
func _resumes(id: String) -> bool:
	return _paused.get("id", "") == id and world.time - _paused.t < PAUSE

func _thrift(a: Dictionary) -> float:
	return 0.0 if _third(a) else maxf(0.3, 1.0 - perks("mpc", a.get("tag", [])) / 100.0)

## 三疊：這一次放風屬性招式是不是第三次
func _third(a: Dictionary) -> bool:
	return perk("third") > 0.0 and breath % 3 == 2 and _windy(a)

func _windy(a: Dictionary) -> bool:
	return a.get("tag", []).has("wind") and not a.get("tag", []).has("core")

func start(id: String) -> bool:
	var key := _keyed and want == id      # 招式自己接的下一招（want 對不上）不算親手按的
	want = ""
	_keyed = false
	var a := spec(id)
	if a.is_empty():
		return false
	var why := blocked(id)
	if why != "":
		_say(why, "d")
		Sfx.play("tick", 0.6)
		return false
	_clean()
	manual = key and not remote
	var off := id.begins_with("off:")
	var tags: Array = a.get("tag", ["light", "off"])
	lv = 1 if off else maxi(1, profile.growth.level(id))
	tier = 1 if off else Arts.tier(lv)
	adv = 0 if off else profile.growth.extra(id)
	var back: bool = _resumes(id)      # 已經付過的不再付
	var again := renew(a)
	if manual and not again and a.get("recast", {}).get("how", "") == "let":      # 放開的那一刻發動第二段
		_fuse = id
		_lit = false
	elif _fuse == id:
		_fuse = ""
	_turn = _turn + 1 if again else 0
	var free := _third(a) and not again
	var tread: bool = buffs.has("tread") and tags.has("air") and not again      # 踏勢：踩中之後的下一跳
	if tread:
		buffs.erase("tread")
	if not again and not back:
		if not _easy and not tread:
			st = maxf(0.0, st - a.get("st", 0) * maxf(0.3, 1.0 - perks("st", tags) / 100.0))
			st_t = 0.75
		_easy = false
		mp -= a.get("mp", 0) * _thrift(a)
	elif again and a.recast.get("pay", false):      # 連墊：再按一次一樣要耗耐力
		st = maxf(0.0, st - a.get("st", 0) * maxf(0.3, 1.0 - perks("st", tags) / 100.0))
		st_t = 0.75
	var stock_gems := gems
	if (a.has("gem") or a.get("drain", false)) and not again:
		gems = 0.0 if a.get("drain", false) else gems - gem_cost(a)
		gem_wait = GEM_WAIT
		buffs.erase("gemfree")
	var plus := perks("dmg", tags) + (0.0 if a.has("split") or a.has("wake") else 5.0 * adv) + gift + spite
	gift = 0.0
	spite = 0.0
	if tread:
		plus += perk("tread")
		_say("踏勢", "g")
	var pw := Arts.power(lv) * _attr(tags) * _grip()
	var sure := 0.0
	if buffs.has("read"):      # 反擊斬、盾擊自己的倍率之外，看破反擊照樣加
		pw *= a.get("read", 1.0)
		plus += perk("read")
		sure = perk("readcrit")
		buffs.erase("read")
	if buffs.has("onebreath") and tags.has("shot") and not again:      # 一息：只管這一招
		buffs.erase("onebreath")
		pw *= 1.7
		sure += 100.0
		_say("一息", "g")
	if free:
		plus += perk("third")
		_say("三疊", "g")
	if _windy(a) and not again:
		breath += 1
	var flow: bool = tags.has("iai") and (buffs.has("flow") or buffs.has("sheath"))
	if loan > 0.0 and tags.has("smash") and id != "f-brace" and not again:
		if buffs.has("loan"):
			plus += loan
			_say("借勁 +%d%%" % roundi(loan), "y")
		loan = 0.0
		buffs.erase("loan")
	if flow and buffs.has("flow"):
		plus += perk("flow")
	elif flow:      # 刀本來就收在鞘裡
		plus += perk("sheath")
	buffs.erase("sheath")
	ctx = {"pw": pw * (1.0 + plus / 100.0), "tags": tags, "core": is_core(id), "id": id, "soak": 0.0, "crit": perks("crit", tags) + sure, "hid": hidden(), "gems": stock_gems, "turn": _turn, "origin": pos}
	if ctx.core and bank > 0.0 and not again:      # 蓄盾：擋下來的一次還回去
		ctx.soak = bank
		_say("蓄盾 +%d" % roundi(bank), "y")
		bank = 0.0
	if again:      # 剩得愈久，收尾愈痛
		ctx.stock = clampf(buffs[a.recast.buff] / a.recast.T, 0.0, 1.0)
	if not a.get("quiet", false):
		buffs.erase("hide")
		shown = 0.0
	if again or back:
		pass
	elif ctx.core:
		ult = maxf(0.0, ult - core_cost())
		mp = minf(100.0, mp + perk("coremp"))
	else:
		var o := off_id()
		var cd: float = Arts.OFFS["" if o == weapon_id() else o].cd if off else a.cd * (0.85 if tier >= 2 and not a.has("t2") else 1.0) * maxf(0.4, 1.0 - perks("cd", tags) / 100.0) * (1.0 - perk("thirdcd") / 100.0 if free else 1.0) * (1.0 - perk("treadcd") / 100.0 if tread else 1.0)
		cds[id] = [cd, cd]
	if a.get("need", "") == "arrow":
		profile.add("arrow", -1)
	art = id
	seq = a.seq.filter(_uses)
	_i = a.recast.at if again else 0
	_rep = 0
	_loop = 0
	_back = 0
	_seen.clear()
	_swept.clear()
	if flow:
		buffs.erase("flow")
		if seq[0].get("pose", "") in ["stance", "seiza"] and not seq[0].has("guard"):      # 免蓄勢
			_i = 1
			if seq[0].has("store"):
				ctx.stock = 1.0
	if back:
		_i = _paused.i
	elif buffs.has("primed") and not again and not ctx.core and id != "w-prime" and seq[0].has("chant"):      # 備咒：早就唸好了
		buffs.erase("primed")
		_i = 1
	if not off:
		world.used(id)
	_enter()
	if back:
		t = cur.dur * _paused.k
		_said = ceili(_paused.k * cur.chant.split("／").size())
	_paused = {}
	return true

## 備咒：下一個法術不用唸
func prime(secs: float) -> void:
	buffs.primed = maxf(buffs.get("primed", 0.0), secs)
	_say("備咒", "y")

## 這個動作要不要做
func _uses(d: Dictionary) -> bool:
	return _met(d.get("only", 0))

## 條件：數字是要強化到第幾段，"x" 學了進階、"a"、"b" 二選一選了哪個，前面加減號是反過來；陣列是全部都要
func _met(o) -> bool:
	if o is int:
		return tier >= o
	if o is Array:
		return o.all(_met)
	match o:
		"x": return adv > 0
		"-x": return adv == 0
		"a": return adv == 1
		"b": return adv == 2
		"-a": return adv != 1
		"-b": return adv != 2
	return false

## 動作的 when：做到這裡才看，不成立就跳過
func _fit(o) -> bool:
	if o is Array:
		return o.all(_fit)
	var k: String = o.trim_prefix("-")
	var v: bool
	match k:
		"mount": v = perch != null
		"miss": v = not ctx.get("hit", false)
		"fooled": v = ctx.get("clash", false) or ctx.get("slipped", false)
		_: v = ctx.get(k, false)
	return v != o.begins_with("-")

## 後面還有沒有要做的動作
func _more() -> bool:
	return range(_i + 1, seq.size()).any(func(j): return not seq[j].has("when") or _fit(seq[j].when))

## 強化（x2～x4）、進階與覺醒（xx）、二選一（xa、xb）的欄位一層一層蓋上去，最後照蓄了多少往 most 靠過去
func res(d: Dictionary) -> Dictionary:
	var o := _grown(d)
	var k := _swap(d, adv)
	if k != "":
		o = o.merged(_grown(d[k]), true)
	var s: float = ctx.get("stock", 0.0)
	if s > 0.0 and o.get("most") is Dictionary:
		o = o.duplicate()
		for q in o.most:
			o[q] = lerpf(o.get(q, 0.0), o.most[q], s)
	return o

func _grown(d: Dictionary) -> Dictionary:
	var o := d
	for i in range(2, tier + 1):
		var k: String = ["x2", "x3", "x4"][i - 2]
		if d.has(k):
			o = o.merged(d[k], true)
	return o

## 重複幾次：兩個數字是 [平常, 第 10 級]，四個數字是每一段各幾次
func _times(l: Array) -> int:
	return l[tier - 1] if l.size() == 4 else l[1 if tier >= 3 else 0]

## 第 n 個動作還在做嗎。被打斷的時候編號不會變，跟著動作走的特效要用這個問，不能只比編號
func doing(n: int) -> bool:
	return serial == n and art != ""

func _enter() -> void:
	serial += 1
	if seq[_i].has("sated"):      # 架槍反衝：吃下多少力道，就衝多遠
		ctx.stock = clampf(ctx.soak / seq[_i].sated, 0.0, 1.0)
	cur = res(seq[_i]).duplicate()
	_full = false
	_done.clear()
	_tk = [0.0, 0.0]
	_said = 0
	since_fire = 9.0
	_high = 0.0
	if cur.has("meet"):
		ctx.erase("met")
	if _calm > 1.0:      # 蓄勁：站定了一秒才出的拳
		ctx.settled = true
	if cur.has("braced") and ctx.get("braced", false):      # 擋刺：剛剛擋到了，這一刺加倍
		ctx.erase("braced")
		cur.dmg *= cur.braced
		_say("擋刺", "y")
	for k in ["clinch", "mow", "strain"]:
		if cur.has(k):
			cur[k] = res(cur[k])
	if cur.has("climb") and _turn > 0:      # 疊高：每多踩一次更痛
		cur.dmg *= 1.0 + cur.climb * _turn
	if not cur.has("dive"):      # 空中重劈接在起跳後面，往前的力道還在
		_leap_t = 0.0
	if perch != null and not cur.has("cling"):      # 從背上下來
		perch = null
		on_ground = false
	var h: bool = cur.get("half", false)
	var f: bool = cur.get("flip", false)
	if h != _half or f != _flip:
		_half = h
		_flip = f
		_place_weapons()
	if not remote:
		_aim(cur.get("aim", ""))
		ctx.dull = cur.stale if cur.has("stale") and _seen.size() > 1 and is_same(_seen[-1], _seen[-2]) else 1.0      # 找不到別人，又刺回同一隻
		if cur.has("steep"):      # 愈做愈重
			ctx.dull *= 1.0 + cur.steep * _rep
		if cur.has("dmg"):
			cur.dmg *= ctx.dull
	if cur.has("ran"):      # 回馬箭：連續跑了多久
		ctx.stock = clampf(_ran / cur.ran, 0.0, 1.0)
		if not cur.get("keepran", false):
			_ran = 0.0
	if weapon_id() == "bow" and cur.get("draw", 0.0) > 0.1 and cur.get("pose", "") in ["bow", "belly"]:
		_draw_in()
	if cur.has("hasten") and _rep > 0:      # 愈做愈快：每一次剩下幾成時間，最快到幾成
		var q: float = maxf(cur.hasten[1], pow(cur.hasten[0], _rep))
		cur.dur *= q
		cur.ev = cur.ev.map(func(e): return [e[0] * q] + e.slice(1))
	if cur.has("chant"):
		cur.dur = cur.dur / (1.0 + cast_speed(ctx.tags) / 100.0)
		world.fxs.circle(self, cur.get("r", 1.1), cur.get("el", "moon"), cur.dur)
		snd(Tones.of(cur.get("el", "moon"), "cast", "eye"), clampf(0.9 / cur.dur, 0.8, 1.4), -2.0)      # 唸得愈久，漲起來愈慢
	if cur.has("anim"):
		atk = {"st": 0, "lunge": 0.0, "arc": 1.0, "reach": 2.0, "dmg": 0, "auto": true}.merged(cur, true)
		combo_n += 1
		stomp = false
		_quaked = false
		arm(true, true)
		set_state("atk")
		var s := Tones.swing(self, cur)
		snd(s[0], s[1], s[2])
	else:
		if cur.pose == "noto":      # 收刀：先握在手上，喀的那一聲才歸鞘
			cur.click = 0.3
			for e in cur.ev:
				if e[1] == "sfx" and e[2][0] == "iai_click":
					cur.click = e[0]
			arm(false, true)
		else:
			arm(not cur.get("sheathed", false), true)
		set_state("art")
	_tint(cur.get("glow", _blade()))

## 招式的拉弓照拉弓速度縮短：只縮拉弓那一段，放箭之後的收勢不變。動作的 swift 是這一招自己快幾倍
func _draw_in() -> void:
	var r: float = minf(PULL, draw_rate() * cur.get("swift", 1.0))
	buffs.erase("quick")
	if r <= 1.0:
		return
	var d: float = cur.draw
	var less := d - d / r
	cur.ev = cur.ev.map(func(e): return [e[0] / r if e[0] <= d else e[0] - less] + e.slice(1))
	cur.draw = d / r
	cur.dur -= less
	if cur.has("cancel"):
		cur.cancel -= less

## 唸咒快幾 %。法杖的主屬性另外再快一成
func cast_speed(tags: Array) -> float:
	var j: int = profile.growth.job() if not remote else -1
	var own: String = Arts.W[tree()].jobs[j].get("own", "") if j >= 0 else ""
	return perks("cast", tags) + (OWN_CAST if own != "" and tags.has(own) else 0.0)

## 刀光的顏色
func _tint(e: String) -> void:
	trail.tint = ArtFx.tone(ArtFx.EL[e][0]) if e != "" else Color.TRANSPARENT

## 武器上附著什麼屬性
func _blade() -> String:
	for b in buffs:
		if Arts.BUFF[b].has("blade"):
			return Arts.BUFF[b].blade
	return ""

func _next(to: int = -1) -> void:
	if to >= 0:
		_i = to
		_enter()
		return
	if cur.has("relay") and ctx.get(cur.relay[0], false):      # 打倒了就撲向下一隻
		ctx.erase(cur.relay[0])
		mend(cur.relay[3])
		if _back + 1 < cur.relay[2] and foe(9.0) != null:
			_back += 1
			_rep = 0
			_i = cur.relay[1]
			_enter()
			return
		set_state("idle" if on_ground else "air")      # 撲完了，或附近沒有人了
		return
	if cur.has("reward") and ctx.get("kill", false) and ctx.get("won", 0) < cur.reward:      # 收割：打倒一個多一次
		ctx.won = ctx.get("won", 0) + 1
		ctx.erase("kill")
	if cur.has("rep") and _rep + 1 < _times(cur.rep) + ctx.get("won", 0) and not (cur.get("fresh", false) and _spent()):
		_rep += 1
		_enter()
		return
	_rep = 0
	if cur.has("again"):      # 這一段和前面幾段一起重複
		_back += 1
		if _back < _times(cur.again.slice(0, -1)):
			_i = cur.again[-1]
			_enter()
			return
		_back = 0      # 後面還可以有另一段
	if cur.has("miss_to"):
		if not cur.get("calm", false):
			_say("露出破綻", "d")
		_next(cur.miss_to)
		return
	_i += 1
	while _i < seq.size() and seq[_i].has("when") and not _fit(seq[_i].when):
		_i += 1
	if cur.get("end", false) or _i >= seq.size():
		_loop += 1
		var a := def_of(art)
		if a.has("loop") and _loop < _times(a.loop):
			_i = 0
			_enter()
			return
		set_state("idle" if on_ground else "air")
		return
	_enter()

## 附近的敵人都刺過了，沒有新的目標
func _spent() -> bool:
	var e = foe(14.0, _seen)
	return e == null or _seen.has(e)

func _clean() -> void:
	art = ""
	cur = {}
	_dash = {}
	_leap_t = 0.0
	gloom = 0.0
	iai_d = 0.0
	grip = null
	if perch != null:
		perch = null
		on_ground = false
	if held != null:
		world.ails.release(held)
		held = null
	if _half or _flip:
		_half = false
		_flip = false
		_place_weapons()
	if _wn.has("dao"):
		_wn["dao"].position = Vector3.ZERO

func set_state(s: String) -> void:
	super(s)
	if art != "" and not s in ["art", "atk"]:
		_clean()

## 半徑 r 內最想打的敵人：近的、推桿方向的優先
func foe(r: float, skip: Array = []):
	if dim > 0.0:      # 煙裡看不遠
		r = minf(r, 3.5)
	var to := input.world_move().normalized() if input.move.length() > 0.25 else dir
	var best = null
	var bd := 1e9
	for e in world.enemies:
		if not e.alive() or absf(e.y - y) > 4.0:
			continue
		var v: Vector2 = e.pos - pos
		var d := v.length()
		if d - e.radius > r:
			continue
		var k := d * (1.35 - 0.45 * v.normalized().dot(to)) + (30.0 if skip.has(e) else 0.0)
		if k < bd:
			bd = k
			best = e
	return best

func _aim(how: String) -> void:
	if how == "keep":
		return
	if how == "stick" and input.move.length() > 0.25:      # 照推桿的方向，不看敵人
		dir = input.world_move().normalized()
		return
	if weapon_id() == "bow" and not cur.has("anim"):
		dir = _aim_dir()
		return
	var e = foe(14.0, _seen) if how == "next" else foe(13.0 if how == "foe" else 5.0)
	if e != null:
		if how == "next":
			_seen.append(e)
			if cur.get("one", false):      # 只認一個對手的，換人就認新的這一個
				ctx.prey = e
		if e.pos.distance_to(pos) > 0.05:
			dir = (e.pos - pos).normalized()
			_dash.erase("face")      # 前一段閃避還差最後一格沒走完（畫面慢的時候），不要又把臉轉回去
	elif input.move.length() > 0.25:
		dir = input.world_move().normalized()

## 到時間的事件做掉。回傳 false 表示中途換成別的動作了
func _tick_events(now: float, dt: float) -> bool:
	var me := cur
	var l: Array = cur.get("ev", [])
	for i in l.size():
		var e: Array = l[i]
		if now >= e[0] and not i in _done:
			_done.append(i)
			if e.size() < 4 or _met(e[3]):
				ArtEvents.run(self, e[1], e[2] if e.size() > 2 else {})
			if me != cur or art == "":
				return false
	for k in 2:
		var key: String = ["tick", "tick2"][k]
		if cur.has(key):
			_tk[k] -= dt
			if _tk[k] <= 0.0:
				_tk[k] += cur[key][0]
				ArtEvents.run(self, cur[key][1], cur[key][2])
	if cur.has("chant"):
		var say: PackedStringArray = cur.chant.split("／")
		if _said < say.size() and now >= cur.dur * _said / say.size():
			world.say(ground() + Vector3(0, 2.25, 0), say[_said], "g")
			_said += 1
	return true

func _tick_art(dt: float) -> void:
	if cur.has("dive"):
		_dive(dt)
	var now := t + dt
	gloom = cur.get("gloom", 0.0)
	since_fire += dt
	yaw = lerp_angle(yaw, atan2(dir.x, dir.y), 1.0 - exp(-24.0 * dt))
	if cur.has("inv") and now >= cur.inv[0] and now <= cur.inv[1]:
		inv = maxf(inv, 0.06)
	if cur.get("draw", 0.0) > 0.0 or cur.get("kneel", false) or cur.get("track", false):
		if since_fire > 1.0:
			_aim(cur.get("aim", "foe"))
	if not _tick_events(now, dt):
		return
	if cur.has("onland") and state == "atk" and on_ground and t > atk.a0:
		_land_events()
	if held != null and not held.alive():      # 抓在手上時被別人打死
		held = null
	if cur.has("hold") and held != null:
		world.ails.hold(held, self, cur.hold[0], cur.hold[1])
	if cur.has("whirl"):      # 帶著人整圈轉
		if not ctx.has("face"):
			ctx.face = dir
		dir = ctx.face.rotated(cur.whirl * TAU * (pow(clampf(t / cur.dur, 0.0, 1.0), cur.ramp) if cur.has("ramp") else smoothstep(0.0, 1.0, t / cur.dur)))      # ramp：愈轉愈快
	if cur.has("mow") and held != null:
		world.fxs.grapples.mow(self, cur.mow)
	if cur.get("crush", false) and held != null:      # 推行：腳在跑，人卻沒有往前，就是把牠推到撞上東西了
		var gone: float = pos.distance_to(ctx.get("trod", pos + dir))
		ctx.trod = pos
		if t > 0.2 and gone < vnow.length() * dt * 0.35:
			ctx.walled = true
			_next()
			return
	if cur.has("gaff") and held != null:      # 挑在槍尖上，跟著槍一路甩過頭頂
		var up := gaff_at()
		world.ails.hold(held, self, cos(up) * cur.gaff[2], maxf(0.1, sin(up) * cur.gaff[2] + 0.4))
	if cur.has("swoop") and not on_ground:
		vy = minf(vy, -cur.swoop)
	if cur.get("trail", false) and world.time - _ghost_t > 0.05 and vnow.length() > 5.0:
		_ghost_t = world.time
		world.fx.after_image(self, ArtFx.EL[cur.get("glow", "gold")][0])
	if cur.get("pose", "") == "noto":
		var c: float = cur.click
		iai_d = lerpf(0.30, 0.05, smoothstep(0.0, c - 0.04, now)) if now < c else 0.0
		_wn["dao"].position = Vector3(0, 0, -iai_d)
		if now >= c and not cur.has("shut"):      # 鞘走：收刀的那一聲之後，下一刀不用蓄勢
			cur.shut = true
			if perk("resheath") > 0.0:
				buff("flow", 5.0)
	if cur.has("meet") and not cur.has("march") and now > cur.meet[0] and foe(cur.meet[1]) != null:
		ctx.met = true
		_next()
		return
	if cur.get("once", false) and ctx.get("got", false):      # 接住了就不用再等
		_next()
		return
	if cur.has("store"):      # 蓄力：看現在蓄到幾成
		ctx.stock = minf(cur.get("cap", 1.0), now / cur.store)
	if perch != null and cur.has("cling") and not _ride(dt):
		return
	if cur.has("clinch") and not _clinch(now, dt):
		return
	if cur.has("march"):      # 自己一直往前跑，推桿只能慢慢轉向
		if input.move.length() > 0.25:
			dir = dir.rotated(clampf(dir.angle_to(input.world_move()), -cur.get("steer", 2.4) * dt, cur.get("steer", 2.4) * dt))
		_drive(dir * cur.march * smoothstep(0.0, 0.5, now), dt)
		if cur.has("meet") and now > cur.meet[0] and foe(cur.meet[1]) != null:
			_next()
			return
	if cur.has("pan"):      # 站著慢慢轉：推桿往哪裡就往哪裡轉，沒推就跟著最近的敵人
		var to := dir
		if input.move.length() > 0.25:
			to = input.world_move()
		elif foe(14.0) != null:
			to = foe(14.0).pos - pos
		dir = dir.rotated(clampf(dir.angle_to(to), -cur.pan * dt, cur.pan * dt))
	if cur.has("walk") and input.move.length() > 0.15:
		var mv := input.world_move().normalized()
		_drive(mv * cur.walk * minf(1.0, input.move.length()), dt)
		if not cur.has("draw") and foe(6.0) == null:
			dir = mv
	if cur.has("shove"):      # 被對方的力道推著往後退，愈退愈慢
		_drive(-dir * cur.shove * exp(-5.0 * t), dt)
	if _leap_t > 0.0 and not on_ground:
		_leap_t -= dt
		_drive(_leap, dt)
	# 收招或提早結束
	var dur: float = cur.dur
	var down := pressing()
	if manual:      # 親手按的：按著是準備，放開才出手（見 Holds）
		_ripen(now, down)
		if cur.get("release", false) and not down and now > Holds.MIN:
			_next()
			return
		if cur.get("leave", false) and (not down and now > cur.get("a1", 0.12) or input.roll > 0.0 and (now > 0.12 or _rep > 0)):      # 放開就收尾，這一下先打完
			input.roll = 0.0
			_next(seq.size() - 1)
			return
	else:
		if cur.get("release", false) and now > 0.25 and want == art:
			want = ""
			_next()
			return
		if cur.get("leave", false) and (now > 0.12 or _rep > 0) and (want == art or input.roll > 0.0):      # 提早收手：直接做最後一個動作
			want = ""
			input.roll = 0.0
			_next(seq.size() - 1)
			return
	if cur.has("chant") and input.roll > 0.0 and now > 0.1 and not cur.get("armor", false):      # 詠唱可以翻滾取消
		if perk("resume") > 0.0:
			_paused = {"id": art, "i": _i, "k": clampf(now / cur.dur, 0.0, 0.95), "t": world.time}
		set_state("idle")
		return
	var a := def_of(art)
	var last: bool = not cur.has("miss_to") and (cur.get("end", false) or not _more()) and (not a.has("loop") or _loop + 1 >= _times(a.loop)) and (not cur.has("rep") or _rep + 1 >= _times(cur.rep))
	var can: float = cur.get("cancel", maxf(cur.a1 + 0.06, dur - 0.28) if cur.has("anim") else dur - 0.12)
	if last and now > can and on_ground and (want != "" or input.roll > 0.0 or input.jump > 0.0 or _buf_light > 0.0 or _buf_heavy > 0.0 or input.block and not cur.has("guard") or _ult_buf > 0.0):
		set_state("idle")
		if want != "":
			start(want)
		return
	if now >= dur and not (cur.get("anim", "") == "plunge" and not on_ground):
		if manual and down and waits():      # 蓄滿、唸完了還按著：先扣住，放開才出手
			t = dur - dt
			if cur.has("chant"):
				world.fxs.keep_circle(self)
			return
		_next()

## 這個動作做完了還可以按著不放：蓄力（自己往前跑的不行）與詠唱
func waits() -> bool:
	return cur.has("store") and cur.get("release", false) and not cur.has("march") or cur.has("chant")

## 蓄滿、唸完的那一刻提醒一下：可以放開了
func _ripen(now: float, down: bool) -> void:
	if _full or not down:
		return
	var ripe: bool = cur.has("store") and cur.get("release", false) and ctx.get("stock", 0.0) >= cur.get("cap", 1.0) or cur.has("chant") and now >= cur.dur
	if ripe:
		_full = true
		rig_flash = 0.7
		Sfx.play("tick", 1.4)
		_say("蓄滿" if cur.has("store") else "詠唱完成", "y")

## 介面畫「按住中」的那一條用：{k 0～1 的進度, full 可以放開了, cue 寫什麼, drain 是倒數（愈來愈少）}。沒有在按住就是空的
func hold_bar() -> Dictionary:
	if state == "iai":
		return {"k": iai_c, "full": iai_c >= 1.0, "cue": Holds.CUE.rift[int(iai_c >= 1.0)], "drain": false} if iai_p == 0 else {}
	if _fuse != "" and pressing(_fuse):
		var r: Dictionary = spec(_fuse).recast
		if buffs.has(r.buff):
			return {"k": clampf(buffs[r.buff] / r.T, 0.0, 1.0), "full": true, "cue": r.get("cue", "放開發動"), "drain": true}
	if art == "" or not manual or not pressing():
		return {}
	if cur.has("store") and cur.get("release", false):
		var k: float = clampf(ctx.get("stock", 0.0) / cur.get("cap", 1.0), 0.0, 1.0)
		return {"k": k, "full": k >= 1.0, "cue": Holds.CUE.charge[int(k >= 1.0)], "drain": false}
	if cur.get("release", false):
		return {"k": clampf(1.0 - t / cur.dur, 0.0, 1.0), "full": true, "cue": Holds.CUE.keep[0], "drain": true}
	if cur.get("leave", false):
		var n: int = _times(cur.rep) if cur.has("rep") else 1
		return {"k": clampf(1.0 - (_rep + t / cur.dur) / n, 0.0, 1.0), "full": true, "cue": Holds.CUE.more[0], "drain": true}
	if cur.has("chant"):
		var k: float = clampf(t / cur.dur, 0.0, 1.0)
		return {"k": k, "full": _full, "cue": Holds.CUE.chant[int(_full)], "drain": false}
	return {}

## 按著的鍵：連續的招條件成立就自動接下一次；看準時機的招，放開的那一刻發動第二段
func _hold_keys() -> void:
	if _pend != "":      # 按下去的時候還在別的動作裡：鍵還按著就一直算數，核心鍵本來就是這樣（見 PlayerActor 的 _ult_buf）
		if art == _pend or not pressing(_pend) or blocked(_pend) != "":
			_pend = ""
		elif want == "" or want == _pend:
			press(_pend, true)
	if _fuse != "":
		var live := renew(spec(_fuse))
		var down := pressing(_fuse)
		if live and down:
			_lit = true
		elif live and (_lit or spec(_fuse).recast.get("eager", false)):
			press(_fuse, true)
			_fuse = ""
		elif not live and art != _fuse:
			_fuse = ""
	var k := _key_down()
	if k == "" or art != "" and art != k:
		return
	var a := spec(k)
	if a.get("recast", {}).get("how", "") == "chain" and renew(a) and blocked(k) == "":
		press(k, true)

## 穿挑：槍現在抬到幾度（弧度）。gaff 是 [從幾度, 到幾度, 敵人離人多遠]
func gaff_at() -> float:
	return deg_to_rad(lerpf(cur.gaff[0], cur.gaff[1], smoothstep(0.0, 1.0, t / cur.dur))) if cur.has("gaff") else 0.3

## 空中的重劈：在最高點把劍甩到背後（a0 之前），再連人帶劍掉下來。劍揮到哪裡看離地多高，所以人落地的那一瞬間劍剛好砸進土裡
func _dive(dt: float) -> void:
	if on_ground:
		return
	if t + dt < atk.a0:
		vy = maxf(vy, -cur.get("sink", 1.0))
		return
	var h := y - Forest.height(pos.x, pos.y)
	if _high <= 0.0:
		_high = maxf(h, 0.3)
		vy = minf(vy, -cur.dive)
	vy -= 45.0 * dt
	t = lerpf(atk.a0, atk.a1 - 0.01, clampf(1.0 - h / _high, 0.0, 1.0)) - dt

## 掛在大型敵人背上：一直耗耐力，見底就被甩下來。steer 是硬拉著牠往推桿的方向走。回傳 false 是已經下來了
func _ride(dt: float) -> bool:
	var c: Dictionary = cur.cling
	st_t = 0.5
	st -= c.get("st", 0.0) * dt * maxf(0.3, 1.0 - perks("st", ctx.tags) / 100.0)
	if not perch.alive():      # 牠倒了，跟著下來
		set_state("air")
		return false
	if st <= 0.0:
		st = 0.0
		_say("被甩下來", "d")
		_damage(0.0, -perch.facing(), 2)
		return false
	if cur.has("strain") and world.fxs.grapples.choke(self, cur.strain, dt):
		_next()
		return false
	if c.has("steer") and input.move.length() > 0.25 and not perch.ghost:
		var to := input.world_move().normalized()
		perch.shift(perch.pos + to * c.steer * dt)
		perch.face(atan2(to.x, to.y), 2.0, dt)
	return true

## 纏劍：壓住對方的武器，一直補到時間到。自己一被打斷就鬆開。回傳 false 是已經換到別的動作了
func _clinch(now: float, dt: float) -> bool:
	var c: Dictionary = cur.clinch
	var e = ctx.get("bound")
	if e == null:
		e = foe(c.r)
		if e == null or e.hover > 1.6:
			_say("沒搆到", "d")
			set_state("idle")
			return false
		if e.resist() >= 3:      # 正在使盡全力的時候壓不住
			_say("壓不住", "d")
			Sfx.play("parry", 0.7)
			vel = (pos - e.pos).normalized() * 6.0
			set_state("idle")
			return false
		ctx.bound = e
		ctx.clinched = 0.0
		ctx.nicked = 0.0
		if c.has("press"):      # 壓槍：槍桿從上往下砸在牠身上，順勢壓住
			dir = (e.pos - pos).normalized() if e.pos.distance_to(pos) > 0.05 else dir
			hurt(e, res(c.press), dir)
			if c.get("flat", false):      # 拳：整隻壓得側躺在地上
				world.fxs.grapples.lay(e, self)
			_say("壓住", "y")
			Sfx.play("thud", 0.6, 3.0)
			quake(0.3)
		else:
			if not c.get("soft", false):      # 倒鉤拖行只是勾著走，不算破防
				e.stagger()
			_say(c.get("cry", "纏住"), "y")
			Sfx.play("parry", 0.85)
	var to: Vector2 = e.pos - pos
	if not e.alive() or now > c.T * (0.5 if e.boss else 1.0) or to.length() > c.r + e.radius + 1.0:
		_next()
		return false
	if to.length() > 0.05:
		dir = to.normalized()
	ctx.clinched -= dt
	if ctx.clinched <= 0.0:
		ctx.clinched = 0.2
		hurt(e, {"dmg": 0.0, "press" if c.has("press") else "bind": 0.4}, dir, ctx, false, true)
	if c.has("cut"):
		ctx.nicked -= dt
		if ctx.nicked <= 0.0:
			ctx.nicked = c.gap
			hurt(e, res(c.cut), dir)
			snd("cut", 1.2, -5.0)
	if randf() < dt * 16.0 and not c.has("press"):      # 兩把武器磨出火花
		world.fx.sparks(ground() + Vector3(dir.x * 0.9, 1.15, dir.y * 0.9), 2)
	if cur.has("walk") and not e.boss and not e.ghost:      # 拖著走
		world.fxs._drag(e, pos + dir * (e.radius + 1.0))
	return true

## e 站不穩：正被打退、暈著，或人還在半空
func reeling(e) -> bool:
	return e.stun_state() or e.state in ["flinch", "skid"] or e.push.length() > 1.0 or world.ails.lifted(e)

## 原本的步伐每格會煞車，先把煞車的量補回來
func _drive(v: Vector2, dt: float) -> void:
	vcur = v + v.normalized() * 34.0 * dt

func step(dt: float) -> void:
	if remote:
		_fade_buffs(dt)
		if not sneak:
			for k in ["hide", "night", "prowl"]:
				buffs.erase(k)
		super(dt)
		_aura(dt)
		return
	_count_down(dt)
	wounds.step(dt)
	if input.tend != _was_tend:      # 按下去之後先記著，出招收完就開始處理
		_was_tend = input.tend
		_ask_tend = input.tend
	if input.art >= 0:
		press_slot(input.art, true)
		input.art = -1
	_hold_keys()
	if input.swap > 0.0:
		input.swap = 0.0
		press_off()
	if input.pose > 0.0:
		input.pose = 0.0
		next_pose()
	if world.nearest_enemy(pos, 14.0) != null:      # 附近有對手就不要自動收刀
		_peace = 0.0
	shown += dt
	if buffs.has("sheath") and armed and sheath_t <= 0.0:      # 舉刀格擋之類的，刀已經出鞘
		buffs.erase("sheath")
	if world.sandbox.core:      # 慢慢補，才看得出次元斬失敗扣了多少
		ult = minf(100.0, ult + (0.0 if state == "iai" else 40.0 * dt))
	_basics(dt)
	if on_ground:
		_hopped = false
	elif state == "air" and input.jump > 0.0 and buffs.has("floaty") and not _hopped:      # 浮步：在半空中再跳一次
		_hopped = true
		input.jump = 0.0
		vy = JUMP_V * 1.15
		snd("jump", 1.4, -4.0)
		world.fxs.spray(ground() + Vector3(0, 0.1, 0), 10, 2.0, ArtFx.EL.dark, 1.0)
	if art != "":
		_tick_art(dt)
	elif want != "" and (state in ["idle", "run", "block", "ready", "draw", "shot"] and on_ground or state == "air" and spec(want).get("air", false) and renew(spec(want))):
		start(want)
	elif state == "atk" and t > atk.a1 + 0.02 and on_ground:      # 普攻打到之後就能接招
		if want != "":
			start(want)
		elif _ult_buf > 0.0:
			_ult_buf = 0.0
			use_core(true)
	super(dt)
	if state == "atk" and art == "":
		if _wave_at >= 0.0 and t >= _wave_at:
			_wave_at = -1.0
			var big: bool = _wave_big and edge.get("big", false)
			var c := ctx
			if _wave_el == "moon":      # 附刃放出去的也是劍氣、也是月屬性，兩種被動都吃得到
				ctx = moonlight(["wave", "moon"])
				ctx.hid = c.hid
			ArtEvents.run(self, "wave", {"edge": true, "dmg": (62.0 if big else 26.0) * edge.get("thick", 1.0), "size": 3.2 if big else 1.3, "v": 15.0, "life": 0.6 if big else 0.5, "roll": randf_range(-0.2, 0.2) if big else randf_range(-0.5, 0.5), "heavy": big, "el": _wave_el, "burn": 2.0 if _wave_el == "fire" else 0.0})
			ctx = c
		if _cast_at >= 0.0 and t >= _cast_at:
			_cast_at = -1.0
			ArtEvents.run(self, "fire", atk.cast)
	else:
		_wave_at = -1.0
		_cast_at = -1.0
	_aura(dt)

func _count_down(dt: float) -> void:
	for k in cds.keys():
		cds[k][0] -= dt
		if cds[k][0] <= 0.0 or world.sandbox.nocd:
			cds.erase(k)
	_moon_t -= dt
	_surge_t -= dt
	for i in range(moons.size() - 1, -1, -1):
		moons[i] -= dt
		if moons[i] <= 0.0:
			moons.remove_at(i)
	_fade_buffs(dt)
	want_t -= dt
	if want_t <= 0.0:
		want = ""
		_keyed = false
	_rage_t -= dt
	if _rage_t <= 0.0:
		rage = 0
		_streak = 0
	_sharp -= dt
	_calm = _calm + dt if vnow.length() < 0.4 else 0.0
	if world.sandbox.nocd:
		mp = 100.0
	bog -= dt
	dim -= dt
	if not buffs.has("hide"):      # 現身了，潛影帶來的也跟著散
		buffs.erase("night")
		buffs.erase("prowl")
	_recharge(dt)

func _fade_buffs(dt: float) -> void:
	for k in buffs.keys():
		buffs[k] -= dt
		if buffs[k] <= 0.0:
			buffs.erase(k)

## 通用頁的「動作」：連翻、受身、起身斬。衝刺斬在 _melee
func _basics(dt: float) -> void:
	_run = minf(0.6, _run + dt) if state == "run" and vnow.length() > 3.4 else maxf(0.0, _run - 1.5 * dt)      # 停下來 0.2 秒內還算在跑
	_rested = 0.0 if vnow.length() > 2.5 else _rested + dt
	_ran = 0.0 if _rested > 0.25 else _ran + (dt if _rested <= 0.0 else 0.0)
	_rolled = 1.0 if state == "roll" else maxf(0.0, _rolled - dt)
	if state == "draw" and draw_t < 0.7 and _rolled > 0.0 and perk("snapdraw") > 0.0:      # 搭箭：翻滾的時候箭就搭上去了
		_rolled = 0.0
		draw_t = 0.7
	if state in ["down", "hurt"]:
		t += dt * perk("rise") / 100.0
	if state == "atk" and _streak >= 10 and perk("tempo") > 0.0:      # 加速：連續打中十下、二十下、三十下各快一次。不可以一格就跳過判定的時間
		var q: float = t + dt * mini(3, _streak / 10) * perk("tempo") / 100.0
		t = minf(q, maxf(t, atk.a1 - 1.5 * dt)) if t < atk.a1 else q
	if st <= 0.0:
		return
	var way := input.world_move().normalized() if input.move.length() > 0.25 else Vector2.ZERO
	if state == "roll" and _rolls == 1 and t > 0.28 and input.roll > 0.0 and perk("chain") > 0.0:
		_second = true
		_roll(way)
		_second = false
	elif state == "down" and t < 0.45 and input.roll > 0.0 and perk("tech") > 0.0:
		_say("受身", "y")
		var safe := inv
		_roll(way if way != Vector2.ZERO else vel.normalized())
		inv = maxf(inv, safe)      # 倒地本來就有的無敵時間留著
		vel = Vector2.ZERO
	elif state == "down" and t > 0.30 and weapon_id() == "bow":
		if input.attack and ammo() > 0 and perk("rising") > 0.0:
			_say("起身射", "y")
			_shove = true
			_fire(wdef(), 1.0)
			_shove = false
			inv = maxf(inv, 0.6)
	elif state == "down" and t > 0.30 and (_buf_light > 0.0 or _buf_heavy > 0.0) and perk("rising") > 0.0:
		var up: Dictionary = RISING_BY.get(weapon_id(), RISING)
		_say(up.name, "y")
		_melee(up)
		inv = maxf(inv, 0.6)

func _roll(mvn: Vector2) -> void:
	_rolls = 2 if _second else 1
	super(mvn)

func _bump(e, to: Vector2) -> void:
	world.hitstop(0.06)
	var c := {"pw": profile.melee_mul(), "tags": ["roll"], "core": false, "soak": 0.0, "crit": 0.0, "hid": false}
	hurt(e, KAO, to, c)
	if e.alive() and not e.flying:
		world.fxs.hurls.add(self, c, KAO.push, e, to)

func roll_cost() -> float:
	return super() * wounds.roll_mul() * (0.5 if _second else 1.0) * (1.5 if buffs.has("grit") else 1.0)

# ---------- 架式 ----------
## 學過哪幾種架式
func poses() -> Array:
	if perk("sheath") > 0.0:      # 刀不擺架式，長按是把刀收回鞘裡
		return ["sheath"]
	if perk("prime") > 0.0:      # 法杖是先把咒唸好
		return ["prime"]
	if perk("pour") > 0.0:       # 魔導具是把魔力灌進魔石
		return ["pour"]
	return STANCES.filter(func(k): return perk(k) > 0.0)

## 換下一種架式：撐兩分鐘，同時只有一種，換武器就散掉
func next_pose() -> void:
	var l := poses()
	if l.is_empty() or not alive() or art != "" or not state in ["idle", "run", "block", "air"]:
		return
	if l[0] == "sheath":
		_seat()
		return
	if l[0] == "prime":
		if on_ground:
			start("w-prime")
		return
	if l[0] == "pour":
		_pour()
		return
	if st < POSE_ST:
		_say("耐力不足", "d")
		return
	var now := l.find_custom(func(k): return buffs.has(k))
	var k: String = l[(now + 1) % l.size()]
	for q in STANCES:
		buffs.erase(q)
	st -= POSE_ST
	st_t = 0.5
	buffs[k] = perk("grit") if k == "grit" else 120.0
	_say(Arts.BUFF[k].name, "y")
	snd({"grit": "charge_might", "ward": "steel_up", "fury": "fire_cast"}[k], 1.2, 0.0)
	world.fxs.spray(ground() + Vector3(0, 0.9, 0), 14, 2.4, ArtFx.EL[{"grit": "red", "ward": "steel", "fury": "fire"}[k]], 0.0)

## 納刀：收進鞘裡，八秒內的下一次輕擊變成拔刀
func _seat() -> void:
	if off_id() == "shield":
		_say("拿著盾就扶不了刀鞘", "d")
	elif _no_saya:
		_say("刀鞘不在身上", "d")
	else:
		buffs.sheath = 8.0
		sheath_t = 0.0      # 刀正拔到一半也收得回去
		arm(false)
		snd("iai_slide", 1.2, -6.0)
		_say("納刀", "y")

func _kept() -> bool:
	return buffs.has("sheath")

## 灌注：花自己的魔力，魔石馬上充好三顆
func _pour() -> void:
	if gems >= gem_max():
		_say("魔石是滿的", "d")
	elif mp < POUR[0]:
		_say("魔力不足", "d")
	else:
		mp -= POUR[0]
		charge_gem(POUR[1], true)
		world.fxs.spray(ground() + Vector3(0, 1.2, 0), 16, 2.4, ArtFx.EL.moon, 0.0)

## 撿回丟出去的刀鞘：那一招馬上可以再用
func fetch(id: String) -> void:
	buffs.erase("bare")
	buffs.erase("wield")
	if remote:
		return
	cds.erase(id)
	snd("grab", 1.1)
	_say("撿回刀鞘", "g")
	if Arts.tier(profile.growth.level(id)) >= 4:
		st = minf(profile.max_st(), st + 20.0)

## 收回幾成生命：只收得回剛失去、還緩得過來的那一段，傷口不會因此好起來
func mend(k: float) -> void:
	regain(profile.max_hp() * k)

func regain(v: float) -> void:
	v = wounds.regain(v) if alive() else 0.0
	if v >= 0.5:
		_say("+%d" % roundi(v), "g")

# ---------- 傷口 ----------
func top() -> float:
	return wounds.cap()

func drink_mul() -> float:
	return wounds.drink_mul()

func st_rate() -> float:
	return super() * wounds.st_mul()

func use_t(id: String) -> float:
	return super(id) * wounds.slow_mul()

func _tends() -> bool:
	return _ask_tend

## 處理傷口：照 Wounds.DEFS 的順序，先止血、解毒，再沖洗、敷藥，最後固定骨頭。缺東西的先跳過
func _tend() -> void:
	_ask_tend = false
	var p: Array = wounds.plan()
	if p.is_empty():
		var k := wounds.stuck()
		_say("%s要到營火旁休息" % wounds.title(k) if k != "" else "沒有要處理的傷", "d")
	elif p[1] == "":
		_say("沒有%s" % Items.DEFS[Wounds.DEFS[p[0]].fix[0]].name, "d")
	else:
		tending = p
		set_state("tend")
		snd("grab", 0.9, -8.0)

func _step_tend(mvn: Vector2) -> void:
	charge = clampf(t / use_t(tending[1]), 0.0, 1.0)
	if input.roll > 0.0 and st > 0.0:
		_roll(mvn)
	elif not input.tend:      # 放開就停，東西還沒用掉
		set_state("idle")
	elif charge >= 1.0:
		var k: String = tending[0]
		profile.use(tending[1])
		_say("%s 穩住了" % wounds.title(k) if wounds.lv(k) == Wounds.GRAVE else Wounds.DEFS[k].act + "好了", "g")
		wounds.treat(k)
		Sfx.play("heal")
		set_state("idle")
		var next := wounds.plan(true)
		if not next.is_empty() and next[1] != "":      # 還按著就接著處理下一種。I 級不接，免得把東西用在會自己好的傷上
			_tend()

## 戰吼・號令：被隊友的氣勢帶起來
func cheer(secs: float) -> void:
	buffs.lead = secs
	_say("號令", "y")

func mp_rate() -> float:
	return 1.8 * (1.0 + 0.03 * profile.attrs.spi + (perk("mp") + _buff("mpr")) / 100.0) * wounds.mp_mul()

func buff(k: String, secs: float) -> void:
	buffs[k] = secs * (1.0 + perk("buff_t") / 100.0)

## 敵人從半空摔到地上（見 Ailments）：墜落再補一下
func fell(e) -> void:
	if perk("drop") <= 0.0 or remote:
		return
	var c := moonlight(["grav"])
	hurt(e, {"dmg": perk("drop"), "blunt": true, "el": "dark"}, dir, c, true)
	if perk("dropwave") > 0.0:
		world.fx.shock(e.at(), 3.0, ArtFx.vec(ArtFx.EL.dark[0]))
		for q in world.enemies:
			if q != e and q.alive() and q.pos.distance_to(e.pos) < 3.0 + q.radius:
				hurt(q, {"dmg": perk("drop") * 0.5, "blunt": true, "knock": 5.0, "el": "dark"}, (q.pos - e.pos).normalized(), c, true)

## 手上武器的位置：原點是握把，+z 是刃尖的方向
func blade() -> Transform3D:
	if weapon_id() == "relic" and _rig != null and _rig.at != Vector3.INF:
		return Transform3D(Basis(Vector3.UP, yaw), _rig.at)
	return body.root.transform * body.T * body.grip[0].transform

## 身上與武器上的光點
## 左手把刀鞘從腰上抽出來用，用完插回去
func _hold_saya() -> void:
	var n: Node3D = body.grip[1] if cur.get("saya", false) else _hol["dao"]
	if _saya.get_parent() != n:
		_move_to(_saya, n)

func _aura(dt: float) -> void:
	if "dao" in profile.carried():
		_hold_saya()
	if _out != world.fxs.flung(self):
		_out = not _out
		_shield.visible = off_id() == "shield" and armed and not _out
	if _out:
		buffs.empty = 0.2
	if _bare != (weapon_id() == "spear" and world.fxs.spears.away(self)):
		_bare = not _bare
		_place_weapons()
	if _bare:
		buffs.unspear = 0.2
	if weapon_id() == "dagger" and world.fxs.knives.out(self):
		buffs.flying = 0.2
	if rear() > 0 and shielding():      # 後盾：罩住身後的隊友
		for q in world.players:
			var v: Vector2 = q.pos - pos
			if q != self and not q.remote and q.alive() and v.length() < 5.0 + perk("rearr") and v.dot(facing()) < 0.3:
				q.shelter(rear() / 100.0)
	if _no_saya != (buffs.has("bare") or buffs.has("wield")):
		_no_saya = not _no_saya
		_saya.visible = not _no_saya and "dao" in profile.carried()
	_spark -= dt
	if _spark > 0.0 or not alive():
		return
	_spark = 0.05
	var b := _blade()
	if b != "" and armed:
		var x := blade()
		world.fx.add(x * Vector3(0, 0, randf_range(0.25, BLADE_LEN.get(weapon_id(), 0.5))), Vector3(randf_range(-0.3, 0.3), randf_range(0.2, 0.9), randf_range(-0.3, 0.3)), randf_range(0.03, 0.07), randf_range(0.25, 0.5), ArtFx.EL[b][0].lightened(randf() * 0.6), 0.0, 1.0)
	for k in buffs:
		if Arts.BUFF[k].has("el"):
			var a := randf() * TAU
			world.fx.add(ground() + Vector3(cos(a) * 0.5, randf_range(0.1, 1.4), sin(a) * 0.5), Vector3(0, 1.0, 0), 0.06, 0.4, ArtFx.EL[Arts.BUFF[k].el][0].lightened(randf() * 0.4), 0.0, 0.5)

## 目前的核心技能
func core_id() -> String:
	return profile.growth.core()

## 次元斬放開的那一刻：和其他招式一樣算被動、看穿、借勢
func _step_iai() -> void:
	var was := iai_p
	super()
	if state != "iai" or was != 0 or iai_p != 1:
		return
	var tags: Array = def_of("rift").tag
	var plus := perks("dmg", tags)
	for k in ["read", "flow"]:
		if buffs.has(k):
			plus += perk(k)
			buffs.erase(k)
	ctx = {"pw": iai_mul() * (1.0 + plus / 100.0), "tags": tags, "core": true, "id": "rift", "soak": 0.0, "crit": perks("crit", tags), "hid": hidden(), "eye": _saw}
	buffs.erase("hide")

func iai_info(e) -> Dictionary:
	return _reckon(e, res(def_of("rift").hit).merged({"dmg": IAI_DMG}), (e.pos - pos).normalized(), ctx)

func iai_time() -> float:
	return res(def_of("rift")).get("full", IAI_CHARGE)

func iai_fail() -> float:
	return res(def_of("rift")).get("fail", super())

## 覺醒：斬完之後裂口不會闔上，停在原地等人碰
func _iai_left() -> void:
	var o: Dictionary = res(def_of("rift")).get("left", {})
	if o.is_empty():
		return
	var l := IaiCombo.within(world, self, IAI_R).slice(0, 6)
	for i in o.n:
		var a := randf() * TAU
		var p := pos + Vector2.from_angle(a) * IAI_R * randf_range(0.2, 0.85)
		if i < l.size() * 3:
			p = l[i % l.size()].pos + Vector2.from_angle(a) * 0.4
		world.fxs.fates.put(self, ctx, o, p, Vector2.from_angle(randf() * TAU))

func use_core(key: bool = false) -> void:
	var c := core_id()
	if c == "":
		_say("選了職業才有核心技能" if profile.growth.job() < 0 else "還沒學會核心技能", "d")
	elif c != "rift":
		want = c
		_keyed = key
		start(c)
	elif blocked(c) != "":
		_say(blocked(c), "d")
	else:
		world.used("rift")
		lv = maxi(1, profile.growth.level(c))
		tier = Arts.tier(lv)
		adv = profile.growth.extra(c)
		_saw = eye_on
		begin_iai()
		if buffs.has("flow"):      # 借勢：免蓄勢，放開就是滿的
			t = iai_time()

# ---------- 普攻 ----------
func _basic(a: Dictionary) -> void:
	var tags: Array = ["heavy"] if a.get("heavy", false) else ["light"]
	var sure := 0.0
	if a.has("saya"):
		tags = ["light", "iai"]
		sure = 100.0 * perk("sheathcrit")
	shown = 0.0
	var plus := perks("dmg", tags) + (perk("sheath") if a.has("saya") else 0.0)
	buffs.erase("sheath")
	if buffs.has("read"):
		plus += perk("read")
		buffs.erase("read")
	plus += spite
	spite = 0.0
	ctx = {"pw": _attr(tags) * _grip() * (1.0 + plus / 100.0), "tags": tags, "core": false, "id": "", "soak": 0.0, "crit": perks("crit", tags) + sure, "hid": hidden()}
	buffs.erase("hide")

func _melee(a: Dictionary, charged: bool = false) -> bool:
	if _bare:      # 槍還插在外面，手上沒有東西
		_buf_light = 0.0
		_buf_heavy = 0.0
		_say("槍還沒回來", "d")
		if state == "ready":
			set_state("idle")
		return false
	if buffs.has("sheath") and not a.get("heavy", false) and on_ground:
		a = DRAW
	elif _run > 0.35 and not a.get("heavy", false) and on_ground and perk("rush") > 0.0:
		a = RUSH_BY.get(weapon_id(), RUSH)
	if not super(a, charged):
		return false
	_run = 0.0
	_basic(a)
	var last: bool = combo_i % combo_len(wdef()) == 0 or a.get("heavy", false)
	var b := _blade()
	_tint(b)
	_wave_at = a.a0 + 0.04 if b != "" and (last or perk("edge") > 0.0 or edge.get("each", false)) else -1.0
	_wave_big = last
	_wave_el = b      # 揮到一半附刃到期也照樣飛出去
	_cast_at = a.a0 if a.has("cast") else -1.0
	return true

func _auto(a: Dictionary, enemy) -> void:
	super(a, enemy)
	_basic(a)
	_tint(_blade())

func _loose(w: Dictionary, from: Vector3, v: Vector3, _dmg: float, grav: float, power: float) -> void:
	_basic({"heavy": power >= 1.0})
	var h := {"dmg": lerpf(w.dmg[0], w.dmg[1], power), "skull": w.skull, "heavy": power >= 1.0 and buffs.has("hunt"), "pierce": 2 if buffs.has("hunt") else 0}
	if _shove:
		h.merge({"heavy": true, "knock": 10.0}, true)
	buffs.erase("quick")
	world.fxs.shot(self, ctx, "arrow", from, v, world.fxs.bows.aimed(self, h), grav)

# ---------- 位移 ----------
func _move(dt: float) -> void:
	if perch != null and cur.has("cling"):      # 跟著牠的背走
		var c: Dictionary = cur.cling
		var f: Vector2 = perch.facing()
		var b: float = lerpf(c.get("b", 0.0), c.get("to", c.get("b", 0.0)), clampf(t / cur.dur, 0.0, 1.0))
		var k := 1.0 - exp(-18.0 * dt)
		pos = pos.lerp(perch.pos - f * b * perch.radius, k)
		y = lerpf(y, perch.y + perch.hover + perch.height * c.get("up", 0.8), k)
		dir = f * (-1.0 if c.get("turn", false) else 1.0)
		on_ground = false
		vy = 0.0
		vnow = Vector2.ZERO
		return
	if not _dash.is_empty():
		_step_dash(dt)
		return
	if cur.has("hover"):
		on_ground = false
		vy = 0.0
		y = lerpf(y, Forest.height(pos.x, pos.y) + cur.hover, 1.0 - exp(-5.0 * dt))
		vnow = Vector2.ZERO
		if cur.has("walk") and input.move.length() > 0.15:      # 踩著風在半空走
			dir = input.world_move().normalized()
			pos = world.walk(pos, pos + dir * cur.walk * dt, y, radius)[0]
		return
	if _leap_t > 0.0 and not on_ground and state == "atk" and cur.get("fly", false):      # 揮砍中的步伐由招式決定，起跳往前的力道要自己帶著
		vcur = _leap
	elif state == "atk" and cur.has("walk") and input.move.length() > 0.15:      # 邊走邊掃
		vcur = input.world_move().normalized() * cur.walk
	if cur.get("hang", false) and not on_ground:      # 在空中慢慢落下
		vy = maxf(vy, -1.4)
	if cur.get("through", false) and state in ["art", "atk"]:      # 穿過敵人，沿路碰到的都算
		var p0 := pos
		var was := state
		state = "roll"      # 翻滾的走法不會被敵人擋住
		slip_by = true
		super(dt)
		slip_by = false
		state = was
		if was == "atk" and t <= atk.a1:
			_along(p0, pos, 1.0, atk)
		return
	super(dt)

func _step_dash(dt: float) -> void:
	_dash.t += dt
	var u := clampf(_dash.t / _dash.T, 0.0, 1.0)
	if _dash.has("chase") and _dash.chase[0].alive():      # 撲的時候盯著牠：牠往後退，落點就跟著往前
		var e = _dash.chase[0]
		var v: Vector2 = e.pos - _dash.a
		_dash.b = _dash.a + v.normalized() * clampf(v.length() - e.radius - _dash.chase[2], 0.0, _dash.chase[1])
	var to: Vector2 = _dash.a.lerp(_dash.b, pow(u, _dash.get("ease", 1.0)))      # ease 大於 1 就是起步慢、愈衝愈快
	var p0 := pos
	var n := maxi(1, ceili(pos.distance_to(to) / 0.35))
	for i in n:
		var q: Vector2 = world.walk(pos, pos + (to - pos) / (n - i), y, radius)[0]
		if absf(Forest.height(q.x, q.y) - y) > 1.0:
			u = 1.0
			break
		pos = q
		y = Forest.height(pos.x, pos.y)
	vnow = (pos - p0) / maxf(dt, 0.004)
	if vnow.length() > 9.0:
		vnow = vnow.normalized() * 9.0
	if _dash.has("cut"):
		_along(p0, pos, 1.3, _dash.cut)
	if world.time - _ghost_t > 0.03 and not _dash.get("plain", false):
		_ghost_t = world.time
		world.fx.after_image(self, ArtFx.EL[_dash.el][0])
	if u >= 1.0:
		if _dash.has("face"):
			dir = _dash.face
		_dash = {}

## 從 a 走到 b 途中擦過的敵人
func _along(a: Vector2, b: Vector2, w: float, h: Dictionary) -> void:
	for e in world.enemies:
		if e.alive() and not _hitset.has(e) and not (h.get("one", false) and e != ctx.get("prey")) and absf(e.y - y) < 2.0 and Geometry2D.get_closest_point_to_segment(e.pos, a, b).distance_to(e.pos) < w + e.radius:
			_hitset.append(e)
			hurt(e, h, dir)

func _land(gy: float) -> void:
	super(gy)
	if art != "" and _high > 0.0 and state == "atk":
		t = atk.a1
	if art != "" and cur.has("onland") and state == "atk":
		_land_events()

func _land_events() -> void:
	var l: Array = cur.onland
	cur.erase("onland")
	for e in l:
		if e.size() < 3 or _met(e[2]):
			ArtEvents.run(self, e[0], e[1])

# ---------- 打到人 ----------
## h 是命中欄位，c 是出招那一刻的倍率（不給就是現在這一招的）
func hurt(e, h: Dictionary, d: Vector2, c: Dictionary = {}, ranged: bool = false, soft: bool = false) -> void:
	soft = soft or h.get("soft", false)
	if remote or not e.alive():
		return
	if c.is_empty():
		c = ctx
	if h.get("el", "") == "bolt" and h.get("dmg", 0.0) > 0.0 and world.ails.has(e, "shock") and randf() * 100.0 < perk("shocksure"):      # 感應：順著身上的麻痺劈進去
		h = h.merged({"sure": true, "shock": 0.0, "unshock": 1.0}, true)
		if perk("shockjump") > 0.0 and not c.get("echo", false):
			world.fxs.spells.link(self, c, e, {"dmg": h.dmg * 0.5, "el": "bolt"}, int(perk("shockjump")), 6.0)
	var led: float = perk("conduct") if world.ails.has(e, "wet") and not soft and not c.get("echo", false) and h.get("dmg", 0.0) > 0.0 else 0.0
	if led > 0.0 and not c.get_or_add("led", []).has(e):      # 導引：順著水傳到旁邊
		c.led.append(e)
		world.fxs.spells.link(self, c, e, {"dmg": h.dmg * led / 100.0, "el": h.get("el", "water") if h.get("el", "") == "bolt" else "water"}, 1 + int(perk("conductn")), 5.0)
	var mine: bool = art != "" and is_same(c, ctx)
	if mine and e.striking():
		ctx.clash = true
	var bare: bool = world.ails.has(e, "crack")
	if h.has("caught") and acting(e):      # 截擊：對方正在出手才有的
		h = h.merged(h.caught, true)
	if h.has("aback"):      # 影子從背後、人從頭頂上落下來：都算打在背後
		d = e.facing()
	_rear_hit = d.dot(e.facing()) > 0.2 and not h.get("umbra", false)      # 影子從哪一邊穿過去是隨機的，不算
	if h.has("rearonly"):      # 倒鉤：不是背後就只劃破一層皮
		if _rear_hit:
			c.barbed = true
		else:
			_say("不是背後", "d")
			h = h.merged({"dmg": h.dmg * h.rearonly, "bleed": 0.0, "slow": 0.0, "leg": 0.0, "crack": 0.0}, true)
	var core0 := ult
	e.take_hit(_reckon(e, h, d, c, ranged, soft))
	if h.get("umbra", false) and perk("shadecore") > 0.0:      # 影隨：影子打中的，再多算一份
		super.gain_ult((ult - core0) * perk("shadecore") / 100.0)
	if soft and h.get("dmg", 0.0) <= 0.0:      # 只是補狀態，不算打中
		return
	if perk("thrice") > 0.0 and c.tags.has("thrust") and not soft and not c.get("echo", false) and h.get("dmg", 0.0) > 0.0:
		_beads(e, h, c)
	rage = mini(10, rage + 1)
	_streak += int(not soft)
	if _streak in [10, 20, 30] and perk("tempo") > 0.0 and not soft:
		_say("加速 %d" % (_streak / 10), "g")
	_rage_t = 3.0 + perk("ragehold")
	if _rear_hit and not soft:
		st = minf(profile.max_st(), st + perk("backst"))
	if mine:
		ctx.hit = true
		if perk("tread") > 0.0 and c.tags.has("air") and not soft and h.get("dmg", 0.0) > 0.0:
			buffs.tread = 5.0
		if not e.alive():
			ctx.kill = true
		if not _swept.has(e):
			_swept.append(e)
			if _swept.size() == 5 - int(perk("sweepn")) and perk("sweep") > 0.0:
				gift = perk("sweep")
				_easy = true
				_say("連掃", "y")
	if perk("grudge") > 0.0 and c.tags.has("smash") and h.get("heavy", false) and e.alive() and spite <= 0.0:
		spite = perk("grudge")
		st = minf(profile.max_st(), st + perk("grudgest"))
	st = minf(profile.max_st(), st + perks("hitst", c.tags))
	if not soft and not c.get("echo", false):
		mp = minf(100.0, mp + perks("hitmp", c.tags))
		if c.get("id", "") == "":      # 普攻打中，魔石跟著回充一點
			charge_gem(GEM_HIT + perk("gemhit") / 100.0)
	if perks("hitgem", c.tags) > 0.0 and not c.get("echo", false) and not c.get("gemmed", false):      # 每次出招只算一次
		c.gemmed = true
		charge_gem(perks("hitgem", c.tags) / 100.0)
	var late := perks("late", c.tags)
	if late > 0.0 and not ranged and not soft and not c.get("echo", false) and h.get("dmg", 0.0) > 0.0:      # 傷口過半秒又裂開
		var c3 := c.duplicate()
		c3.echo = true
		world.fxs.strike(self, c3, e, {"dmg": h.dmg * late / 100.0, "soft": true, "el": "steel"}, 0.5, "late")
	if bare and perk("crackon") > 0.0:
		world.ails.of[e].crack = minf(12.0, world.ails.of[e].crack + perk("crackon"))
	if h.has("loot") and bare:
		world.fxs.plate(self, e.pos)
	if not ranged and _moon_t <= 0.0 and perk("moons") > 0.0 and not c.get("echo", false):      # 殘輪：近身砍中就多一輪月刃繞著自己
		_moon_t = 0.5
		if moons.size() < 3:
			moons.append(8.0)
			snd("moon_cast", 1.4, -4.0)
		else:
			moons[moons.find(moons.min())] = 8.0
	if buffs.has("shade") and not c.get("echo", false):      # 影子跟著補一下
		var c2 := c.duplicate()
		c2.echo = true
		world.fxs.strike(self, c2, e, {"dmg": h.get("dmg", 0.0) * 0.4, "el": "dark"}, 0.3, "clone")

## 連珠：連續刺中同一隻，每第三下自動多刺
func _beads(e, h: Dictionary, c: Dictionary) -> void:
	_pricks = _pricks + 1 if is_same(_prick, e) else 1
	_prick = e
	if _pricks % 3 != 0:
		return
	var c2 := c.duplicate()
	c2.echo = true
	for i in 1 + int(perk("thricen")):
		world.fxs.strike(self, c2, e, {"dmg": h.dmg * perk("thrice") / 100.0, "skull": h.get("skull", 0.6), "el": "gold"}, 0.10 + 0.08 * i, "late")

## 連中：短劍連續丟中同一隻，每第五支就多丟一支。多丟的那支不算數
func flicked(e, h: Dictionary, c: Dictionary) -> void:
	if remote or perk("fifth") <= 0.0 or c.get("echo", false):
		return
	_flicks = _flicks + 1 if is_same(_flick, e) else 1
	_flick = e
	if _flicks % 5 != 0 or not e.alive():
		return
	var c2 := c.duplicate()
	c2.echo = true
	var from := ground() + Vector3(0, 1.35, 0)
	for i in 1 + int(perk("fifthn")):
		var to: Vector3 = (e.at() + Vector3(0, e.height * (0.5 + 0.2 * i), 0) - from).normalized()
		world.fxs.shot(self, c2, "dagger", from, to.rotated(Vector3.UP, 0.25 * (i * 2 - 1) * perk("fifthn")) * 38.0, {"dmg": h.dmg * perk("fifth") / 100.0, "home": 16.0, "prey": e, "lv": 1}, 0.0)
	snd("throw", 1.1, -5.0)

## 踩進自己放的火裡：會燙，但是不會被打斷，也燙不死人
func scald(v: float) -> void:
	if world.sandbox.god or inv > 0.0:
		return
	hp = maxf(1.0, hp - v)
	rig_flash = 0.5
	_say("燙 %d" % roundi(v), "r")
	wounds.scorch()

## 算出打在 e 身上的這一擊：招式倍率、被動、增益、會心與附帶的異常狀態
func _reckon(e, h: Dictionary, d: Vector2, c: Dictionary, ranged: bool = false, soft: bool = false) -> Dictionary:
	var blunt: bool = h.get("blunt", false)
	var tags: Array = c.tags
	var dmg: float = (h.get("dmg", 0.0) + c.soak * h.get("soak", 0.0)) * c.pw
	var far: float = pos.distance_to(e.pos) - e.radius
	var add := _buff("dmg") + rage * perk("rage") + _on(e, d) + (perk("fury") if buffs.has("fury") else 0.0)
	var high := not on_ground or perch != null
	if high:
		add += perk("high")
	if far > 8.0 - perk("farat"):
		add += perk("far")
	elif far < 1.8 + perk("nearat"):
		add += perk("near")
	if perk("yard") > 0.0:
		add += perk("yard") * clampf(floorf(far / 5.0), 0.0, 6.0)
	if _calm > 0.4:
		add += perk("still")
	if c.get("settled", false):
		add += perk("settle")
	if perk("sprain") > 0.0 and tags.has("lock") and h.get("dmg", 0.0) > 0.0:
		add += perk("sprain") * world.fxs.grapples.sore(e, c)
	if _sharp > 0.0:
		add += perk("dodge")
	if eye_on or c.get("eye", false):
		add += perk("eyed")
	if c.hid:
		add += 50.0 + perk("vs", "hide")
	if perk("brink") > 0.0:
		add += perk("brink") * floorf(10.0 * (1.0 - hp / profile.max_hp()))
	if buffs.has("heart"):
		add += perk("heart") * heart
	if perk("heat") > 0.0 and tags.has("fire"):      # 焚身：燒得愈久愈痛
		add += perk("heat") * floorf(minf(Ailments.HOT, world.ails.of.get(e, {}).get("heat", 0.0)))
	if perk("surge") > 0.0 and tags.has("dash"):
		add += perk("surge") * _surge
	if perk("turf") > 0.0 and world.fxs.spears.turf(self, e.pos):
		add += perk("turf")
	if perk("crowd") > 0.0:
		add += perk("crowd") * clampi(_crowd() - 1, 0, 5)
	dmg *= 1.0 + add / 100.0
	if h.has("vs") and (e.stun_state() or world.ails.lifted(e)):
		dmg *= h.vs
	if h.has("vswet") and world.ails.has(e, "wet"):
		dmg *= h.vswet
	if h.has("brink"):
		dmg *= 1.0 + h.brink * (1.0 - hp / profile.max_hp())
	var luck: float = c.crit + (perk("highcrit") if high else 0.0)
	var even: bool = world.sandbox.get("even", false)
	var crit: bool = dmg > 0.0 and (h.get("sure", false) or e.hp < e.max_hp * h.get("cull", 0.0) or not even and randf() * 100.0 < luck)
	var bare: bool = world.ails.has(e, "crack")
	if crit:
		dmg *= 1.5 + perks("critd", tags) / 100.0
	elif even:
		dmg *= 1.0 + clampf(luck, 0.0, 100.0) / 100.0 * (0.5 + perks("critd", tags) / 100.0)
	var skull: float = h.get("skull", 1.0 if blunt or c.core else 0.6)
	var info := {"dmg": dmg, "dir": d, "heavy": h.get("heavy", false), "src": self, "skull": skull + (1.0 - skull) * minf(1.0, (perk("skull") + (perk("seam") if bare else 0.0)) / 100.0),
		"back": h.get("back", 2.0 if weapon_id() == "dagger" and not soft and not tags.has("trap") else 1.25), "stun": h.get("stun", 0.0) * (1.0 + perk("stun") / 100.0), "blunt": blunt, "counter": h.get("counter", false),
		"rift": c.core or h.get("cool", false), "ranged": ranged, "crit": crit, "soft": soft, "proj": h.get("proj", ""), "spare": h.get("spare", false), "way": Matchup.way(weapon_id(), h, tags), "lv": mini(3, _force(h, c, soft) + int(bare and perk("breakin") > 0.0)), "el": h.get("el", h.get("glow", "steel" if weapon_id() == "dao" else ""))}
	for k in ["stop", "gash", "poise", "inside"]:
		if h.has(k):
			info[k] = h[k]
	if perks("open", tags) > 0.0:
		info.open = true
	if h.has("aback") or perk("behind") > 0.0 and (world.ails.has(e, "slow") or world.ails.stuck(e) or e.stun_state()):
		info.behind = true
	var ail := {"stun": info.stun, "dot": 8.0 * c.pw}
	for k in ["slow", "root", "burn", "bleed", "crack", "mark", "knock", "lift", "slam", "fell", "leg", "trip", "pry", "pryboss", "solo", "blind", "wet", "shock", "jail", "thin", "unshock", "deep", "bind", "taunt", "rile", "daze", "floor", "press", "maim", "dizzy"]:
		if h.get(k, 0.0) != 0.0:
			ail[k] = h[k]
	if tags.has("shield") and e.stun_state() and not ail.has("fell") and dmg > 0.0 and randf() * 100.0 < perk("bashfell"):      # 追撞：暈著再挨一下盾就倒
		ail.fell = 1.8
	for k in ["bleed", "burn"]:
		if not ail.has(k) and randf() * 100.0 < perks(k, tags):
			ail[k] = 3.0
	if ail.has("burn"):
		ail.dot *= 1.0 + perk("scorch") / 100.0
	if h.has("gush"):      # 傷口拖得長，流血更痛
		ail.dot *= h.gush
	if ail.has("wet"):
		ail.wet += perk("soakt")
	if ail.has("mark"):
		ail.mark += perk("markt")
	if ail.has("shock"):
		ail.shock += perk("shockt")
	if h.get("freeze", 0.0) > 0.0:      # 濕透的整隻凍住，沒濕的和頭目只變慢
		var k: String = "ice" if world.ails.has(e, "wet") and not e.boss else "slow"
		ail[k] = maxf(ail.get(k, 0.0), h.freeze)
	if h.get("dry", false):
		ail.dry = 1.0
	if not ail.has("slow") and randf() * 100.0 < perk("chill"):
		ail.slow = 2.0
	if ail.size() > 2 or info.stun > 0.0:
		info.ail = ail
	return info

## 這一擊打斷幾級：核心三級，招式與重擊二級，普攻、箭與連續的小傷害一級
func _force(h: Dictionary, c: Dictionary, soft: bool) -> int:
	if c.core:
		return 3
	return h.get("lv", 2 if h.get("heavy", false) or c.get("id", "") != "" and not soft else 1)

## 對手現在的狀態讓傷害加多少 %。"slow|root" 是緩慢或定身，兩種都中也只加一次
func _on(e, d: Vector2) -> float:
	var v := (40.0 if world.ails.has(e, "deep") else 20.0) if world.ails.has(e, "mark") else 0.0
	if world.ails.has(e, "rile"):      # 激怒：露出的空檔也多
		v += 20.0
	for k in profile.growth.tags("vs"):
		for s in k.split("|"):
			if _seems(e, s, d):
				v += perk("vs", k)
				break
	return v

func _seems(e, k: String, d: Vector2) -> bool:
	match k:
		"stun": return e.stun_state()
		"boss": return e.boss
		"act": return acting(e)
		"fresh": return e.hp >= e.max_hp * 0.95
		"back": return d.dot(e.facing()) > 0.2
		"root": return world.ails.stuck(e)
	return world.ails.has(e, k)

## 五公尺內有幾隻敵人
func _crowd() -> int:
	return world.enemies.reduce(func(n, e): return n + int(e.alive() and e.pos.distance_to(pos) - e.radius < 5.0), 0)

## 以 c 為中心，半徑 r 內全部打到。arc 是正面半角，不給就是整圈
func around(c: Vector2, h: Dictionary, skip = null, with: Dictionary = {}) -> int:
	var n := 0
	for e in world.enemies:
		if not e.alive() or e == skip or absf(e.y + e.hover * 0.5 - y) > h.get("top", 2.6) + 0.6:
			continue
		var v: Vector2 = e.pos - c
		if v.length() - e.radius > h.r:
			continue
		if h.has("arc") and v.length() > 0.7 and acos(clampf(v.normalized().dot(dir), -1.0, 1.0)) > h.arc:
			continue
		if _misses(e, h, v.length()):
			continue
		hurt(e, h, v.normalized() if v.length() > 0.05 else dir, with)
		n += 1
	return n

## 長兵器與貼地招式的死角：hollow 貼身這麼近的掃不到（公尺），ground 飛著、浮在半空的搆不到
func _misses(e, h: Dictionary, d: float) -> bool:
	return h.has("hollow") and d - e.radius < h.hollow or h.get("ground", false) and (e.hover > 0.6 or world.ails.lifted(e))

## 敵人衝得愈快，撞上槍尖愈痛（被動 impale）
func rammed(e) -> float:
	return 1.0 + perk("impale") / 100.0 * clampf(e.velocity().length() / FAST, 0.0, 1.0)

## 又突進了一次：氣勢往上疊
func surged() -> void:
	if perk("surge") <= 0.0:
		return
	_surge = mini(SURGE + int(perk("surgen")), _surge + 1) if _surge_t > 0.0 else 0
	_surge_t = SURGE_T
	if _surge > 0:
		_say("氣勢 %d" % _surge, "y")

func _melee_hits(a: Dictionary, w: Dictionary) -> void:
	if art != "" and cur.get("dmg", 0) <= 0:      # 這個動作只有姿勢，傷害由事件算
		return
	if a.get("one", false) and (ctx.get("prey") == null or not ctx.prey.alive()):      # 只認一個對手
		ctx.prey = foe(a.reach + 1.0)
	for e in world.enemies:
		if not e.alive() or _hitset.has(e) or absf(e.y + e.hover - y) > 1.9 + e.height * 0.5 or a.get("one", false) and e != ctx.prey:
			continue
		var ev: Vector2 = e.pos - pos
		var d := ev.length()
		if d - e.radius - 0.05 > a.reach * (1.0 + perk("reach") / 100.0 if art == "" else 1.0):
			continue
		if d > 0.7 and acos(clampf(ev.dot(dir) / d, -1.0, 1.0)) > a.arc:
			continue
		if _misses(e, a, d):
			continue
		_hitset.append(e)
		var to := ev / maxf(d, 0.001)
		if art != "":
			hurt(e, a, to)
		else:
			var counter: bool = a.get("auto", false) and not a.get("blunt", false)
			hurt(e, {"dmg": a.dmg + (7.0 * edge.get("thick", 1.0) if _blade() != "" else 0.0), "heavy": a.get("heavy", false) or counter, "skull": 1.0 if a.get("auto", false) or a.get("blunt", false) else 0.6, "back": w.get("back", 1.25), "stun": a.get("stun", 0.0), "blunt": a.get("blunt", false), "counter": counter, "knock": a.get("knock", 0.0), "way": Matchup.way(weapon_id(), a), "lv": 2 if a.get("heavy", false) or a.get("auto", false) else 1}.merged({"floor": a.floor} if a.has("floor") else {}), to)
		if _blade() != "":
			world.fxs.glint(e.at() + Vector3(0, e.height * 0.6, 0), 0.9, ArtFx.EL[_blade()][0])

func killed(e) -> void:
	if perk("unseen") > 0.0 and _rear_hit:      # 無蹤：從背後解決的，沒有人看見
		buffs.hide = maxf(buffs.get("hide", 0.0), perk("unseen"))
		_say("無蹤", "g")
	if perk("spread") > 0.0 and world.ails.has(e, "burn"):      # 延燒：火傳給旁邊的
		world.fxs.boom(self, moonlight(["fire"]), e.at() + Vector3(0, 0.2, 0), {"r": 3.0, "dmg": 12.0, "burn": 4.0, "soft": true, "el": "fire"})
	if world.ails.has(e, "mark") and randf() * 100.0 < perk("markjump"):      # 跳印：倒下的那隻身上的印換到旁邊
		world.fxs.relics.jump(self, e, 1 + int(perk("markjumpn")))
	if perk("crater") > 0.0 and ctx.get("tags", []).has("grab"):      # 墜震：摔死的砸出一圈震波
		world.fxs.grapples.crater(self, e, perk("crater"))
	st = minf(profile.max_st(), st + perk("kill"))
	mp = minf(100.0, mp + perk("killmp"))
	charge_gem(perk("gemkill") / 100.0)
	for k in cds:
		if not k.begins_with("off:"):
			cds[k][0] -= perks("killcd", def_of(k).get("tag", []))
	regain(perk("hp"))

# ---------- 挨打 ----------
## 手上正在做的事有哪些標籤
func _doing() -> Array:
	return ["heavy"] if state == "ready" else (ctx.get("tags", []) if art != "" or state == "atk" else [])

func numb() -> bool:
	return buffs.keys().any(func(b): return Arts.BUFF[b].has("numb"))

## 抵抗幾級：核心技能三級，招式與增益照資料寫的，其他時候一級
func resist() -> int:
	if state == "iai" and iai_p > 0 or art != "" and is_core(art):      # 次元斬蓄力時會被打斷（主人 2026-12-25），放開之後才打不斷
		return 3
	var v := maxi(super(), int(cur.get("armor", 1)) if art != "" else 1)
	for b in buffs:
		v = maxi(v, int(Arts.BUFF[b].get("tough", 1)))
	if buffs.has("heart") and heart >= CALM and perk("hearttough") > 0.0:
		v = maxi(v, 2)
	return maxi(v, 2 if _sum("tough", _doing()) > 0.0 else 1)

func take_hit(info: Dictionary) -> String:
	if state != "dead" and inv > 0.0 and art != "" and cur.get("slip", false) and not info.get("area", false) and not ctx.get("slipped", false):      # 退開的瞬間躲過，算看破
		ctx.slipped = true
		ctx.stock = 1.0
		world.on_dodge(self)
		return "miss"
	if state != "dead" and inv <= 0.0 and buffs.has("omen") and info.get("src") != null and not info.get("area", false):
		return _foreseen(info.src)
	if state != "dead" and inv <= 0.0 and art != "" and cur.has("guard"):
		if cur.get("round", false) or facing().dot((info.src.pos - pos).normalized()) > 0.0:
			if not cur.has("upto") or Grit.of(info) <= cur.upto and not info.get("area", false):
				return _guarded(info)
			_say("擋不下來", "d")
	var tags := _doing()
	var cut := minf(75.0, perk("cut") + _buff("cut") + _sum("armor", tags) + (perk("halocut") if buffs.has("halo") else 0.0) + (perk("ward") if buffs.has("ward") else 0.0) + (perk("gritcut") if buffs.has("grit") else 0.0) + (perk("crowdcut") if perk("crowdcut") > 0.0 and _crowd() >= 3 else 0.0) + (perk("perchcut") if perch != null else 0.0) + (perk("last") if hp < profile.max_hp() * 0.3 else 0.0))
	info = info.duplicate()
	var full: float = info.dmg
	info.dmg = 0.0 if world.sandbox.god else info.dmg * (1.0 - cut / 100.0) * wounds.sore_mul()
	var was := hp
	var r := super(info)
	wounds.hit(was - hp, info, r == "block")
	if r in ["hit", "block"] and buffs.has("aegis"):
		shielded(full * Arts.BUFF.aegis.cut / 100.0)
	if r in ["hit", "block"] and buffs.has("curse") and info.get("src") != null:
		world.fxs.relics.retort(self, info.src)
	if r == "hit" and airy() and Arts.tier(profile.growth.level("r-light")) < 4:      # 身體變輕，挨打就飛得遠
		vel *= 2.2
	if r == "hit" and art != "" and cur.has("waver") and ctx.get("wavers", 0) < 3:      # 貫日：手一晃，這一箭就輕一點
		ctx.wavers = ctx.get("wavers", 0) + 1
		ctx.pw *= 1.0 - cur.waver
		_say("手晃了", "d")
	if hp < was and heart > 0:      # 受傷掉一層
		heart -= 1
	if r in ["parry", "block"]:
		if perk("read") > 0.0 or _has_read():
			buff("read", 5.0)
		if perk("thorn") > 0.0:
			hurt(info.src, {"dmg": perk("thorn"), "blunt": true}, -info.dir, {"pw": profile.melee_mul(), "tags": ["block"], "core": false, "soak": 0.0, "crit": 0.0, "hid": false})
	if r == "parry":
		_halo()
		_poised()
		charge_gem(perk("gemguard"), true)
	return r

## 完美格擋、看破、反擊得手：借勢與不動心
func _poised() -> void:
	if perk("flow") > 0.0:
		buff("flow", 5.0)
		st = minf(profile.max_st(), st + perk("flowst"))
	if perk("heart") > 0.0:
		heart = mini(CALM, heart + 1) if buffs.has("heart") else 1
		buffs.heart = 12.0

## 月暈：擋得漂亮就回魔力、短時間減傷，點滿還會爆出一圈月光
func _halo() -> void:
	if perk("halo") <= 0.0:
		return
	mp = minf(100.0, mp + perk("halo"))
	buff("halo", 3.0)
	if perk("haloburst") > 0.0:
		world.fx.shock(ground(), 3.4, ArtFx.vec(ArtFx.EL.moon[0]))
		world.fxs.bloom(ground() + Vector3(0, 0.8, 0), 3.4, ArtFx.EL.moon)
		world.fxs.gust(pos, dir, 0.8)
		around(pos, {"r": 3.4, "dmg": 34.0, "knock": 9.0, "heavy": true, "el": "moon"}, null, moonlight(["moon"]))

## 只加有標籤的那幾項
func _sum(key: String, tags: Array) -> float:
	var v := 0.0
	for k in tags:
		v += perk(key, k)
	return v

## 帶著的招式裡有沒有「格擋後變強」的
func _has_read() -> bool:
	return profile.growth.slots().any(func(id): return Arts.art(tree(), id).has("read") and profile.growth.fits(id))

func dodged() -> void:
	for k in cds:
		if not k.begins_with("off:"):
			cds[k][0] -= perks("slipcd", def_of(k).get("tag", []))
	_halo()
	_poised()
	if perk("read") > 0.0:
		buff("read", 5.0)
	if perk("castprime") > 0.0:
		prime(5.0)
	charge_gem(perk("gemdodge"), true)
	if perk("gemfree") > 0.0:
		buffs.gemfree = 5.0
	_sharp = 3.0

## 預見：看準接下來的一擊
func foretell(o: Dictionary) -> void:
	omen = o.merged({"left": o.get("times", 1), "ctx": ctx})
	buffs.omen = o.T

## 剛才就看到他會打過來：人已經繞到背後，照原路斬回去。震波、落石那種整片的躲不掉
func _foreseen(src) -> String:
	omen.left -= 1
	if omen.left <= 0:
		buffs.erase("omen")
	world.fx.after_image(self, ArtFx.EL.red[0])
	if art != "" or state != "idle":      # 手上的事先放掉
		set_state("idle" if on_ground else "air")
	var to: Vector2 = (src.pos - pos).normalized() if src.pos.distance_to(pos) > 0.05 else dir
	var p: Vector2 = world.walk(pos, src.pos + to * (src.radius + 1.1), y, radius)[0]
	if absf(Forest.height(p.x, p.y) - y) < 1.2:
		pos = p
		y = Forest.height(p.x, p.y)
	dir = (src.pos - pos).normalized() if src.pos.distance_to(pos) > 0.05 else -to
	yaw = atan2(dir.x, dir.y)
	inv = 0.6
	_say("預見", "y")
	snd("iai_go", 1.3, -4.0)
	world.hitstop(0.06)
	hurt(src, omen, dir, omen.ctx)
	world.fxs.slash(ground() + Vector3(0, 1.0, 0), dir, 2.4, 0.3, ArtFx.tone(ArtFx.EL.red[0]))
	if omen.has("haze"):
		for e in world.enemies:
			if e.alive() and e.pos.distance_to(pos) < 6.0 + e.radius:
				world.ails.afflict(e, {"slow": omen.haze}, Vector2.ZERO, self)
	mp = minf(100.0, mp + omen.get("mp", 0.0))
	world.on_dodge(self)
	return "miss"

## 架式中被打：反擊、槍尖、吸收，或單純擋下
func _guarded(info: Dictionary) -> String:
	var src = info.src
	var d: Vector2 = info.dir
	var to: Vector2 = (src.pos - pos).normalized()
	recoil = 1.0
	world.fx.sparks(ground() + Vector3(to.x * 0.7, 1.1, to.y * 0.7), 10)
	match cur.guard:
		"counter":
			dir = to
			inv = 0.6
			world.hitstop(cur.get("stop", 0.14))
			world.slow(0.35, 0.3)
			world.add_shake(0.3)
			Sfx.play("parry")
			ctx.soak += info.dmg
			ctx.src = src
			ctx.parried = true
			_say(cur.get("cry", "擋下") + (" %d" % roundi(info.dmg) if cur.get("lend", false) else ""), "y")
			gain_ult(12.0)
			_halo()
			_poised()
			if perk("recd") > 0.0:
				cds.erase(art)
			ctx.rushing = src.state in ["charge", "leap", "dive"]      # 接招：牠正往前衝
			if cur.has("reel"):
				src.reel()
			else:
				src.stagger()
			_next(cur.hit_to)
			return "parry"
		"mirror":      # 明鏡：誰出手誰先挨一刀，架式不散
			dir = to
			inv = 0.14
			ctx.stock = minf(1.0, ctx.get("stock", 0.0) + 1.0 / cur.full)
			ctx.foes = ctx.get("foes", []).filter(func(q): return q != src) + [src]
			world.hitstop(0.05)
			world.add_shake(0.25)
			Sfx.play("parry", 1.0 + 0.4 * ctx.stock)
			snd("iai_go", 1.5, -8.0)
			world.fxs.sweep(ground() + Vector3(0, 1.0, 0), to, 2.7, randf_range(-0.6, 0.6), ArtFx.EL.steel, [1.0, -1.0].pick_random())
			_poised()
			var h := res(cur.answer)
			if h.has("r"):
				around(pos, h)
			else:
				hurt(src, h, to)
			return "parry"
		"spear":
			dir = to
			inv = 0.35
			Sfx.play("stab_hit", 0.8, 3.0)
			var k := rammed(src)
			_say("撞上槍尖" + ("！" if k > 1.5 else ""), "y")
			var tip := res(cur.tip)
			hurt(src, tip.merged({"dmg": tip.dmg * k}, true), to)
			ctx.braced = true
			if cur.get("once", false):      # 挑開：撞上一次就收槍
				_next()
			return "parry"
		"weave":      # 搖閃：身子一偏讓過去，拳頭愈來愈重
			dir = to
			inv = 0.22
			ctx.stock = minf(1.0, ctx.get("stock", 0.0) + 1.0 / cur.full)
			ctx.swayed = ctx.get("swayed", 0) + 1
			cur.lean = 1.0 if ctx.swayed % 2 == 0 else -1.0
			cur.bob = t
			st = minf(profile.max_st(), st + cur.get("relief", 0.0))
			_say("閃過 %d" % ctx.swayed, "y")
			snd("dodge", 1.4)
			world.hitstop(0.04)
			world.on_dodge(self)
			if cur.has("answer"):
				hurt(src, res(cur.answer), to)
				snd("thud", 1.2, -2.0)
			if ctx.stock >= 0.99:
				_next()
			return "miss"
		"brace":      # 沉肩：真的吃下這一下，力道留到下一拳
			var got: float = info.dmg * (1.0 - cur.get("soften", 0.0)) * (1.0 - minf(75.0, perk("cut") + _buff("cut") + perks("armor", ctx.tags)) / 100.0) * Wear.mul(profile.wear, Wear.way(info))
			if got >= hp and not world.sandbox.god:
				return _damage(got, d, 2)
			if not world.sandbox.god:
				hp -= got
				wounds.hit(got, info, false)
			dir = to
			inv = 0.15
			ctx.soak += info.dmg
			ctx.took = ctx.get("took", 0) + 1
			vel = d * 1.2
			body.hit_impulse(_local(d), 1.0)
			rig_flash = 1.0
			world.hitstop(0.08)
			world.add_shake(0.3)
			Sfx.play("hurt")
			Sfx.play("thud", 0.7)
			_say("吃下 %d" % roundi(ctx.soak), "y")
			if ctx.took >= cur.get("full", 1):
				_next()
			return "hit"
		"soak":
			var got: float = info.dmg
			ctx.soak += got
			inv = 0.12
			if not world.sandbox.god:
				var was := hp
				hp = maxf(1.0, hp - got * 0.25 * Wear.mul(profile.wear, Wear.way(info)))
				wounds.hit(was - hp, info, true)
			Sfx.play("block", 0.75)
			world.add_shake(0.25)
			_say("吸收 %d" % roundi(ctx.soak), "y")
			vel = d * 1.0
			return "block"
	Sfx.play("block")
	world.add_shake(0.2)
	vel = d * 1.2
	st = maxf(0.0, st - (0.0 if cur.get("free", false) else 4.0))
	_say("擋下", "y")
	gain_ult(5.0)
	if perk("read") > 0.0 or _has_read():
		buff("read", 5.0)
	ctx.braced = true
	if cur.has("reflect"):
		hurt(src, res(cur.reflect), to)
	return "block"

# ---------- 抓投 ----------
## 抓住身前 r 公尺內最近的敵人。頭目和別人房間裡的敵人搬不動，但後面的摔一樣算傷害
func seize(r: float) -> bool:
	var e = foe(r)
	if e == null or e.flying and e.hover > 1.6:
		return false
	clutch(e)
	return true

## 抓住這一隻。後面的動作用 when 分：got 抓到了、big 搬不動（頭目，或別人房間裡的）
func clutch(e) -> void:
	grip = e
	ctx.got = true
	ctx.big = e.boss or e.ghost
	dir = (e.pos - pos).normalized() if e.pos.distance_to(pos) > 0.05 else dir
	if not ctx.big:
		held = e
		world.ails.hold(e, self, 0.9, 0.2)

## 爬上身前 r 公尺內的敵人。大型的爬到背上（之後的位置看動作的 cling），小型的踩在腳邊動不了
func mount(r: float) -> bool:
	var e = foe(r)
	if e == null or e.flying and e.hover > 1.6:
		return false
	grip = e
	ctx.got = true
	if e.radius >= BIG:
		perch = e
	elif not e.ghost:
		held = e
		world.ails.hold(e, self, 0.9, 0.0)
	return true

## 抱在手上的、剛從手上丟出去還在飛的，都不算擋路，不然人會被牠推著走
func _clear_of(e) -> bool:
	return e == held or e == shed and e.hover > 0.1

func let_go() -> void:
	shed = held
	if held != null:
		world.ails.release(held)
		held = null

# ---------- 聲音、刀光與姿勢 ----------
## 搖畫面：別人放的招不搖自己的
func quake(k: float) -> void:
	if not remote:
		world.add_shake(k)

func snd(n: String, pitch: float = 1.0, db: float = 0.0) -> void:
	if remote:
		Sfx.at(n, ground(), pitch, db - 3.0)
	else:
		Sfx.play(n, pitch, db)

func _step_trail(dt: float) -> void:
	var id := weapon_id()
	var on: bool = state == "atk" and art != "" and t > atk.get("a0", 0.0) - 0.05 and t < atk.get("a1", 0.0) + 0.06
	var x: Transform3D = body.root.transform * body.T
	if on and Fists.has(atk.get("anim", "")) and (cur.has("glow") or atk.get("heavy", false)):      # 拳腳的光：跟著拳頭或腳掌
		var i: int = 1 if atk.get("left", false) else 0
		var p: Vector3 = body.legs[i].p + Vector3(0, 0.05, 0) if atk.anim in Fists.KICKS else x * body.hand[i].transform * Vector3(0, -0.12, 0)
		var up: Vector3 = (ground() + Vector3(0, 0.9, 0) - p).normalized() * 0.26 if atk.anim in Fists.KICKS else Vector3(0, 0.16, 0)
		trail.add(p + up, p - up * 0.6)
	elif cur.get("pose", "") in ["whirl", "twirl"] and armed or on and cur.has("glow") and atk.get("blunt", false):      # 整把武器都掃出光
		var g: Transform3D = x * body.grip[0].transform
		var l: float = BLADE_LEN.get(id, 1.0)
		trail.add(g * Vector3(0, 0, l * 0.3), g * Vector3(0, 0, l * 1.12))
	else:
		super(dt)
		return
	trail.step(dt)

## 影子的傷害是本體的幾成
func echo_k() -> float:
	return 0.4 if remote else perk("echo") / 100.0

## 有沒有影子（1）與繞身的月刃（2）。別人的畫面上也要看得到
func apex() -> int:
	return far_apex if remote else int(perk("echo") > 0.0) + 2 * int(perk("moons") > 0.0)

## 不屬於哪一招的月光（月暈、繞身月刃）打到人時的倍率
func moonlight(tags: Array) -> Dictionary:
	return {"pw": _attr(tags) * (1.0 + perks("dmg", tags) / 100.0), "tags": tags, "core": false, "id": "", "soak": 0.0, "crit": perks("crit", tags), "hid": false, "echo": true}

## 劍氣類的被動：飛得更遠、更大。c 是放出這道劍氣的那一招
func hone(o: Dictionary, c: Dictionary = ctx) -> Dictionary:
	if remote or not (o.get("edge", false) or c.get("tags", []).has("wave")) or perk("range") + perk("wsize") <= 0.0:
		return o
	var far := 1.0 + perk("range") / 100.0
	return o.merged({"life": o.life * far, "size": o.size * (1.0 + perk("wsize") / 100.0)}, true)

## 原地的大範圍斬擊與砸地不會飛，所以照範圍放大
func widen(o: Dictionary) -> Dictionary:
	return o if remote else o.merged({"r": o.r * (1.0 + (perk("wide") + perk("wsize")) / 100.0)}, true)

## 貼著地面的爪痕：飛得遠是刨得更遠，劍氣變大是每一道更寬、更高
func deepen(o: Dictionary) -> Dictionary:
	if remote:
		return o
	var big := 1.0 + perk("wsize") / 100.0
	return o.merged({"d": o.d * (1.0 + perk("range") / 100.0), "w": o.w * big, "tall": o.tall * big}, true)

## HeroAnim 遇到 art 狀態時來問姿勢
func art_pose(b: Body, g: Pose, sty: String, vf: float, vs: float, time: float, dt: float) -> Dictionary:
	return ArtPoses.pose(self, b, g, sty, vf, vs, time, dt)

# ---------- 連線 ----------
## 播放別人的招式：只有姿勢與畫面，傷害由出招的人自己算
func mimic(id: String, i: int, n: int, tr: int, ad: int) -> void:
	if n == serial or id.begins_with("off:") and not Arts.OFFS.has(id.substr(4)):
		return
	var a := def_of(id)
	if a.is_empty():
		return
	tier = clampi(tr, 1, 4)
	adv = clampi(ad, 0, 5)
	art = id
	seq = a.seq.filter(_uses)
	_i = clampi(i, 0, seq.size() - 1)
	ctx = {"pw": 0.0, "tags": a.get("tag", ["light"]), "core": false, "id": id, "soak": 0.0, "crit": 0.0, "hid": false, "stock": ctx.get("stock", 0.0) if i > 0 and ctx.get("id", "") == id else 0.0}
	_enter()
	serial = n

func mimic_step(dt: float) -> void:
	if art == "":
		return
	since_fire += dt
	gloom = 0.0
	if not state in ["art", "atk"]:
		_clean()
	else:
		if cur.has("store"):
			ctx.stock = minf(cur.get("cap", 1.0), t / cur.store)
		_tick_events(t, dt)
